---
title: Prepare for Dart 4
shortTitle: Prepare for Dart 4
description: >-
  How to prepare your Dart apps and packages for upcoming breaking changes
  and removals in Dart 4.
---

Dart 4 is an upcoming major release focused on removing legacy APIs,
unsupported architectures, and pre-3.0 language compatibility layers.
Most preparation work happens today on Dart 3.14 and later,
well before Dart 4 ships.

:::note
**This is a living guide.**
The Dart team updates this page as deprecations finalize in Dart 3.15
and as Dart 4 beta becomes available.
Bookmark `/dart-4` or check out the [Dart changelog][]
for release-by-release updates.

**Building with Flutter?**
This guide covers Dart language, core library, and SDK tool changes.
For Flutter framework, engine, and platform breaking changes,
review the [Flutter breaking changes documentation][flutter-breaking-changes].
:::

## Prepare your project today {:#how-to-prepare}

Run these steps on Dart 3.14 or later to audit your app or package
for confirmed Dart 4 removals and deprecations.

1. **Check your minimum SDK constraint in `pubspec.yaml`.**

   Your next step depends on the lower bound of `environment.sdk`:

   | Current lower bound | Required path |
   | :--- | :--- |
   | **Below `3.0.0`** (for example, `'>=2.19.0 <4.0.0'`) | Migrate manually to `^3.0.0` (or newer) using the [Dart 3 migration guide][]. Resolving on Dart 3 does _not_ switch your package to Dart 3 language semantics, and `dart migrate` rejects packages below `3.0.0`. |
   | **`3.0.0` or later** (for example, `^3.0.0` or `^3.5.0`) | Upgrade incrementally through Dart 3.x language versions with [`dart migrate`][] (available in Dart 3.14+): run `dart migrate --dry-run` to preview changes, then `dart migrate --apply`. |

   :::note
   `dart migrate` doesn't yet support [Pub workspaces][]
   (tracked in [`dart-lang/sdk#65176`][sdk-65176]).
   In a workspace, update each member's `pubspec.yaml` and run
   `dart fix --apply` and `dart analyze` across the workspace.
   :::

1. **Test web builds without legacy web libraries.**

   Verify that neither your code nor your transitive dependencies import
   `dart:html`, `dart:js`, `dart:js_util`, `package:js`,
   or other legacy web libraries:

   ```console
   $ dart compile js --no-deprecated-js-interop web/main.dart
   ```

   For Flutter web apps, run:

   ```console
   $ flutter build web --no-deprecated-js-interop
   ```

   If the build fails, follow
   [Replace legacy web and JavaScript interop libraries][legacy-web].

1. **Audit `dart:mirrors`, deprecated APIs, and old syntax.**

   Run static analysis on Dart 3.14 or later and resolve
   `deprecated_member_use` warnings, especially imports of `dart:mirrors`:

   ```console
   $ dart analyze
   $ dart pub deps
   ```

   Check `dart pub deps` for direct or transitive dependencies on
   `dart_internal` or packages that import `dart:mirrors`.
   Enable the [`prefer_generic_function_type_aliases`][] and
   [`use_function_type_syntax_for_parameters`][] lints and apply automated
   cleanups with [`dart fix`][]:

   ```console
   $ dart fix --dry-run
   $ dart fix --apply
   ```

1. **Replace `dart pub global` commands in scripts and CI workflows.**

   Update local setup instructions and automation from
   `dart pub global activate` and `dart pub global run`
   to [`dart install`][] and [`dart run <package>@`][dart-run].
   Refer to [Switch from `dart pub global`][pub-global] for the full
   command mapping.

## Set SDK constraints for Dart 4 {:#sdk-constraints}

Dart breaking changes fall into two categories, explained in
[Language versioning][]:

- **Unversioned changes** take effect as soon as you run on the SDK version
  that removes or changes the behavior, regardless of your `pubspec.yaml`
  constraint.
- **Language-versioned changes** take effect only when your package's
  [language version][]
  reaches the version that introduces the change.
  Pub derives a package's language version from the **lower bound**
  of `environment.sdk` in [`pubspec.yaml`][pubspec].

### Raise your lower bound to `>=3.0.0` now

Set your `environment.sdk` lower bound to at least `3.0.0` today
(for example, `^3.0.0` or newer):

```yaml
environment:
  sdk: ^3.0.0
```

A constraint such as `sdk: '>=2.19.0 <4.0.0'` resolves on Dart 3.x,
but its language version stays on `2.19`.
Dart 4 removes support for language versions earlier than `3.0`,
so packages with a lower bound below `3.0.0` stop resolving in Dart 4.

