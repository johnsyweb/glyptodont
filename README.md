# Glyptodont

Use this gem if you want to avoid deploying code to production without doing all
of your to-dos.

## Introduction

All of the glyptodonts have fossilised. This is a tool to ensure that your TODOs
are eradicated before this can happen to them.

If you've ever been caught out because a TODO in production code has not been
_done_, this gem is for ***you***!

## Development status [![Ruby](https://github.com/johnsyweb/glyptodont/actions/workflows/main.yml/badge.svg)](https://github.com/johnsyweb/glyptodont/actions/workflows/main.yml)

This was written after I was bitten by a TODO not being _done_ at work. I expect
to build it into our CI pipeline and see what it catches.

[Dependabot](https://docs.github.com/en/code-security/dependabot) is configured
to open PRs for Bundler and GitHub Actions (weekly). A workflow enables
auto-merge on those PRs so GitHub merges them when required status checks pass.

After checking out the project, install [Mise](https://mise.jdx.dev/) (the only
external prerequisite). Then run `script/setup`: it installs everything in
`.tool-versions` (Ruby and CMake), the gem dependencies, and Git hooks that
enforce [Conventional Commits](https://www.conventionalcommits.org/) and run
`script/test` (RuboCop + RSpec) before each commit. Run `script/test` manually
when needed; you can also run `script/console` for an interactive prompt.

To install this gem onto your local machine, run `bundle exec rake install`.

### Releasing

This project uses [Conventional Commits](https://www.conventionalcommits.org/).
Releases can be created in two ways.

**Release bot (recommended)**  
[Release Please](https://github.com/googleapis/release-please-action) runs on pushes to
`main`/`master`. It opens a **Release PR** that updates `lib/glyptodont/version.rb` and
`CHANGELOG.md` from conventional commits. Merge that PR to create the Git tag and
GitHub Release; the gem is then published to [rubygems.org](https://rubygems.org) via
[Trusted Publishing](https://guides.rubygems.org/trusted-publishing/) (no API key in CI), and the
Docker image is published to [Docker Hub](https://hub.docker.com/r/johnsyweb/glyptodont) using the
`DOCKERHUB_USERNAME` repository variable and `DOCKERHUB_TOKEN` repository secret.
Release Please authenticates with the `RELEASE_PLEASE_TOKEN` repository secret (a personal access
token with read and write access to contents and pull requests), because releases created with the
default `GITHUB_TOKEN` do not trigger the publishing workflows.

**Manual release**  
With [git-cliff](https://git-cliff.org/) installed (e.g. `mise install`):

1. Bump the version in `lib/glyptodont/version.rb` (e.g. `0.4.0`).
2. Commit the version bump.
3. Run `bundle exec rake release` to create the tag, push it, and publish the gem.
4. Run `rake changelog` (or `mise exec -- rake changelog`), then commit and push the updated `CHANGELOG.md`.

## Getting started [![Gem version](https://img.shields.io/gem/v/glyptodont.svg?style=flat-square)](https://github.com/johnsyweb/glyptodont) [![Gem downloads](https://img.shields.io/gem/dt/glyptodont.svg?style=flat-square)](https://rubygems.org/gems/glyptodont)

Add this line to your application's Gemfile:

```ruby
gem 'glyptodont'
```

And then execute:

```sh
bundle install
```

Or install it yourself as:

```sh
gem install glyptodont
```

Or run it in a container, so that your CI agents don't need Ruby:

```sh
docker run --rm -v "$PWD:/src" johnsyweb/glyptodont:latest --directory /src
```

For usage, command-line options, configuration (`.glyptodont.yaml`), and CI
examples (GitHub Actions, Buildkite, Docker), see the [documentation](https://www.johnsy.com/glyptodont/).

To avoid TODO-style comments in documentation and changelogs causing noise, you
can list whole documentation files in the `documentation_files` key in
`.glyptodont.yaml` (e.g. `CHANGELOG.md`, `docs/index.html`). Those files will
be skipped entirely, while source files continue to be checked.

## Requirements

- [Mise](https://mise.jdx.dev/) — install once; `script/setup` uses it to install
  Ruby and CMake from `.tool-versions`.
- Git — for development and for the rugged gem at runtime.

## Contributing

Bug reports and pull requests are welcome on GitHub at
<https://github.com/johnsyweb/glyptodont>. This project is intended to be a
safe, welcoming space for collaboration, and contributors are expected to adhere
to the [code of
conduct](https://github.com/johnsyweb/glyptodont/blob/master/CODE_OF_CONDUCT.md).

## License [![license](https://img.shields.io/github/license/mashape/apistatus.svg?style=flat-square)](https://github.com/johnsyweb/glyptodont/blob/HEAD/LICENSE.txt)

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Code of Conduct

Everyone interacting in the Glyptodont project's codebases, issue trackers, chat
rooms and mailing lists is expected to follow the [code of
conduct](https://github.com/johnsyweb/glyptodont/blob/master/CODE_OF_CONDUCT.md).
