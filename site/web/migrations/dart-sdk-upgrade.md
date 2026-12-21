---
name: dart-sdk-upgrade
description: Upgrade a Dart package to a newer Dart SDK version by bumping the pubspec.yaml sdk constraint and applying required and optional fixes with the dart migrate CLI tool.
---

# Upgrade a Dart SDK version

Use this workflow when bumping the `environment.sdk` constraint in a
package's `pubspec.yaml` and applying fixes for the target Dart SDK version.
This workflow is for Dart package SDK constraints, not upgrading the
installed Flutter SDK binary via `flutter upgrade`.

## Limitations and prerequisites

- Requires Dart SDK 3.14.0 or later installed locally (`dart --version`), and
  the installed SDK must be at least as new as the requested `--target-sdk`.
- The package must already declare a minimum SDK constraint of at least
  `3.0.0`.
- Pub workspaces are not supported yet (neither workspace roots with
  `workspace:` nor member packages with `resolution: workspace`). If the
  target is a pub workspace, inform the user and stop rather than running
  `dart migrate`.

## Workflow

1. Check prerequisites.
   - Run `dart --version` and confirm the installed SDK is 3.14.0 or later
     and supports the requested target version.
   - Inspect `pubspec.yaml` to verify the package is not a pub workspace root
     or member and has a minimum SDK constraint of at least `3.0.0`.
   - Check `git status` so you know whether the working tree is clean before
     making automated edits.
   - Confirm the target package paths and target SDK version. If the user did
     not specify whether to include optional post-bump cleanups, mention that
     `dart migrate` defaults to `prepare` and `bump` only (pass `--step=all`
     to include optional cleanups in the same run, or run `--step=cleanup`
     separately without `--target-sdk` after bumping and running
     `dart pub get`).

2. Preview changes with a dry run.
   - `dart migrate` requires either `--dry-run` (or `-n`) or `--apply` (not
     both).
   - `--step` is a multi-option that replaces the default (`prepare,bump`):
     - `prepare`: apply fixes that make code ready before bumping the SDK
       constraint.
     - `bump`: raise the SDK constraint in `pubspec.yaml`.
     - `cleanup`: apply optional fixes that adopt features of the new SDK
       version.
     - `all`: run every step, including `cleanup`.
   - Flag rules:
     - `--step=prepare,cleanup` without `bump` is rejected.
     - `--target-sdk` must be a `.0` minor release with no prerelease suffix
       (for example `3.14.0`, not `3.14.1` or `3.14.0-dev`).
     - `--target-sdk` requires both `prepare` and `bump` (so pair it with the
       default steps or `--step=all`, never with `--step=cleanup` alone).
   - Always preview first:
     ```bash
     # Standard upgrade (prepare + bump):
     dart migrate --dry-run [--target-sdk=<X.Y.0>] [targets...]

     # Upgrade including optional cleanups:
     dart migrate --dry-run --step=all [--target-sdk=<X.Y.0>] [targets...]

     # Standalone cleanup pass after bumping and running dart pub get:
     dart migrate --dry-run --step=cleanup [targets...]
     ```
   - Summarize the proposed edits for the user. If the change is large or
     includes unexpected edits, confirm before applying.

3. Apply the migration.
   - Re-run the same command with `--apply` instead of `--dry-run`.

4. Refresh dependencies and verify.
   - Run `dart pub get` (or `flutter pub get` in a Flutter package) if
     `pubspec.yaml` changed.
   - Run `dart analyze` and inspect any remaining errors or warnings that the
     CLI could not fix automatically.
   - Fix remaining breaking changes by hand, keeping diffs minimal and scoped
     to the SDK upgrade.
   - Run `dart test` (or the repository's test command) and re-run
     `dart analyze` after manual fixes.

5. Report results.
   - List the updated packages and new SDK constraint.
   - Note which steps ran (`prepare`, `bump`, `cleanup`, or `all`).
   - Summarize any manual edits made after `dart migrate` and any remaining
     failures or follow-ups.
