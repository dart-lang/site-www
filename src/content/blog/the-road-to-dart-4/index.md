---
title: "The road to Dart 4"
description: >-
  Prepare your Dart apps and packages for Dart 4 by moving past pre-3.0
  language versions, removing legacy dependencies, and tracking upcoming
  deprecations.
publishDate: 2026-12-17
author: kevmoo
image: images/road-to-dart-4.webp
category: announcements
layout: blog
---

It's been nearly four years since Dart 3 brought sound null safety to the
ecosystem.
Now Dart 4 is on the horizon (tentatively scheduled for Q2 2027),
and we're starting the preparation work early.
This major release focuses on clearing out long-standing legacy APIs,
unsupported architectures, and pre-3.0 language versions
so the SDK stays fast and the API surface remains compact and understandable.

<DashImage src="images/road-to-dart-4.webp" alt="3D illustration of Dash wearing a backpack walking along a winding blue road over rolling blue hills toward a white Dart 4 signpost topped with the Dart logo." />

To give you a single place to track what's changing and what you can do today,
we published the living [Prepare for Dart 4][dart-4] guide.
Bookmark it for confirmed removals, SDK constraint guidance,
and step-by-step migration instructions as Dart 4 develops.

:::flutter-note
This post and [Prepare for Dart 4][dart-4] cover Dart language,
core library, and SDK tool changes that apply to both Dart and Flutter projects.
For Flutter framework, engine, and platform breaking changes,
refer to the [Flutter breaking changes documentation][flutter-breaking-changes].
:::

[flutter-breaking-changes]: {{site.flutter-docs}}/release/breaking-changes

## Why evolving the SDK matters

We know breaking changes take real effort, so we make them intentionally
when they deliver real value to developers and the ecosystem,
and we're sharing these updates well ahead of time.
Clearing out old browser libraries, runtime reflection, and pre-3.0 language
modes simplifies the toolchain and lets us ship new Dart features faster.
It also leaves a smaller, cleaner API surface that's easier for both
developers and AI coding agents to work with, while aligning Dart web apps
with modern JavaScript interop and WebAssembly.

Unlike Dart 3's null safety transition, Dart 4 keeps support for every
Dart 3.x language version.
If your project already targets Dart 3.0 or later and avoids legacy web
libraries and `dart:mirrors`, you're already in good shape.
This post highlights confirmed removals you can prepare for on Dart 3.14 and
later, and we'll keep [Prepare for Dart 4][dart-4] updated as we get closer
to beta.

## Dart 4 requires language version 3.0 or later

The biggest shift in Dart 4 is raising the minimum supported
[language version][language versions] to `3.0` across Pub, the analyzer,
and all Dart compilers and runtimes.
Every Dart 3.x language version remains supported, covering roughly four
years of releases since May 2023.

A package's language version comes from the lower bound of its
`environment.sdk` constraint in `pubspec.yaml`.
A constraint like `sdk: '>=2.19.0 <4.0.0'` lets a package resolve on a
Dart 3 SDK, but one common trap is assuming it also opts the package into
a Dart 3 language version.
Instead, the package still compiles as language version `2.19` and won't
resolve in Dart 4.

For example, updating a `2.19` constraint to Dart 3 in `pubspec.yaml`
looks like this:

```diff title="pubspec.yaml"
 environment:
-  sdk: '>=2.19.0 <4.0.0'
+  sdk: ^3.12.0
```

Libraries with per-library overrides earlier than `3.0`
(such as `// @dart=2.19`) also fail analysis and compilation in Dart 4.

Set your SDK constraint to at least `^3.0.0`, and consider targeting a recent
release such as `^3.12.0` for published packages (or `^3.14.0` for apps) to
pick up newer language features and formatting.
Keep your upper bound at `<4.0.0`, which `^3.x.y` sets automatically.
Don't publish packages with `<5.0.0` before Dart 4 beta, because unversioned
changes in untested builds can break downstream users.
We'll publish official upper-bound guidance at
[Set SDK constraints for Dart 4][sdk-constraints] ahead of beta.

If you maintain an app, run `dart pub outdated` to spot dependencies still
pinned below `3.0.0`.
For full migration steps, refer to
[Migrate from pre-3.0 language versions][language-version].

[language versions]: /language/versioning
[language-version]: /resources/dart-4-migration#language-version

## What else is leaving the SDK

