# Glyptodont Ruby versions

How Glyptodont decides which Ruby releases it is built and tested against.

## Language

**Supported Ruby**:
A Ruby release that ruby-lang lists as normal or legacy maintenance. CI tests every supported Ruby.
_Avoid_: Active, current

**Default Ruby**:
The newest stable (non-preview) supported Ruby. It is the one used in development, in the Docker image and in the
documentation.
_Avoid_: Latest, main Ruby

**Preview Ruby**:
A Ruby release that ruby-lang lists as `preview`. CI tests it, but a failure does not fail the build.
_Avoid_: Beta, head

**Floor**:
The oldest supported Ruby, expressed as `required_ruby_version` and RuboCop's `TargetRubyVersion`. Raising it is a
breaking change.
_Avoid_: Minimum, baseline
