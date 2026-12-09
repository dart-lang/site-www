---
title: Prepare for Dart 4
shortTitle: Dart 4
description: >-
  How to prepare your Dart apps and packages for
  upcoming breaking changes and removals in Dart 4.
---

Dart 4 is an upcoming major release focused on removing legacy APIs,
unsupported architectures, and pre-3.0 language compatibility layers.
Most preparation work happens today on Dart 3.14 and later,
well before Dart 4 ships.

:::note
**This is a living guide.**
The Dart team updates this page as deprecations finalize in Dart 3.15
and as Dart 4 beta becomes available.
Bookmark [dart.dev/dart-4][] or
check out the [Dart changelog][] for release-by-release updates.

**Building with Flutter?**
This guide covers Dart language, core library, and SDK tool changes.
For Flutter framework, engine, and platform breaking changes,
review the [Flutter breaking changes documentation][flutter-breaking-changes].
:::

[dart.dev/dart-4]: {{site.url}}/dart-4
[Dart changelog]: /changelog
[flutter-breaking-changes]: {{site.flutter-docs}}/release/breaking-changes

## Prepare your project today {:#how-to-prepare}

Run through these checks on Dart 3.14 or later to
audit your app or package for confirmed Dart 4 changes:

1.  **Check `environment.sdk` in `pubspec.yaml`:**
    Raise any lower bound earlier than `3.0.0`,
    and keep your upper bound at `<4.0.0` (the default for `^3.x.y`).
    Refer to [Set SDK constraints for Dart 4][sdk-constraints]
    and [Migrate off pre-3.0 language versions][language-version].
1.  **Test web builds without legacy libraries:**
    Build with `--no-deprecated-js-interop` to
    catch `dart:html`, `dart:js`, `dart:js_util`, and `package:js` imports.
    Refer to [Replace legacy web and JavaScript interop libraries][legacy-web].
1.  **Analyze your code for deprecations:**
    Run `dart analyze` to locate `dart:mirrors` imports
    and deprecated language syntax in your package.
    Refer to [Remove `dart:mirrors` dependencies][dart-mirrors]
    and [Update deprecated language syntax][language-syntax].
1.  **Audit dependencies for removed packages:**
    Run `dart pub deps` to locate `package:dart_internal`
    and dependencies that import `dart:mirrors`.
    Refer to [Remove `package:dart_internal` dependencies][dart-internal]
    and [Remove `dart:mirrors` dependencies][dart-mirrors].
1.  **Update global CLI commands in scripts and CI:**
    Replace `dart pub global` invocations
    with `dart install` and `dart run <package>@`.
    Refer to [Switch from `dart pub global`][pub-global].
1.  **Check build and CI architectures:**
    Move any 32-bit x86 (IA32) builds, CI runners,
    or deployment environments to 64-bit architectures.
    Refer to [Migrate off 32-bit IA32 targets][ia32].

[sdk-constraints]: #sdk-constraints
[legacy-web]: #legacy-web
[dart-mirrors]: #dart-mirrors
[dart-internal]: #dart-internal
[language-syntax]: #language-syntax
[pub-global]: #pub-global
[ia32]: #ia32

## Set SDK constraints for Dart 4 {:#sdk-constraints}

Dart breaking changes fall into two categories,
explained in [Language versioning][]:

- **Unversioned changes** take effect as soon as
  you run on the SDK version that introduces the change,
  regardless of your `pubspec.yaml` constraint.
- **Language-versioned changes** take effect only when
  your package's [language version][] reaches that version.
  Pub derives your language version
  from the **lower bound** of `environment.sdk`
  in [`pubspec.yaml`][sdk-constraints-doc].

[language version]: /language/versioning#language-version-numbers

### Understand caret (`^`) versus range (`>= ... <`) syntax {:#caret-vs-range-syntax}

Since Dart 2.19, `environment.sdk` supports [caret syntax][]:
`^3.14.0` is shorthand for `'>=3.14.0 <4.0.0'`.
Many packages already use `^3.x.y` without
realizing it sets an upper bound of `<4.0.0`,
while older packages still write explicit ranges like `'>=2.19.0 <4.0.0'`.

