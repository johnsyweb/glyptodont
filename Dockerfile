ARG RUBY_VERSION=4.0

FROM ruby:${RUBY_VERSION}-slim AS builder
RUN apt-get update \
  && apt-get install --yes --no-install-recommends build-essential libgit2-dev pkg-config \
  && rm -rf /var/lib/apt/lists/*
WORKDIR /src
COPY glyptodont.gemspec CHANGELOG.md GLOSSARY.md LICENSE.txt README.md ./
COPY exe exe
COPY lib lib
RUN gem build glyptodont.gemspec \
  && gem install --no-document rugged -- --use-system-libraries \
  && gem install --no-document glyptodont-*.gem \
  && rm -rf /usr/local/bundle/cache /usr/local/bundle/gems/rugged-*/vendor /usr/local/bundle/gems/rugged-*/ext

FROM ruby:${RUBY_VERSION}-slim
LABEL maintainer="Pete Johns <paj+docker@johnsy.com>"
LABEL org.opencontainers.image.source="https://github.com/johnsyweb/glyptodont"
LABEL org.opencontainers.image.description="Use this image if you have ever deployed code to production without doing all of your to-dos"
LABEL org.opencontainers.image.licenses="MIT"
RUN apt-get update \
  && apt-get install --yes --no-install-recommends git libgit2-1.9 \
  && rm -rf /var/lib/apt/lists/*
RUN git config --system --add safe.directory '*'
COPY --from=builder /usr/local/bundle /usr/local/bundle
CMD ["--help"]
ENTRYPOINT ["glyptodont"]
