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
  class DefaultNotFound < Error; end

  Versions = Data.define(:supported, :default, :preview) do
    def to_json_document
      "#{JSON.pretty_generate(to_h)}\n"
    end
  end

  DEFAULT_LINES = {
    "mise.toml" => [/^ruby = ".*"$/, ->(versions) { %(ruby = "#{versions.default}") }],
    "Dockerfile" => [/^ARG RUBY_VERSION=.*$/, ->(versions) { "ARG RUBY_VERSION=#{versions.default}" }]
  }.freeze

  module_function

  def update(root, source: method(:fetch))
    versions = generate(source:)
    File.write(File.join(root, "ci", "ruby_versions.json"), versions.to_json_document)
    DEFAULT_LINES.each { |file, (pattern, line)| rewrite_default(File.join(root, file), pattern, line.call(versions)) }
    versions
  end

  def rewrite_default(path, pattern, line)
    text = File.read(path)
    raise DefaultNotFound, "#{path} has no line matching #{pattern.inspect}" unless text.match?(pattern)

    File.write(path, text.sub(pattern) { line })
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
