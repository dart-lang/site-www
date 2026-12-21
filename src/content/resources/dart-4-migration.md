---
title: Prepare for Dart 4
shortTitle: Dart 4
description: >-
  How to prepare your Dart apps and packages for
  upcoming breaking changes and removals in Dart 4.
---

Dart 4 removes legacy APIs, 32-bit IA32 support,
and language versions earlier than 3.0.

Dart 4 is tentatively scheduled for release in Q2'2027.

Use this guide on Dart 3.14 and later to audit your project
and migrate affected code before Dart 4 ships.

:::note Living guide
The Dart team updates this page as deprecations finalize
and implementation changes land.
Bookmark [dart.dev/dart-4][], follow the
[Dart 4 breaking changes tracking issue][sdk-65305], or
check out the [Dart changelog][] for release-by-release updates.
:::

:::flutter-note
This guide covers Dart language, core library, and SDK tool changes.
For Flutter framework, engine, and platform breaking changes,
refer to the [Flutter breaking changes documentation][flutter-breaking-changes].
:::

[dart.dev/dart-4]: {{site.url}}/dart-4
[sdk-65305]: {{site.repo.dart.sdk}}/issues/65305
[flutter-breaking-changes]: {{site.flutter-docs}}/release/breaking-changes

## Prepare your project {:#how-to-prepare}

To audit your app or package for confirmed Dart 4 changes,
verify that you're on Dart 3.14 or later (`dart --version`)
and run the checks that apply to your project:

- Update your `pubspec.yaml` file to
  [set SDK constraints][sdk-constraints] with a `3.0.0` or later
  lower bound (keeping `<4.0.0` as the upper bound) and
  migrate from [pre-3.0 language versions][language-version].
- Run `dart analyze` with recommended lints enabled to find
  [`dart:mirrors`][dart-mirrors] and [`dart:cli`][dart-cli] imports,
  as well as [deprecated language syntax][language-syntax].
- If you build for the web,
  test builds with `--no-deprecated-js-interop` to catch
  [legacy web and JS interop libraries][legacy-web].
- If you target the Dart VM or maintain packages,
  run `dart pub deps` to locate
  [`package:dart_internal`][dart-internal] and
  dependencies that import [`dart:mirrors`][dart-mirrors].
- If your scripts or CI pipelines invoke global CLI tools,
  replace [`dart pub global`][pub-global] commands.
- If you build or run on 32-bit x86 hosts,
  migrate builds and CI runners from [32-bit IA32 targets][ia32].

[sdk-constraints]: #sdk-constraints
[legacy-web]: #legacy-web
[dart-mirrors]: #dart-mirrors
[dart-internal]: #dart-internal
[dart-cli]: #dart-cli
[language-syntax]: #language-syntax
[pub-global]: #pub-global
[ia32]: #ia32

## Set SDK constraints for Dart 4 {:#sdk-constraints}

The breaking changes in Dart 4 fall into two categories,
explained in [Language versioning][]:

- **Unversioned changes** take effect as soon as
  you run on the SDK version that introduces the change,
  regardless of the constraint in your `pubspec.yaml` file.
- **Language-versioned changes** take effect only when
  your package's [language version][] reaches that version.
  Pub derives your language version
  from the lower bound of `environment.sdk`
  in your [`pubspec.yaml` file][sdk-constraints-doc].

:::note
In `environment.sdk`, [caret syntax][] such as `^3.12.0` is shorthand
for `'>=3.12.0 <4.0.0'`, so it keeps your upper bound below `4.0.0`.
Both `^2.19.0` (auto-upgraded on Dart 3) and `'>=2.19.0 <4.0.0'`
stay on language version `2.19` and stop resolving in Dart 4.
Unlike Dart 3, Dart 4 has no automatic `<4.0.0` upper-bound rewrite.
:::

For apps, set your lower bound to the latest stable SDK (such as `^3.14.0`).
For published packages, `^3.0.0` is the hard Dart 4 cutoff,
but targeting a recent release such as `^3.12.0` gives you newer language
features and formatting while continuing to support active users.
For full version-constraint rules, refer to
[SDK constraints][sdk-constraints-doc] and [Caret syntax][caret syntax].

[language version]: /language/versioning#language-version-numbers
[caret syntax]: /tools/pub/dependencies#caret-syntax

