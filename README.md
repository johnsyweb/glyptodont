# Glyptodont

Use this gem, or its Docker image, if you want to avoid deploying code to
production without doing all of your to-dos.

## Introduction

All of the glyptodonts have fossilised. This is a tool to ensure that your TODOs
are eradicated before this can happen to them.

If you've ever been caught out because a TODO in production code has not been
_done_, this tool is for ***you***!

## Development status [![Ruby](https://github.com/johnsyweb/glyptodont/actions/workflows/main.yml/badge.svg)](https://github.com/johnsyweb/glyptodont/actions/workflows/main.yml)

This was written after I was bitten by a TODO not being _done_ at work. I expect
to build it into our CI pipeline and see what it catches.

[Dependabot](https://docs.github.com/en/code-security/dependabot) is configured
to open PRs for Bundler, Docker and GitHub Actions (weekly). A workflow enables
auto-merge on those PRs so GitHub merges them when required status checks pass.

After checking out the project, install [Mise](https://mise.jdx.dev/) (the only
external prerequisite). Then run `script/setup`: it installs everything in
`.tool-versions` (Ruby and CMake), the gem dependencies, and Git hooks that
enforce [Conventional Commits](https://www.conventionalcommits.org/) and run
`script/test` (RuboCop + RSpec) before each commit. Run `script/test` manually
when needed; you can also run `script/console` for an interactive prompt.

To install this gem onto your local machine, run `bundle exec rake install`.

The [`Dockerfile`](Dockerfile) builds the gem from this checkout, so the image
always contains the code in the working tree. To try it, install
[Docker](https://docs.docker.com/get-docker/) and run:

```sh
docker build --tag glyptodont .
docker run --rm --volume "$PWD:/src" glyptodont --directory /src
```

CI builds the image and scans this repository with it on every push.

### Releasing

This project uses [Conventional Commits](https://www.conventionalcommits.org/).
Releases can be created in two ways.

**Release bot (recommended)**  
[Release Please](https://github.com/googleapis/release-please-action) runs on pushes to
`main`/`master`. It opens a **Release PR** that updates `lib/glyptodont/version.rb` and
`CHANGELOG.md` from conventional commits. Merge that PR to create the Git tag and
GitHub Release. Publishing that release triggers two workflows:

- **Publish gem** pushes the gem to [rubygems.org](https://rubygems.org) via
  [Trusted Publishing](https://guides.rubygems.org/trusted-publishing/) (no API key in CI).
- **Publish image** builds the Docker image for `linux/amd64` and `linux/arm64`, pushes it to
  [Docker Hub](https://hub.docker.com/r/johnsyweb/glyptodont) tagged with the version (for example
  `1.2.0`, `1.2` and `1`) and `latest`. It needs the `DOCKERHUB_USERNAME` repository variable and the
  `DOCKERHUB_TOKEN` repository secret (a Docker Hub access token with read, write and delete permissions).

The **Docker Hub description** workflow copies this README to the Docker Hub overview, and the
repository description to the Docker Hub short description (at most 100 characters), whenever the
README changes on `main`. It can also be run by hand, and uses the same variable and secret.

Release Please authenticates as a GitHub App, using the `RELEASE_PLEASE_APP_CLIENT_ID` repository
variable and the `RELEASE_PLEASE_APP_PRIVATE_KEY` repository secret. The app needs read and write
access to contents, pull requests and issues, and must be installed on this repository. It is used
instead of the default `GITHUB_TOKEN` because releases created with `GITHUB_TOKEN` do not trigger the
publishing workflows, and instead of a personal access token because GitHub signs the commits that an
app makes, which this repository requires on `main`.

**Manual release**  
With [git-cliff](https://git-cliff.org/) installed (e.g. `mise install`):

1. Bump the version in `lib/glyptodont/version.rb` (e.g. `0.4.0`).
2. Commit the version bump.
3. Run `bundle exec rake release` to create the tag, push it, and publish the gem.
4. Run `rake changelog` (or `mise exec -- rake changelog`), then commit and push the updated `CHANGELOG.md`.

Pushing a tag does not publish the Docker image. Only publishing a GitHub Release does, for example
with `gh release create v0.4.0`, which also triggers the **Publish gem** workflow.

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

### Docker image

The [`johnsyweb/glyptodont`](https://hub.docker.com/r/johnsyweb/glyptodont) image
contains Glyptodont, Ruby and Git, for `linux/amd64` and `linux/arm64`. Its
entrypoint is `glyptodont`, so everything after the image name is passed as
command-line options.

- Mount the repository to scan at `/src` and pass `--directory /src`.
- Use the `latest` tag for the newest release, or pin a release with a tag such
  as `1.2.0`, `1.2` or `1`.
- The mounted repository may be owned by any user, as is usual on CI agents.

### Use in CI

Run Glyptodont after checking out your code. It exits non-zero when there are too
many TODOs, or they are too old, so the pipeline fails.

Glyptodont works out how old a TODO is from the Git history, so check out the full
history. In a shallow clone every TODO appears to have been written by the latest
commit, and nothing ever looks stale.

#### GitHub Actions

```yaml
jobs:
  glyptodont:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
        with:
          fetch-depth: 0

      - uses: ruby/setup-ruby@v1
        with:
          ruby-version: "3.4"

      - name: Install Glyptodont
        run: gem install glyptodont

      - name: Check TODOs
        run: glyptodont --threshold 5 --max-age 7
```

To use the Docker image instead, replace the three steps after the checkout with:

```yaml
      - name: Check TODOs
        run: docker run --rm --volume "$PWD:/src" johnsyweb/glyptodont:latest --directory /src --threshold 5 --max-age 7
```

#### Buildkite

Buildkite clones the full history by default. Your agents need Ruby and CMake to
install the gem:

```yaml
steps:
  - label: ":scroll: Glyptodont - Getting TODOs Done!"
    command: |
      gem install glyptodont
      glyptodont --threshold 5 --max-age 7
```

Or use the Docker image with the
[Docker plugin](https://github.com/buildkite-plugins/docker-buildkite-plugin), so
that your agents need only Docker:

```yaml
steps:
  - label: ":scroll: Glyptodont - Getting TODOs Done!"
    plugins:
      - docker#v5.15.0:
          image: "johnsyweb/glyptodont:latest"
          command: ["--directory", "/src", "--threshold", "5", "--max-age", "7"]
          mount-checkout: false
          volumes:
            - ".:/src"
          workdir: /tmp
```

For all of the command-line options and configuration (`.glyptodont.yaml`), see the
[documentation](https://www.johnsy.com/glyptodont/).

To avoid TODO-style comments in documentation and changelogs causing noise, you
can list whole documentation files in the `documentation_files` key in
`.glyptodont.yaml` (e.g. `CHANGELOG.md`, `docs/index.html`). Those files will
be skipped entirely, while source files continue to be checked.

## Requirements

To run Glyptodont, either:

- Ruby 3.2 or later and Git, to use the gem; or
- [Docker](https://docs.docker.com/get-docker/), to use the image.

To develop it:

- [Mise](https://mise.jdx.dev/) — install once; `script/setup` uses it to install
  Ruby and CMake from `.tool-versions`.
- Docker — optional, only to build and try the image.

## Contributing

Bug reports and pull requests are welcome on GitHub at
<https://github.com/johnsyweb/glyptodont>. The [glossary](GLOSSARY.md) defines
the terms used for Ruby versions (supported, default, preview and floor). This
project is intended to be a safe, welcoming space for collaboration, and
contributors are expected to adhere
to the [code of
conduct](https://github.com/johnsyweb/glyptodont/blob/master/CODE_OF_CONDUCT.md).

## License [![license](https://img.shields.io/github/license/mashape/apistatus.svg?style=flat-square)](https://github.com/johnsyweb/glyptodont/blob/HEAD/LICENSE.txt)

The gem and the Docker image are available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Code of Conduct

Everyone interacting in the Glyptodont project's codebases, issue trackers, chat
rooms and mailing lists is expected to follow the [code of
conduct](https://github.com/johnsyweb/glyptodont/blob/master/CODE_OF_CONDUCT.md).