### Don't set `<5.0.0` before Dart 4 beta

:::important
**Keep your SDK upper bound at `<4.0.0` (the default of `^3.x.y`) for now.**
Don't publish packages with `<5.0.0` ahead of Dart 4 beta.
:::

Publishing `<5.0.0` before Dart 4 beta signals compatibility with a major
SDK release you haven't yet tested against, which can break downstream
consumers if unversioned changes affect your package.
The Dart team plans to publish official SDK upper-bound compatibility guidance
ahead of Dart 4 beta.

## Prepare for planned Dart 4 changes

The following sections document confirmed removals and language changes
with actionable steps you can take today.

### Migrate off pre-3.0 language versions {:#language-version}

Dart 4 removes support for [language versions][Language versioning]
earlier than `3.0` across pub, the analyzer, and all compilers and runtimes.
All Dart 3.x language versions (`3.0` and later) remain supported in Dart 4.

- **Scope:** Unversioned removal in Dart 4.0.
- **Timeline:** Migrate now on Dart 3.x; deprecation warnings follow in
  upcoming Dart 3.x releases; removed in Dart 4.0.
- **Tracking issue:** [`dart-lang/sdk#65203`][sdk-65203].

#### Symptom

In Dart 4, `dart pub get` fails to resolve any package whose
`environment.sdk` lower bound is below `3.0.0`, including constraints
like `>=2.19.0 <4.0.0`.
Any library containing a per-library override below `3.0`
(such as `// @dart=2.19`) fails analysis and compilation.
Apps that depend on packages pinned below `3.0.0` can't upgrade to Dart 4
until those dependencies release with a `>=3.0.0` lower bound.

#### Migrate your code

1. Inspect `environment.sdk` in `pubspec.yaml` and search your codebase for
   `// @dart=2.` [library override comments][].
1. Update your SDK constraint based on your current lower bound:
   - **Below `3.0.0`:**
     Update `environment.sdk` to at least `^3.0.0`, remove `// @dart=2.x`
     comments, and resolve Dart 3.0 versioned changes (such as `mixin` class
     modifiers, `switch` patterns, and `:` default-value syntax) using the
     [Dart 3 migration guide][].
     Verify with [`dart analyze`][] and [`dart test`][].
   - **`3.0.0` or later:**
     Your package already clears the Dart 4 language-version cutoff.
     To adopt newer Dart 3.x language versions incrementally, run
     [`dart migrate --dry-run`][`dart migrate`] and `dart migrate --apply`
     on Dart 3.14 or later (Pub workspaces aren't yet supported;
     tracked in [`dart-lang/sdk#65176`][sdk-65176]).

### Replace legacy web and JavaScript interop libraries {:#legacy-web}

Dart 4 removes the legacy browser and JavaScript interop libraries:
`dart:html`, `dart:html_common`, `dart:indexed_db`, `dart:js`,
`dart:js_util`, `dart:svg`, `dart:web_audio`, `dart:web_gl`,
and `package:js`.

- **Scope:** Unversioned removal in Dart 4.0; rejected by default in Dart 3.15.
- **Timeline:** Opt-out testing flag (`--no-deprecated-js-interop`) shipped
  in Dart 3.14; rejected by default in Dart 3.15 (temporary opt-in with
  `--deprecated-js-interop`); libraries and flag removed in Dart 4.0.
- **Tracking issues:** [`dart-lang/sdk#63919`][sdk-63919] and
  [`dart-lang/sdk#64523`][sdk-64523].

#### Symptom

Starting in Dart 3.15, web compilers reject imports of legacy web libraries
by default unless you explicitly pass `--deprecated-js-interop`.
In Dart 4.0, the libraries and the opt-in flag no longer exist,
causing compile-time errors.
Legacy web libraries also don't compile to [WebAssembly][].

#### Migrate your code

1. Run your web build on Dart 3.14 with legacy web libraries disabled:

   ```console
   $ dart compile js --no-deprecated-js-interop web/main.dart
   ```

   For Flutter web apps, run `flutter build web --no-deprecated-js-interop`.
1. Replace `dart:html`, `dart:svg`, `dart:indexed_db`, `dart:web_audio`,
   and `dart:web_gl` imports with [`package:web`][].
1. Replace `dart:js`, `dart:js_util`, and `package:js` usages with static
   [`dart:js_interop`][].
   Review [Past JS interop][] for migration mappings.

