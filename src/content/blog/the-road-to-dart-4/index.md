---
title: "The road to Dart 4"
description: >-
  Prepare your Dart apps and packages for Dart 4 by moving past pre-3.0
  language versions, removing legacy dependencies, and tracking upcoming
  deprecations.
publishDate: 2026-12-14
author: kevmoo
image: images/road-to-dart-4.webp
category: announcements
layout: blog
---

Dart 4 is on the horizon, and we're starting the preparation work early.
This upcoming major release focuses on removing long-standing legacy APIs,
unsupported architectures, and pre-3.0 language compatibility layers
so the SDK stays fast, and the API surface stays compact and understandable.

<DashImage src="images/road-to-dart-4.webp" alt="Illustrated winding road over green hills leading toward a glowing Dart logo on the horizon, with traffic cones, a small barricade, and a green highway sign pointing ahead to Dart 4." />

To give you a single place to track what's changing and what you can do now,
we published a new living preparation guide at [dart.dev/dart-4][dart-4-short]
([Prepare for Dart 4][dart-4]).
Bookmark it for confirmed removals, SDK constraint guidance,
and copy-paste migration commands as Dart 4 develops.

:::flutter-note
This post and [Prepare for Dart 4][dart-4] cover Dart language,
core library, and SDK tool changes that apply to both Dart and Flutter projects.
For Flutter framework, engine, and platform breaking changes,
refer to the [Flutter breaking changes documentation][flutter-breaking-changes].
:::

[flutter-breaking-changes]: {{site.flutter-docs}}/release/breaking-changes

## Why Dart 4 drops legacy weight

Maintaining legacy browser libraries, runtime reflection,
32-bit x86 builds, and pre-3.0 language modes adds ongoing cost
across pub, the analyzer, the Dart VM, and the web compilers.
Clearing out deprecated surfaces simplifies the toolchain and leaves
a smaller, tighter API surface that is easier for both developers and
coding agents to work with.
It also aligns Dart web code with modern JavaScript interop and WebAssembly
so the language can keep moving forward.

Dart 4 is still in development.
This post highlights confirmed changes you can act on using Dart 3.14 and later,
and we'll update [Prepare for Dart 4][dart-4] as deprecations finalize
and implementation changes land.

## Move past pre-3.0 language versions

Dart 4 removes support for [language versions][] earlier than `3.0`
across pub, the analyzer, and all compilers and runtimes
([`dart-lang/sdk#65203`][sdk-65203]).
All Dart 3.x language versions (`3.0` and later) remain supported in Dart 4.

One common trap is assuming a constraint like `sdk: '>=2.19.0 <4.0.0'`
(or `sdk: ^2.19.0`, which Dart 3 automatically upgraded for resolution)
means a package fully uses Dart 3.
Resolving on Dart 3 doesn't opt your package into Dart 3 language semantics:
it still compiles as language version `2.19` and will fail to resolve in Dart 4.
Libraries with per-library overrides earlier than `3.0`
(such as `// @dart=2.19`) will also fail analysis and compilation.

```yaml
# Still language version 2.19 (won't resolve in Dart 4):
environment:
  sdk: '>=2.19.0 <4.0.0'

# Opts into Dart 3 language semantics (ready for the 3.0 cutoff):
environment:
  sdk: ^3.12.0
```

Raise your lower bound to at least `^3.0.0`—and consider targeting
a recent release such as `^3.12.0` for published packages (or `^3.14.0` for apps)
to pick up newer language features and formatting.
At the same time, keep your upper bound at `<4.0.0`
(which `^3.x.y` sets automatically).
Don't publish packages with `<5.0.0` ahead of Dart 4 beta;
we'll publish official SDK upper-bound compatibility guidance at
[Set SDK constraints for Dart 4][sdk-constraints] before beta.
For full migration steps, refer to
[Migrate from pre-3.0 language versions][language-version].

[language versions]: /language/versioning
[sdk-65203]: {{site.repo.dart.sdk}}/issues/65203
[language-version]: /resources/dart-4-migration#language-version

## Key removals you can prepare for now

Each of the following changes links to full migration steps and
tracking issues on [Prepare for Dart 4][dart-4].

