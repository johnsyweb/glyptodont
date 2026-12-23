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

[Renovate](https://docs.renovatebot.com/) keeps dependencies up to date, using the
shared configuration in
[johnsyweb/renovate-config](https://github.com/johnsyweb/renovate-config). GitHub
merges its pull requests once the required `ci` check passes. Renovate leaves
Ruby itself alone: the [Ruby versions](#ruby-versions) workflow keeps the
supported and default Ruby current, and proposes raising the floor when a Ruby
reaches end of life.

After checking out the project, install [Mise](https://mise.jdx.dev/) (the only
external prerequisite). Then run `mise run setup`: it installs everything in
`mise.toml` (Ruby and CMake), the gem dependencies, and Git hooks that enforce
[Conventional Commits](https://www.conventionalcommits.org/) and run
`mise run cibuild` (RuboCop and RSpec) before each commit. Run `mise run lint`,
`mise run test` or `mise run cibuild` manually when needed (pass a path after
`--` to run a single spec file), and `mise run console` for an interactive
prompt. `mise tasks` lists them all.

To install this gem onto your local machine, run `bundle exec rake install`.

The [`Dockerfile`](Dockerfile) builds the gem from this checkout, so the image
always contains the code in the working tree. To try it, install
[Docker](https://docs.docker.com/get-docker/) and run:

```sh
docker build --tag glyptodont .
docker run --rm --volume "$PWD:/src" glyptodont --directory /src
```

CI builds the image and scans this repository with it on every push.

CI also tests every supported Ruby listed in `ci/ruby_versions.json`, and the
preview Ruby too, where a failure is allowed so that it warns you without
blocking a merge. The same checks run every Monday, so that a newly broken Ruby,
gem or base image is noticed without a push.

### Ruby versions

The [glossary](GLOSSARY.md) defines supported, default, preview and floor Rubies.
Every Monday the **Update Ruby versions** workflow reads
[ruby-lang's branch data](https://github.com/ruby/www.ruby-lang.org/blob/master/_data/branches.yml)
and, when something has changed, opens a pull request that updates
`ci/ruby_versions.json` (which feeds the CI matrix) and the default Ruby in
`mise.toml` and the `Dockerfile`. GitHub merges it once the required checks pass.
Run it by hand with `mise exec -- ruby ci/update-ruby-versions`, or run the
workflow from the Actions tab.

When the oldest supported Ruby is newer than the floor (the oldest Ruby that the
gem supports), the same workflow opens a separate pull request, labelled
`ruby-floor`, that raises `required_ruby_version`, RuboCop's `TargetRubyVersion`,
the Requirements below and the website's metadata, along with the same update to
the supported Rubies, so that its own CI no longer tests the Ruby it drops. It is
a breaking change (`feat!`), so it is never merged automatically: merging it
makes Release Please propose a major release.

The workflow authenticates as the same GitHub App as Release Please (see below),
which needs read and write access to contents, pull requests and issues (the last
for the `ruby-floor` label). That keeps the
commits signed and lets the pull request trigger CI.

### Releasing

This project uses [Conventional Commits](https://www.conventionalcommits.org/), and
releases are created by a bot.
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

### Website

The [documentation page](https://www.johnsy.com/glyptodont/) is `docs/index.html`. It shares the
header, navigation and footer of [johnsy.com](https://www.johnsy.com/), which publishes them under
`/chrome/v1/` and which this repository fetches each time the page is built, so a deployment picks up
changes to the main site and nothing is republished because the main site changed. Breadcrumbs and
everything else on the page stay here.

- Release Please updates the version the page advertises, between the `x-release-please` comments, in
  each release pull request.
- `mise run site` fetches the chrome and builds the page into `_site` with Jekyll (`docs/Gemfile`);
  `mise run site-chrome` fetches it alone, and `mise run check-site` checks the built page.
- CI builds and checks the page on every push and pull request. It deploys to GitHub Pages from
  `main`, and a deployment can be started by hand from the Actions tab (**Ruby**, then **Run workflow**)
  to pick up a change to johnsy.com without a commit. If johnsy.com cannot be reached, or a fragment is
  empty, the build fails, nothing is deployed and the previous page stays live.
- The repository's Pages source must be **GitHub Actions** (Settings, then Pages).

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
contains Glyptodont, Ruby (the default Ruby) and Git, for `linux/amd64` and `linux/arm64`. Its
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

      - name: Check TODOs
        run: docker run --rm --volume "$PWD:/src" johnsyweb/glyptodont:latest --directory /src --threshold 5 --max-age 7
```

Prefer to use the gem? Replace the last step with these two. They need Ruby, CMake
and `pkg-config` (GitHub's Ubuntu runners already have the latter two):

```yaml
      - uses: ruby/setup-ruby@v1
        with:
          ruby-version: ruby

      - name: Check TODOs
        run: |
          gem install glyptodont
          glyptodont --threshold 5 --max-age 7
```

#### Buildkite

Buildkite clones the full history by default. Use the Docker image with the
[Docker plugin](https://github.com/buildkite-plugins/docker-buildkite-plugin), so
that your agents need only Docker:

```yaml
steps:
  - label: ":scroll: Glyptodont - Getting TODOs Done!"
    plugins:
      - docker#v5:
          image: "johnsyweb/glyptodont:latest"
          command: ["--directory", "/src", "--threshold", "5", "--max-age", "7"]
          mount-checkout: false
          volumes:
            - ".:/src"
          workdir: /tmp
```

Prefer to use the gem? Your agents need Ruby, CMake and `pkg-config`:

```yaml
steps:
  - label: ":scroll: Glyptodont - Getting TODOs Done!"
    command: |
      gem install glyptodont
      glyptodont --threshold 5 --max-age 7
```

For all of the command-line options and configuration (`.glyptodont.yaml`), see the
[documentation](https://www.johnsy.com/glyptodont/).

To avoid TODO-style comments in documentation and changelogs causing noise, you
can list whole documentation files in the `documentation_files` key in
`.glyptodont.yaml` (e.g. `CHANGELOG.md`, `docs/index.html`). Those files will
be skipped entirely, while source files continue to be checked.

## Requirements

To run Glyptodont, either:

- Ruby 3.3 or later, Git, and CMake, `pkg-config`, make and a C compiler (to
  build the gem's native dependency), to use the gem; or
- [Docker](https://docs.docker.com/get-docker/), to use the image.

To develop it:

- [Mise](https://mise.jdx.dev/) — install once; `mise run setup` uses it to install
  Ruby and CMake from `mise.toml`.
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