Migrating to `package:web` and `dart:js_interop` also enables
[WebAssembly compilation][WebAssembly] for your web apps and packages.

### Remove `dart:mirrors` dependencies {:#dart-mirrors}

Dart 4 removes the experimental `dart:mirrors` core library from the SDK.
`dart:mirrors` is incompatible with ahead-of-time tree shaking and isn't
supported on web, WebAssembly, or Flutter targets.

- **Scope:** Unversioned removal in Dart 4.0.
- **Timeline:** Annotated `@deprecated` in Dart 3.14; removed in Dart 4.0.
- **Tracking issue:** [`dart-lang/sdk#44489`][sdk-44489].

#### Symptom

On Dart 3.14 and later, importing `dart:mirrors` emits deprecation warnings
during static analysis and compilation.
In Dart 4.0, importing `dart:mirrors` fails with a compile-time error.

#### Migrate your code

1. Run `dart analyze` and `dart pub deps` to locate both direct imports and
   transitive dependencies (including dev and test packages such as
   `test_reflective_loader`, `grinder`, and `gcloud`) that import
   `dart:mirrors`.
1. Replace runtime reflection with static or standard-library alternatives:
   - **Package or script URI lookups:** Use `Isolate.resolvePackageUriSync`
     from `dart:isolate` or `Platform.script` from `dart:io`.
   - **Static code inspection in tests and tools:** Use `package:analyzer`
     to inspect ASTs and resolved elements at analysis time.
   - **Enums, dispatch, and test registration:** Use `Enum.values`,
     `Enum.byName`, exhaustive `switch` expressions, and standard
     `package:test` `group()` and `test()` calls.
   - **Code generation:** Use [`build_runner`][] and
     `package:source_gen` for JSON encoding, dependency injection, and
     boilerplate generation.
   - **Pre-generated reflection:** If your workload requires reflection-like
     APIs, evaluate `package:reflectable`.

### Switch from `dart pub global` to `dart install` and `dart run` {:#pub-global}

Dart 4 discontinues the `dart pub global` commands (`activate`, `run`, `list`,
and `deactivate`) in favor of top-level `dart` commands for installing and
running CLI executables.

- **Scope:** Unversioned CLI removal in Dart 4.0.
- **Timeline:** Replacements shipped in Dart 3.x (`dart install` in 3.10+,
  `dart run <package>@` in 3.12+); deprecation warnings planned for Dart 3.15;
  discontinued in Dart 4.0.
- **Tracking issue:** [`dart-lang/sdk#64955`][sdk-64955].

#### Symptom

In Dart 4.0, `dart pub global` subcommands exit with an error directing you
to `dart install` or `dart run <package>@`.

#### Migrate your workflow

Replace `dart pub global` invocations in developer docs, shell scripts,
and CI pipelines with their modern equivalents:

| Legacy command | Modern replacement |
| :--- | :--- |
| `dart pub global activate <package>` | [`dart install <package>`][`dart install`] |
| `dart pub global run <package>[:<exe>]` | [`dart run <package>[:<exe>]@`][dart-run] |
| `dart pub global list` | [`dart installed`][] |
| `dart pub global deactivate <package>` | [`dart uninstall <package>`][`dart uninstall`] |

Refer to [Add installed tools to your PATH][] for `PATH` configuration details.
If you previously ran `flutter pub global activate`, migrate to `dart install`
(because `flutter install` deploys an app to a device).

### Remove `package:dart_internal` dependencies {:#dart-internal}

`package:dart_internal` is discontinued and won't support Dart 4.0.
Remove any direct or transitive dependency before upgrading.

- **Scope:** Unversioned removal in Dart 4.0.
- **Timeline:** Discontinued during Dart 3.x; support removed in Dart 4.0.
- **Tracking issue:** [`dart-lang/language#4744`][language-4744].

#### Symptom

Packages with direct or transitive dependencies on `package:dart_internal`
(for example, through legacy `package:observable`) fail dependency resolution
on Dart 4.0.

#### Migrate your code

1. Run `dart pub deps` to determine whether your project depends on
   `dart_internal` directly or transitively.
1. Remove the dependency or migrate away from packages that still require
   `dart_internal`, then run `dart pub upgrade` and `dart test`.

### Update deprecated language syntax {:#language-syntax}

Two legacy syntax forms become compile-time errors in Dart 3.15 and
Dart 4.0.
Both changes are language-versioned, so you can clean them up today
before bumping your language version.

#### Multiple `show` or `hide` combinators on one directive

- **Scope:** Language-versioned change starting in language version `3.15`.
- **Tracking issue:** [`dart-lang/language#2824`][language-2824].

