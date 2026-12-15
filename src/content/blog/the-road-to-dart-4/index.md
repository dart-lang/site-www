---
title: "The road to Dart 4"
description: >-
  Prepare your Dart apps and packages for Dart 4 by moving past pre-3.0
  language versions, removing legacy dependencies, and tracking upcoming
  deprecations.
publishDate: 2026-12-14
author: kevmoo
category: announcements
layout: blog
---

Dart 4 is on the horizon, and we're starting the preparation work early.
This upcoming major release focuses on removing long-standing legacy APIs,
unsupported architectures, and pre-3.0 language compatibility layers
so the SDK stays fast and easier to evolve.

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
Clearing out deprecated surfaces simplifies the toolchain,
aligns Dart web code with modern JavaScript interop and WebAssembly,
and lets the language keep moving forward.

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
means a package is already Dart 3 ready.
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

Each of the following confirmed changes links directly to its full migration
section on [Prepare for Dart 4][dart-4]:

:::important Legacy web libraries fail by default in Dart 3.15
Dart 3.15—the next stable release, expected in February 2027—flips
`--deprecated-js-interop` to `false`, making `--no-deprecated-js-interop`
the default behavior for web builds ([`dart-lang/sdk#64523`][sdk-64523]).
Test your web apps and packages on Dart 3.14 now;
if you hit a blocker on Dart 3.15, you can temporarily pass
`--deprecated-js-interop` until Dart 4 removes both the libraries and the flag.
:::

- **[Legacy web and JavaScript interop libraries][legacy-web].**
  `dart:html`, `dart:indexed_db`, `dart:js`, `dart:js_util`, `dart:svg`,
  `dart:web_audio`, `dart:web_gl`, and `package:js` are disabled by default
  in Dart 3.15 and removed in Dart 4.
  Test builds on Dart 3.14 with `--no-deprecated-js-interop`
  ([`dart-lang/sdk#63919`][sdk-63919]), migrate to [`package:web`][] and
  [`dart:js_interop`][], and update legacy `dart.library.html` or
  `dart.library.js` conditional imports to `dart.library.js_interop`.
- **[`dart:mirrors`][dart-mirrors].**
  Annotated `@deprecated` in Dart 3.14 and removed in Dart 4
  ([`dart-lang/sdk#44489`][sdk-44489]).
  Audit both direct imports and transitive dev or test dependencies,
  and replace reflection with static alternatives or code generation.
- **[`dart pub global` commands][pub-global].**
  `dart pub global` (`activate`, `run`, `list`, and `deactivate`)
  is discontinued in Dart 4 ([`dart-lang/sdk#64955`][sdk-64955])
  in favor of [`dart install`][], [`dart installed`][], [`dart uninstall`][],
  and [`dart run <package>@`][dart-run].
- **[`package:dart_internal`][dart-internal].**
  Discontinued and unsupported in Dart 4
  ([`dart-lang/language#4744`][language-4744]).
  Remove direct and transitive dependencies.
- **[Deprecated language syntax][language-syntax].**
  Multiple `show` or `hide` combinators on a single directive become
  a compile-time error in language version `3.15`
  ([`dart-lang/language#2824`][language-2824]).
  Legacy inline function-parameter and old-style `typedef` syntax
  are removed in language version `4.0`
  ([`dart-lang/language#2901`][language-2901],
  [`dart-lang/language#2517`][language-2517]);
  you can auto-fix both on Dart 3.x using [`dart fix`][].
- **[32-bit IA32 VM support][ia32].**
  Remaining 32-bit x86 VM support is removed in Dart 4
  ([`dart-lang/sdk#59698`][sdk-59698]).
  Migrate any remaining 32-bit builds or CI runners to x64 or ARM64.

[legacy-web]: /resources/dart-4-migration#legacy-web
[sdk-64523]: {{site.repo.dart.sdk}}/issues/64523
[sdk-63919]: {{site.repo.dart.sdk}}/issues/63919
[`package:web`]: /interop/js-interop/package-web
[`dart:js_interop`]: /interop/js-interop
[dart-mirrors]: /resources/dart-4-migration#dart-mirrors
[sdk-44489]: {{site.repo.dart.sdk}}/issues/44489
[pub-global]: /resources/dart-4-migration#pub-global
[sdk-64955]: {{site.repo.dart.sdk}}/issues/64955
[`dart install`]: /tools/dart-install
[`dart installed`]: /tools/dart-install#dart-installed
[`dart uninstall`]: /tools/dart-install#dart-uninstall
[dart-run]: /tools/dart-run#run-an-executable-from-a-remote-package
[dart-internal]: /resources/dart-4-migration#dart-internal
[language-4744]: {{site.repo.dart.lang}}/issues/4744
[language-syntax]: /resources/dart-4-migration#language-syntax
[language-2824]: {{site.repo.dart.lang}}/issues/2824
[language-2901]: {{site.repo.dart.lang}}/issues/2901
[language-2517]: {{site.repo.dart.lang}}/issues/2517
[`dart fix`]: /tools/dart-fix
[ia32]: /resources/dart-4-migration#ia32
[sdk-59698]: {{site.repo.dart.sdk}}/issues/59698

## Prepare your projects on Dart 3.14

Start with the checklist on [Prepare your project][how-to-prepare]
using Dart 3.14 or later:

1.  **Check your `environment.sdk` lower bound and dependencies.**
    If your lower bound is earlier than `3.0.0`, migrate manually to at least
    `^3.0.0` (or `^3.12.0`) using the [Dart 3 migration guide][] and remove
    `// @dart=2.x` overrides (`dart migrate` rejects packages earlier than `3.0.0`).
    If your lower bound is already `3.0.0` or later, run
    [`dart migrate --dry-run`][`dart migrate`] and `dart migrate --apply`
    to step forward across Dart 3.x releases
    (Pub workspaces aren't yet supported;
    tracked in [`dart-lang/sdk#65176`][sdk-65176]).
    Run `dart pub outdated` to spot pre-3.0 dependencies,
    and keep your upper bound at `<4.0.0`.
1.  **Verify web builds without legacy interop.**
    Run `dart compile js --no-deprecated-js-interop`
    or `flutter build web --no-deprecated-js-interop`
    before `--no-deprecated-js-interop` becomes the default in Dart 3.15.
1.  **Clear deprecation warnings and legacy dependencies.**
    Run `dart analyze` (with recommended lints enabled), `dart pub deps`,
    and `dart fix --apply`.
1.  **Update global CLI scripts and CI.**
    Replace `dart pub global` commands with `dart install`
    and `dart run <package>@`.

[how-to-prepare]: /resources/dart-4-migration#how-to-prepare
[Dart 3 migration guide]: /resources/dart-3-migration
[`dart migrate`]: /tools/dart-migrate
[sdk-65176]: {{site.repo.dart.sdk}}/issues/65176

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
