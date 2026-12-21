# frozen_string_literal: true

require "fileutils"
require "tmpdir"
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

  describe ".installable" do
    let(:available) { %w[4.0.9 4.0.10 4.1.0-preview1 4.1.0-preview2 4.1-dev 4.10.0 jruby-4.1.0] }

    it "picks the newest pre-release of a series that has not been released" do
      expect(described_class.installable("4.1", available)).to eq("4.1.0-preview2")
    end

    it "prefers a release to its pre-releases" do
      expect(described_class.installable("4.1", [*available, "4.1.0"])).to eq("4.1.0")
    end

    it "orders patch levels numerically and does not mix up series" do
      expect(described_class.installable("4.0", available)).to eq("4.0.10")
    end

    it "fails when the series cannot be installed" do
      expect { described_class.installable("4.2", available) }
        .to raise_error(described_class::NotInstallable, /4\.2/)
    end
  end

  describe ".update" do
    let(:root) { Dir.mktmpdir }

    before do
      FileUtils.mkdir_p(File.join(root, "ci"))
      File.write(File.join(root, "mise.toml"), %([tools]\nruby = "3.4"\ncmake = "latest"\n))
      File.write(File.join(root, "Dockerfile"), "ARG RUBY_VERSION=3.4\n\nFROM ruby:${RUBY_VERSION}-slim\n")
    end

    after { FileUtils.remove_entry(root) }

    it "writes the data file" do
      described_class.update(root, source: -> { branches_yaml })

      expect(File.read(File.join(root, "ci", "ruby_versions.json"))).to eq(versions.to_json_document)
    end

    it "moves the default in mise.toml and leaves the other tools alone" do
      described_class.update(root, source: -> { branches_yaml })

      expect(File.read(File.join(root, "mise.toml"))).to eq(%([tools]\nruby = "4.0"\ncmake = "latest"\n))
    end

    it "moves the default in the Dockerfile" do
      described_class.update(root, source: -> { branches_yaml })

      expect(File.read(File.join(root, "Dockerfile"))).to start_with("ARG RUBY_VERSION=4.0\n")
    end

    it "fails when a file no longer has the line to rewrite" do
      File.write(File.join(root, "Dockerfile"), "FROM ruby:4.0-slim\n")

      expect { described_class.update(root, source: -> { branches_yaml }) }
        .to raise_error(described_class::LineNotFound, /Dockerfile/)
    end
  end

  describe ".raise_floor" do
    let(:root) { Dir.mktmpdir }
    let(:floor) { "3.2" }

    before do
      File.write(File.join(root, "glyptodont.gemspec"),
                 %(spec.required_ruby_version = Gem::Requirement.new(">= #{floor}")\n))
      File.write(File.join(root, ".rubocop.yml"), "AllCops:\n  NewCops: enable\n  TargetRubyVersion: #{floor}\n")
      File.write(File.join(root, "README.md"), "- Ruby #{floor} or later, Git, and CMake\n- Docker\n")
      FileUtils.mkdir_p(File.join(root, "docs"))
      File.write(File.join(root, "docs", "index.html"), %("softwareRequirements": "Ruby #{floor} or later",\n))
    end

    after { FileUtils.remove_entry(root) }

    context "when the oldest supported Ruby is newer than the floor" do
      it "returns the new floor" do
        expect(described_class.raise_floor(root, source: -> { branches_yaml })).to eq("3.3")
      end

      it "moves the floor in the gemspec, RuboCop, the README and the website" do
        described_class.raise_floor(root, source: -> { branches_yaml })

        files = %w[glyptodont.gemspec .rubocop.yml README.md docs/index.html]

        expect(files.map { |file| File.read(File.join(root, file)) })
          .to all(satisfy { |text| text.include?("3.3") && !text.include?("3.2") })
      end
    end

    context "when the floor is already the oldest supported Ruby" do
      let(:floor) { "3.3" }

      it "changes nothing" do
        expect(described_class.raise_floor(root, source: -> { branches_yaml })).to be_nil
      end
    end

    context "when the floor is missing from the gemspec" do
      before { File.write(File.join(root, "glyptodont.gemspec"), "") }

      it "fails" do
        expect { described_class.raise_floor(root, source: -> { branches_yaml }) }
          .to raise_error(described_class::LineNotFound, /required_ruby_version/)
      end
    end
  end
end