Combining multiple `show` or `hide` combinators on a single `import` or
`export` directive becomes a compile-time error in language version `3.15`.
Consolidate each directive to at most one `show` or one `hide` clause:

```dart
// Before
import 'package:collection/collection.dart'
    show ListEquality, MapEquality
    hide MapEquality;

// After
import 'package:collection/collection.dart' show ListEquality;
```

#### Legacy function type and `typedef` syntax

- **Scope:** Language-versioned change in language version `4.0`.
- **Tracking issues:** [`dart-lang/language#2901`][language-2901] and
  [`dart-lang/language#2517`][language-2517].

Dart 4.0 removes legacy inline function-parameter syntax
(`void f(bool callback(int x))`) and old-style function `typedef` syntax
(`typedef void Handler(int x);`).
Migrate both forms to modern generic function type syntax today:

```dart
// Before
typedef void Handler(int value);
void register(bool predicate(int value)) {}

// After
typedef Handler = void Function(int value);
void register(bool Function(int value) predicate) {}
```

You can detect and auto-fix both patterns on Dart 3.x today by enabling
[`prefer_generic_function_type_aliases`][] and
[`use_function_type_syntax_for_parameters`][] in `analysis_options.yaml`
and running `dart fix --apply`:

```console
$ dart fix --apply --code=prefer_generic_function_type_aliases,use_function_type_syntax_for_parameters
```

### Migrate off 32-bit IA32 targets {:#ia32}

Dart 4.0 removes all remaining support for 32-bit x86 (IA32) on the Dart VM.
Prebuilt IA32 SDK downloads are already discontinued on `dart.dev`.

- **Scope:** Unversioned VM removal in Dart 4.0.
- **Timeline:** SDK downloads already discontinued on `dart.dev`;
  remaining VM support removed in Dart 4.0.
- **Tracking issue:** [`dart-lang/sdk#59698`][sdk-59698].

#### Symptom

Building or running the Dart 4.0 VM on 32-bit x86 (IA32) hosts or toolchains
isn't supported.

#### Migrate your builds

Move any remaining 32-bit x86 builds, CI runners, or deployment environments
to 64-bit architectures (x64 or ARM64).

[Dart changelog]: /changelog
[Dart 3 migration guide]: /resources/dart-3-migration
[`dart migrate`]: /tools/dart-migrate
[Pub workspaces]: /tools/pub/workspaces
[legacy-web]: #legacy-web
[`dart fix`]: /tools/dart-fix
[`dart install`]: /tools/dart-install
[`dart installed`]: /tools/dart-install#dart-installed
[`dart uninstall`]: /tools/dart-install#dart-uninstall
[Add installed tools to your PATH]: /tools/dart-install#add-installed-tools-to-your-path
[dart-run]: /tools/dart-run
[pub-global]: #pub-global
[Language versioning]: /language/versioning
[language version]: /language/versioning#language-version-numbers
[pubspec]: /tools/pub/pubspec
[library override comments]: /language/versioning#library-override
[`dart analyze`]: /tools/dart-analyze
[`dart test`]: /tools/dart-test
[WebAssembly]: /web/wasm
[`package:web`]: /interop/js-interop/package-web
[`dart:js_interop`]: /interop/js-interop
[Past JS interop]: /interop/js-interop/past-js-interop
[`build_runner`]: /tools/build_runner
[flutter-breaking-changes]: {{site.flutter-docs}}/release/breaking-changes
[sdk-65203]: {{site.repo.dart.sdk}}/issues/65203
[sdk-65176]: {{site.repo.dart.sdk}}/issues/65176
[sdk-63919]: {{site.repo.dart.sdk}}/issues/63919
[sdk-64523]: {{site.repo.dart.sdk}}/issues/64523
[sdk-44489]: {{site.repo.dart.sdk}}/issues/44489
[sdk-64955]: {{site.repo.dart.sdk}}/issues/64955
[sdk-59698]: {{site.repo.dart.sdk}}/issues/59698
[language-4744]: {{site.repo.dart.lang}}/issues/4744
[language-2824]: {{site.repo.dart.lang}}/issues/2824
[language-2901]: {{site.repo.dart.lang}}/issues/2901
[language-2517]: {{site.repo.dart.lang}}/issues/2517
[`prefer_generic_function_type_aliases`]: /tools/linter-rules/prefer_generic_function_type_aliases
[`use_function_type_syntax_for_parameters`]: /tools/linter-rules/use_function_type_syntax_for_parameters
