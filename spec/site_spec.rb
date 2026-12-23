# frozen_string_literal: true

require "json"
require "glyptodont/version"

RSpec.describe "docs/index.html" do # rubocop:disable RSpec/DescribeClass
  subject(:page) { File.read("docs/index.html") }

  let(:release_please_config) { JSON.parse(File.read("release-please-config.json")) }

  it "advertises the released version" do
    expect(page).to include(%("softwareVersion": "#{Glyptodont::VERSION}"))
  end

  it "has its version updated by each release" do
    expect(release_please_config.dig("packages", ".", "extra-files")).to include("docs/index.html")
  end

  it "marks the version for Release Please to update" do
    expect(page).to match(/x-release-please-start-version.*"softwareVersion".*x-release-please-end/m)
  end
end