| `environment.sdk` in `pubspec.yaml` | Equivalent range | Dart 4 readiness |
| :--- | :--- | :--- |
| `sdk: ^3.x.y` (for example, `^3.14.0`) | `>=3.x.y <4.0.0` | **Ready today (recommended syntax).** Clears the 3.0 cutoff and safely keeps the upper bound at `<4.0.0`. |
| `sdk: '>=3.0.0 <4.0.0'` | Same as `^3.0.0` | **Ready today.** You can simplify this to `^3.0.0`, or raise the lower bound to adopt newer Dart 3.x language features. |
| `sdk: '>=2.19.0 <4.0.0'` | Lower bound `2.19` | **Breaks in Dart 4.** Resolving on Dart 3 doesn't opt into Dart 3 language semantics; [migrate to `^3.0.0` or later][language-version]. |
| `sdk: '>=3.0.0 <5.0.0'` | Includes untested Dart 4 | **Don't publish yet.** Wait for Dart 4 beta guidance. |

**Choosing a lower bound:**
For apps, set the lower bound to the latest stable SDK (such as `^3.14.0`)
so you get the latest Dart 3.x language features.
For published packages, balance adopting newer language features against
supporting users on older Dart 3.x releases,
using `^3.0.0` as the floor.

For full version-constraint rules, refer to
[SDK constraints][sdk-constraints-doc] and [Caret syntax][caret syntax].

[caret syntax]: /tools/pub/dependencies#caret-syntax

### Don't set `<5.0.0` before Dart 4 beta {:#sdk-upper-bound}

:::important
**Keep your SDK upper bound at `<4.0.0` (which `^3.x.y` sets automatically).**
Don't publish packages with `<5.0.0` ahead of Dart 4 beta.
:::

Publishing `<5.0.0` before Dart 4 beta signals compatibility
with a major SDK release you haven't tested against,
which can break downstream consumers if
unversioned changes affect your package.
The Dart team plans to
publish official SDK upper-bound compatibility guidance ahead of Dart 4 beta.

## Prepare for planned Dart 4 changes {:#planned-changes}

The following sections document confirmed removals and language changes
with actionable steps you can take today.

### Migrate off pre-3.0 language versions {:#language-version}

Dart 4 removes support for [language versions][Language versioning]
earlier than `3.0` across pub, the analyzer, and all compilers and runtimes.
All Dart 3.x language versions (`3.0` and later) remain supported in Dart 4.

- **Scope:** Unversioned removal in Dart 4.0.
- **Timeline:** Migrate on Dart 3.x today;
  deprecation warnings follow in upcoming Dart 3.x releases;
  removed in Dart 4.0.
- **Tracking issue:** [`dart-lang/sdk#65203`][sdk-65203].

[sdk-65203]: {{site.repo.dart.sdk}}/issues/65203

#### Symptom {:#language-version-symptom}

In Dart 4, `dart pub get` fails to
resolve any package with an `environment.sdk` lower bound below `3.0.0`,
including ranges like `'>=2.19.0 <4.0.0'`.
Any library with a per-library override below `3.0` (such as `// @dart=2.19`)
fails analysis and compilation.
Apps that depend on pre-3.0 packages can't upgrade to Dart 4
until those dependencies publish with a `>=3.0.0` lower bound.

#### Migrate your code {:#language-version-migrate}

1.  Inspect `environment.sdk` in `pubspec.yaml` and
    search your codebase for [library override comments][] that
    select a `2.x` language version, such as `// @dart=2.` or `// @dart = 2.`.
    Because the spacing in these comments varies,
    search with the following regular expression:

    ```plaintext
    ^\s*// *@dart *= *2\.\d+
    ```

    Most editors support regular expression searches,
    such as the **Use Regular Expression** option in VS Code's Search view.
1.  Follow the path for your current lower bound:

    | Current lower bound | Required path |
    | :--- | :--- |
    | **Below `3.0.0`** (for example, `'>=2.19.0 <4.0.0'`) | Update `environment.sdk` to at least `^3.0.0`, remove `// @dart=2.x` comments, and resolve Dart 3.0 changes (such as `mixin` class modifiers, `switch` patterns, and `:` default-value syntax) using the [Dart 3 migration guide][]. Verify with [`dart analyze`][] and [`dart test`][]. (`dart migrate` rejects packages below `3.0.0`.) |
    | **`3.0.0` or later** (for example, `^3.0.0` or `^3.14.0`) | Your package already clears the Dart 4 cutoff. To adopt newer Dart 3.x language versions incrementally on Dart 3.14+, run [`dart migrate --dry-run`][`dart migrate`] to preview changes, then `dart migrate --apply`. |

    :::note
    `dart migrate` doesn't yet support [Pub workspaces][]
    (tracked in [`dart-lang/sdk#65176`][sdk-65176]).
    In a workspace, update each member's `pubspec.yaml` and
    run [`dart fix --apply`][`dart fix`] and [`dart analyze`][]
    across the workspace.
    :::