### Keep your SDK upper bound at `<4.0.0` {:#sdk-upper-bound}

:::important
Keep your SDK upper bound at `<4.0.0` (which `^3.x.y` sets automatically).
Don't publish packages with `<5.0.0` ahead of Dart 4 beta.
:::

Publishing `<5.0.0` before Dart 4 beta signals compatibility
with a major SDK release you haven't tested against,
which can break downstream consumers if
unversioned changes affect your package.
The Dart team plans to
publish official SDK upper-bound compatibility guidance ahead of Dart 4 beta.

## Dart 4 breaking changes {:#planned-changes}

The following sections cover confirmed removals and language changes
with steps you can take on Dart 3.14 and later.

### Migrate from pre-3.0 language versions {:#language-version}

Dart 4 removes support for [language versions][Language versioning]
earlier than `3.0` across pub, the analyzer, and all compilers and runtimes.
All Dart 3.x language versions (`3.0` and later) remain supported in Dart 4.

- **Scope:** Unversioned removal in Dart 4.
- **Timeline:** Migrate on Dart 3.x before upgrading.
  Deprecation warnings follow in upcoming Dart 3.x releases,
  and support is removed in Dart 4.
- **Tracking issue:** [`dart-lang/sdk#65203`][sdk-65203].

[sdk-65203]: {{site.repo.dart.sdk}}/issues/65203

#### Symptom {:#language-version-symptom}

In Dart 4, `dart pub get` fails to
resolve any package with an `environment.sdk` lower bound below `3.0.0`,
including ranges like `'>=2.19.0 <4.0.0'` and `^2.19.0`.
Any library with a per-library override below `3.0` (such as `// @dart=2.19`)
fails analysis and compilation.
Apps that depend on pre-3.0 packages can't upgrade to Dart 4
until those dependencies publish with a `>=3.0.0` lower bound.

#### Migrate your code {:#language-version-migrate}

1.  Inspect `environment.sdk` in your `pubspec.yaml` file and
    search your codebase for [library override comments][] that
    select a `2.x` language version (such as `// @dart=2.19`).
    To catch spacing variations around `=`,
    search using the following regular expression:

    ```plaintext
    ^\s*// *@dart *= *2\.\d+
    ```

1.  Follow the path for your current lower bound:

    | Current lower bound | Required path |
    | :--- | :--- |
    | **Below `3.0.0`** (for example, `'>=2.19.0 <4.0.0'`) | Update `environment.sdk` to at least `^3.0.0` (or `^3.12.0` for newer features), remove `// @dart=2.x` comments, and follow the [Dart 3 migration guide][]. Verify with [`dart analyze`][] and [`dart test`][]. (`dart migrate` rejects packages below `3.0.0`.) |
    | **`3.0.0` or later** (for example, `^3.0.0` or `^3.12.0`) | Your package clears the Dart 4 cutoff. To adopt newer Dart 3.x language versions on Dart 3.14 and later, preview changes with [`dart migrate --dry-run`][`dart migrate`], then run `dart migrate --apply`. |

    :::note
    `dart migrate` doesn't yet support [Pub workspaces][]
    (tracked in [`dart-lang/sdk#65176`][sdk-65176]).
    In a workspace, update each member's `pubspec.yaml` file and
    run [`dart fix --apply`][`dart fix`] and [`dart analyze`][]
    across the workspace.
    :::

1.  To check whether any of your dependencies still target pre-3.0 SDKs,
    run [`dart pub outdated`][] and upgrade outdated packages,
    or open an issue on unmaintained packages that block your upgrade.

[library override comments]: /language/versioning#library-override
[Dart 3 migration guide]: /resources/dart-3-migration
[`dart analyze`]: /tools/dart-analyze
[`dart test`]: /tools/dart-test
[`dart migrate`]: /tools/dart-migrate
[Pub workspaces]: /tools/pub/workspaces
[`dart pub outdated`]: /tools/pub/cmd/pub-outdated
[sdk-65176]: {{site.repo.dart.sdk}}/issues/65176

### Replace legacy web and JavaScript interop libraries {:#legacy-web}

Dart 4 removes the legacy browser and JavaScript interop libraries.

