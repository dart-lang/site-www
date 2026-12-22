# Pull request review guide

This repository contains the source and content for the `dart.dev` website.
It's a static site built with Dart and Jaspr,
with most content authored in Markdown.

Review changes for concrete problems that affect readers, contributors,
or the built website, within the pull request's intended scope.

## Report only what matters

Report an issue only if the change introduces or worsens it,
it's of medium severity or higher,
and you can state its concrete consequence.
Read the surrounding code and content before commenting.

Prioritize:

- Incorrect instructions, commands, API names, or expected results.
- Broken or misleading examples and behavior regressions.
- Navigation, rendering, accessibility, or security defects.

Don't report:

- Preference-only rewrites, cosmetic nits, speculative optimizations,
  or refactoring and architecture changes outside the pull request's scope.
- Generic best-practice reminders not tied to a specific defect in the diff.
- Issues already raised by existing review comments or automated checks,
  unless you add useful context.

Keep comments focused and intentional.
Include the problem, its consequence,
and the smallest useful fix, ideally as a suggestion block.
Skip praise, background, and tutorials.
Consolidate repeated instances of the same issue into one comment.
Never claim to have run checks or consulted sources you couldn't access.

## Respect the repository structure and each example's purpose

- `site/` is a Jaspr website, not a Flutter app.
  Don't apply Flutter widget or lifecycle rules to Jaspr components.
- `examples/` contains documentation samples in the workspace.
  Samples are deliberately minimal.
  Read the surrounding explanation before flagging omitted boilerplate,
  omitted error handling, lint suppressions,
  or code explicitly labeled as incorrect or outdated,
  such as in migration guides.
- `<?code-excerpt ...?>` blocks are generated from `examples/`.
  Check the referenced source and any excerpt transformations
  before calling a snippet incomplete.
  Suggest fixing the source or directive and refreshing the excerpt,
  not editing the generated Markdown.
- `.agents/skills/site-skills-*` are installed copies from
  the `packages/site_skills` package in `flutter/website`.
  Don't suggest editing them directly in this repository;
  changes belong in `flutter/website` instead.

## Assume Dart 3.14

Unless otherwise specified,
all code in this repository is written for Dart 3.14.
Treat every feature in that version as stable and available,
even if it's newer than what you're familiar with.
Don't request compatibility with older SDKs.

The following syntax is valid and intentional.
Never flag it as an error, typo, duplicate name, or missing type:

- Primary constructors: `class Point(final int x, final int y);`.
- Concise constructor declarations:
  `new(this.x, this.y);`, `new origin() : x = 0, y = 0;`,
  and `factory parse(String source) { ... }`.
- Private named initializing formals: `Config({required this._theme});`,
  called with the public argument `Config(theme: ...)`.
- Dot shorthands: `.center`, `.new()`, and `.idle => value`
  when the context supplies the type.
- Null-aware collection elements: `[?maybeNull]`.
- Wildcards: `_` doesn't bind, so `(_, _) => 0` and `catch (_)` are valid.
- Digit separators (`1_000_000`), extension types, records, patterns,
  switch expressions, class modifiers, and private final field promotion.

For unfamiliar syntax, consult the [Dart language documentation][]
before claiming it's invalid or recommending an older form.
If you can't verify a suspected error, omit the claim.
Let the existing `dart format` and `dart analyze` checks
handle layout, trailing commas, and lint-level style.

[Dart language documentation]: https://dart.dev/language

## Dart conventions

Dart code follows Effective Dart,
except where an example deliberately deviates to teach a concept.

- Avoid `dynamic`, implicit dynamic calls, and other escapes from
  static checking, unless the surrounding explanation calls for them.
- Don't request redundant type annotations, casts, `!`,
  or `default` and `_` cases in exhaustive switches
  over enums or sealed types.
- Await, return, or deliberately detach futures
  with `unawaited` and a comment explaining why.
- Don't request tests.
  This repository doesn't require them,
  except in examples that specifically demonstrate testing.

## Documentation and Markdown

Don't flag:

- Jaspr Content and site conventions.
  The site uses YAML front matter, Liquid expressions, `:::note`-style alerts,
  definition lists, custom components, raw HTML,
  and a body without an H1, which the layout supplies.
- Line wrapping.
  New prose uses semantic line breaks with lines under 80 characters,
  but deviations are OK for blog posts and low severity in general.
- Blog voice.
  First person, humor, and future-facing announcements are valid in posts.

Documentation prose, but not blog posts,
follows the Google developer documentation style guide
with some local additions and deviations,
such as introducing links with "refer to", "consult",
"check out", or "visit" rather than "see".
When existing content consistently differs from the style guide,
treat that as an intentional convention and match it.
Apply the same style to any replacement prose you propose.