[library override comments]: /language/versioning#library-override
[Dart 3 migration guide]: /resources/dart-3-migration
[`dart analyze`]: /tools/dart-analyze
[`dart test`]: /tools/dart-test
[`dart migrate`]: /tools/dart-migrate
[Pub workspaces]: /tools/pub/workspaces
[sdk-65176]: {{site.repo.dart.sdk}}/issues/65176

### Replace legacy web and JavaScript interop libraries {:#legacy-web}

Dart 4 removes the following legacy browser and JavaScript interop libraries:

- `dart:html`
- `dart:html_common`
- `dart:indexed_db`
- `dart:js`
- `dart:js_util`
- `dart:svg`
- `dart:web_audio`
- `dart:web_gl`
- `package:js`

- **Scope:** Unversioned removal in Dart 4.0; rejected by default in Dart 3.15.
- **Timeline:** `--no-deprecated-js-interop` testing flag shipped in Dart 3.14;
  rejected by default in Dart 3.15
  (temporary opt-in with `--deprecated-js-interop`);
  libraries and flag removed in Dart 4.0.
- **Tracking issues:** [`dart-lang/sdk#63919`][sdk-63919]
  and [`dart-lang/sdk#64523`][sdk-64523].

[sdk-63919]: {{site.repo.dart.sdk}}/issues/63919
[sdk-64523]: {{site.repo.dart.sdk}}/issues/64523

#### Symptom {:#legacy-web-symptom}

Web builds fail with compile-time errors when
your code or a transitive dependency imports a legacy web library
(unless you pass the temporary `--deprecated-js-interop` opt-in on Dart 3.15).
These libraries also don't compile to [WebAssembly][].

#### Migrate your code {:#legacy-web-migrate}

1.  Run your web build on Dart 3.14 with legacy web libraries disabled:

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
    Review [Past JS interop][] for migration mappings.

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

- **Scope:** Unversioned removal in Dart 4.0.
- **Timeline:** Annotated `@deprecated` in Dart 3.14; removed in Dart 4.0.
- **Tracking issue:** [`dart-lang/sdk#44489`][sdk-44489].

[sdk-44489]: {{site.repo.dart.sdk}}/issues/44489

#### Symptom {:#dart-mirrors-symptom}

Importing `dart:mirrors` emits `deprecated_member_use` warnings on Dart 3.14+
and fails with a compile-time error in Dart 4.0.

#### Migrate your code {:#dart-mirrors-migrate}

1.  Run `dart analyze` and `dart pub deps` to
    locate both direct imports and transitive dependencies
    (including dev and test packages such as
    `test_reflective_loader`, `grinder`, and `gcloud`)
    that import `dart:mirrors`.
1.  Remove or replace dependencies that import `dart:mirrors`:
    - **Direct dependencies:**
      Upgrade to a mirror-free release, remove the package, or migrate to
      a replacement.
      For `test_reflective_loader`, switch to standard `package:test`
      `group()` and `test()` calls.
      For other packages (such as `grinder` or `gcloud`), check for an
      updated release or mirror-free alternative, or file an issue with
      the package maintainer.
    - **Transitive dependencies:**
      Use `dart pub deps` to identify which direct dependency pulls in the
      package, upgrade that direct dependency, or open an issue on its
      repository.
1.  Replace your own runtime reflection with static or standard-library
    alternatives:
    - **Package or script URI lookups:**
      Use `Isolate.resolvePackageUriSync` from `dart:isolate` or
      `Platform.script` from `dart:io`.
    - **Static code inspection in tests and tools:** Use `package:analyzer`
      to inspect ASTs and resolved elements at analysis time.
    - **Enums, dispatch, and test registration:**
      Use `Enum.values`, `Enum.byName`, exhaustive `switch` expressions,
      and standard `package:test` `group()` and `test()` calls.
    - **Code generation:**
      Use [`build_runner`][] and `package:source_gen` for
      JSON encoding, dependency injection, and boilerplate generation.
    - **Pre-generated reflection:**
      If your workload requires reflection-like APIs,
      evaluate `package:reflectable`.

[`build_runner`]: /tools/build_runner

### Switch from `dart pub global` to `dart install` and `dart run` {:#pub-global}

Dart 4 discontinues the `dart pub global` commands
(`activate`, `run`, `list`, and `deactivate`)
in favor of top-level `dart` commands
for installing and running CLI executables.

- **Scope:** Unversioned CLI removal in Dart 4.0.
- **Timeline:** Replacements shipped in Dart 3.x
  (`dart install` in 3.10+, `dart run <package>@` in 3.12+);
  deprecation warnings planned for Dart 3.15;
  discontinued in Dart 4.0.