Beyond language versions, a handful of long-deprecated libraries and tools
are also leaving the SDK.
Each linked item points to full migration steps and tracking issues on
[Prepare for Dart 4][dart-4].

### Dart 3.15 (expected February 2027)

Dart 3.15 disables
[legacy web and JavaScript interop libraries][legacy-web] (such as `dart:html`,
`dart:js`, and `package:js`) by default before Dart 4 removes them completely.
Test your web builds on Dart 3.14 now and migrate to `package:web` and
`dart:js_interop`, which also unlocks WebAssembly support.

### Dart 4 (tentatively Q2 2027)

- **[Move off `dart:mirrors`][dart-mirrors].**
  Dart 3.14 deprecates runtime reflection, and Dart 4 removes it.
  If you build Dart VM apps or packages, check direct and transitive
  dependencies and switch to static alternatives or code generation.
- **[Switch from `dart pub global` to `dart install`][pub-global].**
  Dart 4 discontinues `dart pub global` commands in favor of `dart install`
  and one-off execution with `dart run <package>@`.
  Update your local workflows and CI scripts.
- **[Remove `package:dart_internal`][dart-internal].**
  This package is discontinued and won't support Dart 4.
  It's often pulled in transitively by older packages, so audit your dependency
  tree and remove any remaining references.
- **[Move off 32-bit x86 (IA32) VM builds][ia32].**
  Dart 4 removes remaining 32-bit x86 VM support (32-bit ARM targets aren't
  affected).
  Migrate any 32-bit x86 builds or CI runners to x64 or ARM64.

[legacy-web]: /resources/dart-4-migration#legacy-web
[dart-mirrors]: /resources/dart-4-migration#dart-mirrors
[pub-global]: /resources/dart-4-migration#pub-global
[dart-internal]: /resources/dart-4-migration#dart-internal
[ia32]: /resources/dart-4-migration#ia32

## Get a head start on Dart 3.14

You don't need to wait for Dart 4 beta to see where your project stands.
Start with the audit checklist in [Prepare your project][how-to-prepare]
using Dart 3.14 or later, and run [`dart analyze`][] and [`dart fix`][] to
catch and clear deprecation warnings early.
If your package already has a `3.0.0` or later SDK lower bound, you can also
run [`dart migrate`][] to step smoothly across Dart 3.x releases
(note that Pub workspaces aren't supported yet).

[how-to-prepare]: /resources/dart-4-migration#how-to-prepare
[`dart migrate`]: /tools/dart-migrate
[`dart analyze`]: /tools/dart-analyze
[`dart fix`]: /tools/dart-fix

## The road ahead

Here's how migration checks and updates roll out across Dart 3.14 and
upcoming releases:

- **Dart 3.14 (available now).** Adds opt-in `--no-deprecated-js-interop`
  checks, `dart:mirrors` deprecation warnings, `dart migrate` for `>=3.0.0`
  packages, and the living [Prepare for Dart 4][dart-4] guide.
- **Dart 3.15 (expected in February 2027).** Makes `--no-deprecated-js-interop`
  the default (with `--deprecated-js-interop` as a temporary opt-in) and
  publishes finalized deprecation details on [Prepare for Dart 4][dart-4].
- **Dart 4 beta.** Publishes official SDK upper-bound guidance at
  [Set SDK constraints for Dart 4][sdk-constraints] alongside pre-release
  SDK builds for end-to-end testing.
- **Dart 4 stable (tentatively Q2 2027).** Completes these removals and
  transitions [Prepare for Dart 4][dart-4] into the Dart 4 migration guide.

Preparing the ecosystem for a major release is a shared effort, and we
appreciate everyone who maintains packages and tests early.
Bookmark [dart.dev/dart-4][dart-4-short], [update to Dart 3.14][get-dart]
(or run [`flutter upgrade`][flutter-upgrade]), and report any migration
blockers on the [Dart SDK issue tracker][sdk-issues] so we can smooth out
bumps on the road to Dart 4 together.

[dart-4]: /resources/dart-4-migration
[dart-4-short]: {{site.url}}/dart-4
[sdk-constraints]: /resources/dart-4-migration#sdk-constraints
[get-dart]: /get-dart
[sdk-issues]: {{site.repo.dart.sdk}}/issues
[flutter-upgrade]: {{site.flutter-docs}}/install/upgrade
