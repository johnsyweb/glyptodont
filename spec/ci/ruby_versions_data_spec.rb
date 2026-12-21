# frozen_string_literal: true

require "json"

RSpec.describe "ci/ruby_versions.json" do # rubocop:disable RSpec/DescribeClass
  subject(:versions) { JSON.parse(File.read(File.expand_path("../../ci/ruby_versions.json", __dir__))) }

  let(:mise_ruby) { File.read(File.expand_path("../../mise.toml", __dir__))[/^ruby = "(.+)"$/, 1] }

  let(:docker_ruby) { File.read(File.expand_path("../../Dockerfile", __dir__))[/^ARG RUBY_VERSION=(.+)$/, 1] }

  it "has a default that is one of the supported versions" do
    expect(versions["supported"]).to include(versions["default"])
  end

  it "has a default that is the newest supported version" do
    expect(versions["supported"].max_by { |version| Gem::Version.new(version) }).to eq(versions["default"])
  end

  it "has a default that development uses in mise.toml" do
    expect(mise_ruby).to eq(versions["default"])
  end

  it "has a default that the Docker image uses" do
    expect(docker_ruby).to eq(versions["default"])
  end

  describe "the floor" do
    let(:gemspec_floor) { File.read(File.expand_path("../../glyptodont.gemspec", __dir__))[/">= ([\d.]+)"/, 1] }
    let(:rubocop_floor) { File.read(File.expand_path("../../.rubocop.yml", __dir__))[/TargetRubyVersion: ([\d.]+)/, 1] }
    let(:readme_floor) { File.read(File.expand_path("../../README.md", __dir__))[/^- Ruby ([\d.]+) or later,/, 1] }

    it "is the same in the gemspec, RuboCop and the README" do
      expect([rubocop_floor, readme_floor]).to all(eq(gemspec_floor))
    end
  end
end
