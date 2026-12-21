# frozen_string_literal: true

require_relative "../../ci/ruby_versions"

RSpec.describe RubyVersions do
  subject(:versions) { described_class.generate(source: -> { branches_yaml }) }

  let(:branches_yaml) do
    <<~YAML
      - name: 4.1
        status: preview
        date:
      - name: 4.0
        status: normal maintenance
        date: 2025-12-25
      - name: 3.4
        status: normal maintenance
        date: 2024-12-25
      - name: 3.3
        status: legacy maintenance
        date: 2023-12-25
      - name: 3.2
        status: eol
        date: 2022-12-25
        eol_date: 2026-04-01
    YAML
  end

  context "when ruby-lang lists supported, preview and retired branches" do
    its(:supported) { is_expected.to eq(%w[3.3 3.4 4.0]) }
    its(:default) { is_expected.to eq("4.0") }
    its(:preview) { is_expected.to eq("4.1") }
  end

  context "when the branches are not listed in order" do
    let(:branches_yaml) do
      <<~YAML
        - name: 3.4
          status: normal maintenance
        - name: 4.0
          status: normal maintenance
        - name: 3.3
          status: legacy maintenance
      YAML
    end

    its(:supported) { is_expected.to eq(%w[3.3 3.4 4.0]) }
    its(:default) { is_expected.to eq("4.0") }
  end

  context "when there is no preview" do
    let(:branches_yaml) do
      <<~YAML
        - name: 4.0
          status: normal maintenance
      YAML
    end

    its(:preview) { is_expected.to be_nil }
  end

  context "when a branch has a status that is not known" do
    let(:branches_yaml) do
      <<~YAML
        - name: 4.0
          status: normal maintenance
        - name: 3.4
          status: security maintenance
      YAML
    end

    it "fails rather than guessing" do
      expect { versions }.to raise_error(described_class::UnknownStatus, /security maintenance/)
    end
  end

  context "when no branch is supported" do
    let(:branches_yaml) do
      <<~YAML
        - name: 3.2
          status: eol
      YAML
    end

    it "fails rather than writing an empty list" do
      expect { versions }.to raise_error(described_class::NoSupportedVersions)
    end
  end

  describe "#to_json_document" do
    let(:expected_document) do
      <<~JSON
        {
          "supported": [
            "3.3",
            "3.4",
            "4.0"
          ],
          "default": "4.0",
          "preview": "4.1"
        }
      JSON
    end

    it "is stable, pretty JSON that ends with a newline" do
      expect(versions.to_json_document).to eq(expected_document)
    end
  end

  describe ".fetch" do
    before { allow(Net::HTTP).to receive(:get_response).and_return(response) }

    context "when ruby-lang responds" do
      let(:response) { instance_double(Net::HTTPOK, body: "- name: 4.0", is_a?: true) }

      it "returns the body" do
        expect(described_class.fetch).to eq("- name: 4.0")
      end
    end

    context "when ruby-lang cannot be reached" do
      let(:response) { Net::HTTPServiceUnavailable.new("1.1", "503", "Service Unavailable") }

      it "fails with the response code" do
        expect { described_class.fetch }.to raise_error(described_class::SourceUnavailable, /503/)
      end
    end
  end
end