### Preparing for Dart 3.15

- **[Stop using legacy web and JavaScript interop libraries][legacy-web].**
  Dart 3.15—the next stable release, expected in February 2027—disables
  legacy web and JS libraries (such as `dart:html`, `dart:js`, and
  `package:js`) by default, before Dart 4 removes them completely.
  Test your web builds on Dart 3.14 now and migrate to the modern web and JS
  packages (if you hit a blocker on Dart 3.15, you can temporarily opt back in
  with `--deprecated-js-interop`).

### Preparing for Dart 4

- **[Move off `dart:mirrors`][dart-mirrors].**
  Runtime reflection is deprecated in Dart 3.14 and removed in Dart 4.
  Audit direct and transitive dependencies and switch to static alternatives
  or code generation.
- **[Switch from `dart pub global` to `dart install`][pub-global].**
  The `dart pub global` commands are discontinued in Dart 4 in favor of
  `dart install` and `dart run <package>@`.
  Update your local workflows and CI scripts.
- **[Remove `package:dart_internal`][dart-internal].**
  This package is discontinued and won't support Dart 4.
  Remove any direct or transitive dependencies.
- **[Update deprecated language syntax][language-syntax].**
  Multiple `show` or `hide` combinators become an error in language version
  `3.15`, and legacy function-parameter and `typedef` syntax are removed in
  language version `4.0`.
  Use `dart fix` on Dart 3.x to migrate the legacy parameter and
  `typedef` syntax.
- **[Move off 32-bit IA32 builds][ia32].**
  Remaining 32-bit x86 VM support is removed in Dart 4.
  Migrate any remaining 32-bit builds or CI runners to x64 or ARM64.

[legacy-web]: /resources/dart-4-migration#legacy-web
[dart-mirrors]: /resources/dart-4-migration#dart-mirrors
[pub-global]: /resources/dart-4-migration#pub-global
[dart-internal]: /resources/dart-4-migration#dart-internal
[language-syntax]: /resources/dart-4-migration#language-syntax
[ia32]: /resources/dart-4-migration#ia32

## Start preparing on Dart 3.14

Work through the copy-paste checklist on
[Prepare your project][how-to-prepare] using Dart 3.14 or later.
If your package already specifies a `3.0.0` or later SDK lower bound,
run [`dart migrate`][] to step forward across Dart 3.x releases
(Pub workspaces aren't yet supported), and use [`dart analyze`][] and
[`dart fix`][] to clear warnings early.

[how-to-prepare]: /resources/dart-4-migration#how-to-prepare
[`dart migrate`]: /tools/dart-migrate
[`dart analyze`]: /tools/dart-analyze
[`dart fix`]: /tools/dart-fix

## What's ahead

We'll roll out migration checks and updates across the upcoming releases:

- **Dart 3.14:** Opt-in `--no-deprecated-js-interop` checks,
  `dart:mirrors` deprecation warnings, `dart migrate` for `>=3.0.0` packages,
  and the living [Prepare for Dart 4][dart-4] guide.
- **Dart 3.15 (expected in February 2027):** `--no-deprecated-js-interop`
  becomes the default (with `--deprecated-js-interop` as a temporary opt-in),
  multiple `show` or `hide` combinators become an error in language
  version `3.15`, and finalized deprecation details are published on
  [Prepare for Dart 4][dart-4].
- **Dart 4 beta:** Official SDK upper-bound compatibility guidance
  published at [Set SDK constraints for Dart 4][sdk-constraints],
  alongside pre-release SDK builds for end-to-end testing.
- **Dart 4 stable:** Removals take effect and
  [Prepare for Dart 4][dart-4] becomes the Dart 4 migration guide.

Bookmark [dart.dev/dart-4][dart-4-short], [update to Dart 3.14][get-dart],
and report any migration blockers on the
[Dart SDK issue tracker][sdk-issues].

[dart-4]: /resources/dart-4-migration
[dart-4-short]: {{site.url}}/dart-4
[sdk-constraints]: /resources/dart-4-migration#sdk-constraints
[get-dart]: /get-dart
[sdk-issues]: {{site.repo.dart.sdk}}/issues