- **Scope:** Unversioned removal in Dart 4 (rejected by default in Dart 3.15).
- **Timeline:**
  - **Dart 3.14:** Check for legacy imports using `--no-deprecated-js-interop`.
  - **Dart 3.15 and later:** Legacy imports fail by default.
    Temporarily re-enable them using `--deprecated-js-interop`.
  - **Dart 4:** Legacy libraries and the flag are removed.
- **Tracking issue:** [`dart-lang/sdk#65222`][sdk-65222].

Dart 4 removes the following libraries:

- `dart:html`
- `dart:indexed_db`
- `dart:js`
- `dart:js_util`
- `dart:svg`
- `dart:web_audio`
- `dart:web_gl`
- `package:js`

[sdk-65222]: {{site.repo.dart.sdk}}/issues/65222

#### Symptom {:#legacy-web-symptom}

Web builds fail with compile-time errors when
your code or a transitive dependency imports a legacy web library
(unless you pass the temporary `--deprecated-js-interop` flag on Dart 3.15).
These libraries also don't compile to [WebAssembly][].

#### Migrate your code {:#legacy-web-migrate}

1.  To test your web build without legacy web libraries
    on Dart 3.14 and later, run:

    ```console
    $ dart compile js --no-deprecated-js-interop web/main.dart
    ```

    For Flutter web apps, run:

    ```console
    $ flutter build web --no-deprecated-js-interop
    ```

    To use the flag with `webdev` or with `build_web_compilers`,
    refer to [Disallow deprecated JS interop libraries][disallow-legacy].

1.  Replace `dart:html`, `dart:svg`, `dart:indexed_db`, `dart:web_audio`,
    and `dart:web_gl` imports with [`package:web`][].
1.  Replace `dart:js`, `dart:js_util`, and `package:js` usages
    with static [`dart:js_interop`][].
    For migration mappings, refer to [Past JS interop][].
1.  Update conditional imports that check `dart.library.html` or
    `dart.library.js` to check `dart.library.js_interop` instead.
    Under `--no-deprecated-js-interop` and WebAssembly,
    legacy `dart.library.*` conditions evaluate to `false`.

Migrating to `package:web` and `dart:js_interop` also
enables [WebAssembly compilation][WebAssembly] for your web apps and packages.

[disallow-legacy]: /interop/js-interop/past-js-interop#disallow-deprecated-js-interop
[`package:web`]: /interop/js-interop/package-web
[`dart:js_interop`]: /interop/js-interop
[Past JS interop]: /interop/js-interop/past-js-interop

### Remove `dart:mirrors` dependencies {:#dart-mirrors}

Dart 4 removes the experimental `dart:mirrors` core library from the SDK.
`dart:mirrors` is incompatible with ahead-of-time tree shaking and
isn't supported on web, WebAssembly, or Flutter targets.

- **Scope:** Unversioned removal in Dart 4.
- **Timeline:** Annotated `@deprecated` in Dart 3.14.
  Removed in Dart 4.
- **Tracking issue:** [`dart-lang/sdk#44489`][sdk-44489].

[sdk-44489]: {{site.repo.dart.sdk}}/issues/44489

#### Symptom {:#dart-mirrors-symptom}

Importing `dart:mirrors` emits `deprecated_member_use` warnings
on Dart 3.14 and later,
and fails with a compile-time error in Dart 4.

#### Migrate your code {:#dart-mirrors-migrate}

1.  To locate direct imports and transitive dependencies
    that use `dart:mirrors`,
    run `dart analyze` and `dart pub deps`.
1.  Remove or replace dependencies that import `dart:mirrors`:
    - **Direct dependencies.**
      Upgrade to a mirror-free release, remove the package, or migrate to
      a replacement.
      For `test_reflective_loader`, switch to standard `package:test`
      `group()` and `test()` calls.
      For other packages (such as `grinder` or `gcloud`), check for an
      updated release or mirror-free alternative, or file an issue with
      the package maintainer.
    - **Transitive dependencies.**
      Use `dart pub deps` to identify which direct dependency pulls in the
      package, upgrade that direct dependency, or open an issue on its
      repository.
