# frozen_string_literal: true

RSpec.describe "glyptodont.gemspec" do # rubocop:disable RSpec/DescribeClass
  subject(:files) { Gem::Specification.load("glyptodont.gemspec").files }

  it "ships the code that runs" do
    expect(files).to include("exe/glyptodont", "lib/glyptodont.rb", "lib/glyptodont/checker.rb")
  end

  it "ships the licence and the documents it links to" do
    expect(files).to include("LICENSE.txt", "README.md", "CHANGELOG.md", "GLOSSARY.md")
  end

  it "leaves out development tooling, workflows and the website" do
    expect(files).not_to include(a_string_matching(%r{\A(\.|mise|bin/|docs/|Dockerfile|Gemfile|Rakefile|spec/|ci/)}))
  end
end
