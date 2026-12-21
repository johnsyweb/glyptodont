# frozen_string_literal: true

require "date"
require "json"
require "net/http"
require "yaml"

# Works out which Ruby releases are supported, which one is the default and which one is a preview, from the
# maintenance status that ruby-lang publishes for each branch. GLOSSARY.md defines the terms.
module RubyVersions
  BRANCHES_URL = "https://raw.githubusercontent.com/ruby/www.ruby-lang.org/master/_data/branches.yml"
  STATUS_ROLES = {
    "normal maintenance" => :supported,
    "legacy maintenance" => :supported,
    "preview" => :preview,
    "eol" => :retired
  }.freeze

  class Error < StandardError; end
  class UnknownStatus < Error; end
  class NoSupportedVersions < Error; end
  class SourceUnavailable < Error; end
  class LineNotFound < Error; end
  class NotInstallable < Error; end

  Versions = Data.define(:supported, :default, :preview) do
    def to_json_document
      "#{JSON.pretty_generate(to_h)}\n"
    end
  end

  DEFAULT_LINES = {
    "mise.toml" => [/^ruby = ".*"$/, %(ruby = "{version}")],
    "Dockerfile" => [/^ARG RUBY_VERSION=.*$/, "ARG RUBY_VERSION={version}"]
  }.freeze
  FLOOR_LINES = {
    "glyptodont.gemspec" => [/(required_ruby_version = Gem::Requirement\.new\(">= )[\d.]+("\))/, '\1{version}\2'],
    ".rubocop.yml" => [/^(  TargetRubyVersion: )[\d.]+$/, '\1{version}'],
    "README.md" => [/^(- Ruby )[\d.]+( or later,)/, '\1{version}\2'],
    "docs/index.html" => [/("softwareRequirements": "Ruby )[\d.]+( or later")/, '\1{version}\2']
  }.freeze
  CURRENT_FLOOR = /required_ruby_version = Gem::Requirement\.new\(">= ([\d.]+)"\)/

  module_function

  def installable(series, available)
    pattern = /\A#{Regexp.escape(series)}\.\d+(-(preview|rc)\d+)?\z/
    available.grep(pattern).max_by { |name| Gem::Version.new(name) } ||
      raise(NotInstallable, "No installable build of Ruby #{series} is available")
  end

  def update(root, source: method(:fetch))
    versions = generate(source:)
    File.write(File.join(root, "ci", "ruby_versions.json"), versions.to_json_document)
    rewrite_lines(root, DEFAULT_LINES, versions.default)
    versions
  end

  def raise_floor(root, source: method(:fetch))
    floor = generate(source:).supported.first
    return unless Gem::Version.new(floor) > Gem::Version.new(current_floor(root))

    rewrite_lines(root, FLOOR_LINES, floor)
    floor
  end

  def current_floor(root)
    File.read(File.join(root, "glyptodont.gemspec"))[CURRENT_FLOOR, 1] ||
      raise(LineNotFound, "glyptodont.gemspec has no required_ruby_version")
  end

  def rewrite_lines(root, lines, version)
    lines.each do |file, (pattern, template)|
      path = File.join(root, file)
      text = File.read(path)
      raise LineNotFound, "#{file} has no line matching #{pattern.inspect}" unless text.match?(pattern)

      File.write(path, text.sub(pattern, template.sub("{version}", version)))
    end
  end

  def generate(source: method(:fetch))
    versions_from(YAML.safe_load(source.call, permitted_classes: [Date]))
  end

  def fetch
    response = Net::HTTP.get_response(URI(BRANCHES_URL))
    raise SourceUnavailable, "#{BRANCHES_URL} responded with #{response.code}" unless response.is_a?(Net::HTTPSuccess)

    response.body
  end

  def versions_from(branches)
    names_by_role = branches.group_by { |branch| role(branch.fetch("status")) }
                            .transform_values { |group| version_names(group) }
    supported = names_by_role.fetch(:supported) { raise NoSupportedVersions, "ruby-lang lists no supported Ruby" }
    Versions.new(supported:, default: supported.last, preview: names_by_role.fetch(:preview, []).last)
  end

  def role(status)
    STATUS_ROLES.fetch(status) { raise UnknownStatus, "Unknown Ruby branch status: #{status.inspect}" }
  end

  def version_names(branches)
    branches.map { |branch| branch.fetch("name").to_s }.sort_by { |name| Gem::Version.new(name) }
  end
end