1.  Replace your own runtime reflection with static or standard-library
    alternatives:
    - **Package or script URI lookups.**
      Use `Isolate.resolvePackageUriSync` from `dart:isolate` or
      `Platform.script` from `dart:io`.
    - **Static code inspection in tests and tools.**
      Use `package:analyzer` to inspect abstract syntax trees
      and resolved elements at analysis time.
    - **Enums, dispatch, and test registration.**
      Use `Enum.values`, `Enum.byName`, exhaustive `switch` expressions,
      and standard `package:test` `group()` and `test()` calls.
    - **Code generation.**
      Use [`build_runner`][] and `package:source_gen` for
      JSON encoding, dependency injection, and boilerplate generation.
    - **Pre-generated reflection.**
      If your workload requires reflection-like APIs,
      evaluate `package:reflectable`.

[`build_runner`]: /tools/build_runner

### Replace `dart pub global` commands {:#pub-global}

Dart 4 discontinues the `dart pub global` commands
(`activate`, `run`, `list`, and `deactivate`)
in favor of top-level `dart` commands
for installing and running CLI executables.
In Dart 4, `dart pub global` subcommands exit with an error
directing you to `dart install` or `dart run <package>@`.

- **Scope:** Unversioned CLI removal in Dart 4.
- **Timeline:** Replacements shipped in Dart 3.x
  (`dart install` in 3.10 and later, `dart run <package>@` in 3.12 and later).
  Deprecation warnings follow in an upcoming Dart 3.x release,
  and the commands are discontinued in Dart 4.
- **Tracking issue:** [`dart-lang/sdk#64955`][sdk-64955].

Replace `dart pub global` invocations in
developer docs, shell scripts, and CI pipelines
with their modern equivalents:

| Legacy command | Modern replacement |
| :--- | :--- |
| `dart pub global activate <package>` | [`dart install <package>`][`dart install`] |
| `dart pub global run <package>[:<executable>]` | [`dart run <package>[:<executable>]@`][dart-run] |
| `dart pub global list` | [`dart installed`][] |
| `dart pub global deactivate <package>` | [`dart uninstall <package>`][`dart uninstall`] |

To ensure tools installed with `dart install` are available to use,
refer to [Add installed tools to your PATH][].

:::flutter-note
The `flutter pub global` commands are affected too.
Replace them with the same `dart` commands from the preceding table.
Despite their names, `flutter install` and `flutter run` aren't replacements:
they install and run a Flutter app on a connected device.
:::

[sdk-64955]: {{site.repo.dart.sdk}}/issues/64955
[`dart install`]: /tools/dart-install
[dart-run]: /tools/dart-run#run-an-executable-from-a-remote-package
[`dart installed`]: /tools/dart-install#dart-installed
[`dart uninstall`]: /tools/dart-install#dart-uninstall
[Add installed tools to your PATH]: /tools/dart-install#add-installed-tools-to-your-path

### Remove `package:dart_internal` dependencies {:#dart-internal}

`package:dart_internal` is discontinued and won't support Dart 4.
Packages with direct or transitive dependencies on `package:dart_internal`
(for example, through legacy `package:observable`)
fail dependency resolution on Dart 4.

- **Scope:** Unversioned removal in Dart 4.
- **Timeline:** Discontinued during Dart 3.x.
  Support is removed in Dart 4.
- **Tracking issue:** [`dart-lang/language#4744`][language-4744].

To remove `package:dart_internal`:

1.  To check whether your project depends on `dart_internal`
    directly or transitively, run `dart pub deps`.
1.  Remove the dependency or migrate away from packages
    that still require `dart_internal`,
    then run `dart pub upgrade` and `dart test`.

[language-4744]: {{site.repo.dart.lang}}/issues/4744

### Remove `dart:cli` imports and `waitFor` flags {:#dart-cli}

Dart 4 removes the remaining deprecated `dart:cli` library stub
and the leftover `--enable-deprecated-wait-for` VM flag.
Dart 3.4 removed `waitFor` ([`dart-lang/sdk#52121`][sdk-52121]),
leaving `dart:cli` with no exported APIs and
the flag as a no-op.

- **Scope:** Unversioned library and VM flag removal in Dart 4.
- **Timeline:** Dart 3.4 removed `waitFor`.
  Dart 4 removes the remaining `dart:cli` stub and VM flag.
- **Tracking issue:** [`dart-lang/sdk#65304`][sdk-65304].

To clean up remaining references:

1.  Run `dart analyze` to locate and delete any
    remaining `import 'dart:cli';` directives.
1.  Remove `--enable-deprecated-wait-for` from any scripts,
    launch configs, or CI invocations.

[sdk-52121]: {{site.repo.dart.sdk}}/issues/52121
[sdk-65304]: {{site.repo.dart.sdk}}/issues/65304

### Update deprecated language syntax {:#language-syntax}

Two legacy syntax forms become compile-time errors
in Dart 3.15 and Dart 4.
Both changes are language-versioned,
so you can clean them up before bumping your language version.

#### Multiple `show` or `hide` combinators on one directive {:#show-hide-combinators}

- **Scope:** Language-versioned change starting in language version `3.15`.
- **Tracking issue:** [`dart-lang/language#2824`][language-2824].

Combining multiple `show` or `hide` combinators
on a single `import` or `export` directive
becomes a compile-time error in language version `3.15`.
Consolidate each directive to at most one `show` or one `hide` clause:

```dart
// Before:
import 'package:collection/collection.dart'
    show ListEquality, MapEquality
    hide MapEquality;

// After:
import 'package:collection/collection.dart' show ListEquality;
```

[language-2824]: {{site.repo.dart.lang}}/issues/2824

#### Legacy function type and `typedef` syntax {:#legacy-function-syntax}

- **Scope:** Language-versioned change in language version `4.0`.
- **Tracking issues:** [`dart-lang/language#2901`][language-2901] and
  [`dart-lang/language#2517`][language-2517].

Dart 4 removes legacy inline function-parameter syntax
(`void f(bool callback(int x))`) and
old-style function `typedef` syntax (`typedef void Handler(int x);`).
Migrate both forms to modern generic function type syntax:

```dart
// Before:
typedef void Handler(int value);
void register(bool predicate(int value)) {}

// After:
typedef Handler = void Function(int value);
void register(bool Function(int value) predicate) {}
```

To detect and auto-fix both patterns on Dart 3.x,
enable [`prefer_generic_function_type_aliases`][] and
[`use_function_type_syntax_for_parameters`][]
in your `analysis_options.yaml` file
(both are included in `package:lints/recommended.yaml`
and `package:flutter_lints`),
then run [`dart fix --apply`][`dart fix`]:

```console
$ dart fix --apply --code=prefer_generic_function_type_aliases,use_function_type_syntax_for_parameters
```

[language-2901]: {{site.repo.dart.lang}}/issues/2901
[language-2517]: {{site.repo.dart.lang}}/issues/2517
[`prefer_generic_function_type_aliases`]: /tools/linter-rules/prefer_generic_function_type_aliases
[`use_function_type_syntax_for_parameters`]: /tools/linter-rules/use_function_type_syntax_for_parameters

### Migrate from 32-bit IA32 targets {:#ia32}

Dart 4 removes all remaining support for 32-bit x86 (IA32) on the Dart VM.
Prebuilt IA32 SDK downloads are already discontinued on `dart.dev`,
and building or running the Dart 4 VM on 32-bit x86 hosts or toolchains
isn't supported.

- **Scope:** Unversioned VM removal in Dart 4.
- **Timeline:** Dart 3.8 discontinued prebuilt IA32 SDK downloads
  ([`dart-lang/sdk#59698`][sdk-59698]).
  Dart 4 removes remaining VM and build support.
- **Tracking issue:** [`dart-lang/sdk#65303`][sdk-65303].

Move any remaining 32-bit x86 builds, CI runners, or deployment environments
to 64-bit architectures (x64 or ARM64).

[sdk-59698]: {{site.repo.dart.sdk}}/issues/59698
[sdk-65303]: {{site.repo.dart.sdk}}/issues/65303

## Stay up to date

To track confirmed Dart 4 breaking changes,
follow [`dart-lang/sdk#65305`][sdk-65305].
You can also check the [Dart changelog][] or
report migration blockers in the [Dart SDK repository][dart-sdk-issues].

[Dart changelog]: /changelog
[dart-sdk-issues]: {{site.repo.dart.sdk}}/issues
[language-version]: #language-version
[Language versioning]: /language/versioning
[sdk-constraints-doc]: /tools/pub/pubspec#sdk-constraints
[`dart fix`]: /tools/dart-fix
[WebAssembly]: /web/wasm