- **Tracking issue:** [`dart-lang/sdk#64955`][sdk-64955].

[sdk-64955]: {{site.repo.dart.sdk}}/issues/64955

#### Symptom {:#pub-global-symptom}

In Dart 4.0, `dart pub global` subcommands exit with an error
directing you to `dart install` or `dart run <package>@`.

#### Migrate your workflow {:#pub-global-migrate}

Replace `dart pub global` invocations in
developer docs, shell scripts, and CI pipelines
with their modern equivalents:

| Legacy command | Modern replacement |
| :--- | :--- |
| `dart pub global activate <package>` | [`dart install <package>`][`dart install`] |
| `dart pub global run <package>[:<exe>]` | [`dart run <package>[:<exe>]@`][dart-run] |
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

[`dart install`]: /tools/dart-install
[dart-run]: /tools/dart-run
[`dart installed`]: /tools/dart-install#dart-installed
[`dart uninstall`]: /tools/dart-install#dart-uninstall
[Add installed tools to your PATH]: /tools/dart-install#add-installed-tools-to-your-path

### Remove `package:dart_internal` dependencies {:#dart-internal}

`package:dart_internal` is discontinued and won't support Dart 4.0.
Remove any direct or transitive dependency before upgrading.

- **Scope:** Unversioned removal in Dart 4.0.
- **Timeline:** Discontinued during Dart 3.x; support removed in Dart 4.0.
- **Tracking issue:** [`dart-lang/language#4744`][language-4744].

[language-4744]: {{site.repo.dart.lang}}/issues/4744

#### Symptom {:#dart-internal-symptom}

Packages with direct or transitive dependencies on `package:dart_internal`
(for example, through legacy `package:observable`)
fail dependency resolution on Dart 4.0.

#### Migrate your code {:#dart-internal-migrate}

1.  Run `dart pub deps` to
    determine whether your project depends on `dart_internal`
    directly or transitively.
1.  Remove the dependency or migrate away from packages
    that still require `dart_internal`,
    then run `dart pub upgrade` and `dart test`.

### Update deprecated language syntax {:#language-syntax}

Two legacy syntax forms become compile-time errors
in Dart 3.15 and Dart 4.0.
Both changes are language-versioned,
so you can clean them up today before bumping your language version.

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

Dart 4.0 removes legacy inline function-parameter syntax
(`void f(bool callback(int x))`) and
old-style function `typedef` syntax (`typedef void Handler(int x);`).
Migrate both forms to modern generic function type syntax today:

```dart
// Before:
typedef void Handler(int value);
void register(bool predicate(int value)) {}

// After:
typedef Handler = void Function(int value);
void register(bool Function(int value) predicate) {}
```

You can detect and auto-fix both patterns on Dart 3.x today by
enabling [`prefer_generic_function_type_aliases`][] and
[`use_function_type_syntax_for_parameters`][] in `analysis_options.yaml`
and running [`dart fix --apply`][`dart fix`]:

```console
$ dart fix --apply --code=prefer_generic_function_type_aliases,use_function_type_syntax_for_parameters
```

[language-2901]: {{site.repo.dart.lang}}/issues/2901
[language-2517]: {{site.repo.dart.lang}}/issues/2517
[`prefer_generic_function_type_aliases`]: /tools/linter-rules/prefer_generic_function_type_aliases
[`use_function_type_syntax_for_parameters`]: /tools/linter-rules/use_function_type_syntax_for_parameters

### Migrate off 32-bit IA32 targets {:#ia32}

Dart 4.0 removes all remaining support for 32-bit x86 (IA32) on the Dart VM.
Prebuilt IA32 SDK downloads are already discontinued on `dart.dev`.

- **Scope:** Unversioned VM removal in Dart 4.0.
- **Timeline:** SDK downloads already discontinued on `dart.dev`;
  remaining VM support removed in Dart 4.0.
- **Tracking issue:** [`dart-lang/sdk#59698`][sdk-59698].

[sdk-59698]: {{site.repo.dart.sdk}}/issues/59698

#### Symptom {:#ia32-symptom}

Building or running the Dart 4.0 VM on 32-bit x86 (IA32) hosts or toolchains
isn't supported.

#### Migrate your builds {:#ia32-migrate}

Move any remaining 32-bit x86 builds, CI runners, or deployment environments
to 64-bit architectures (x64 or ARM64).


[language-version]: #language-version
[Language versioning]: /language/versioning
[sdk-constraints-doc]: /tools/pub/pubspec#sdk-constraints
[`dart fix`]: /tools/dart-fix
[WebAssembly]: /web/wasm
