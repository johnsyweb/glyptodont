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
    let(:floor_patterns) do
      {
        "glyptodont.gemspec" => /">= ([\d.]+)"/,
        ".rubocop.yml" => /TargetRubyVersion: ([\d.]+)/,
        "README.md" => /^- Ruby ([\d.]+) or later,/,
        "docs/index.html" => /"softwareRequirements": "Ruby ([\d.]+) or later"/
      }
    end
    let(:floors) do
      floor_patterns.map { |file, pattern| File.read(File.expand_path("../../#{file}", __dir__))[pattern, 1] }
    end

    it "is the same in the gemspec, RuboCop, the README and the website" do
      expect(floors.uniq).to match([/\A\d+\.\d+\z/])
    end
  end
end
