---
name: dart-sdk-upgrade
description: Use this migration when upgrading a Dart package or repository to a newer Dart SDK version constraint in pubspec.yaml.
---

# Upgrade a Dart SDK version

Use this workflow when bumping the `environment.sdk` constraint in a
package's `pubspec.yaml` and applying fixes for the target Dart SDK version.
This workflow is for Dart package SDK constraints, not upgrading the
installed Flutter SDK binary via `flutter upgrade`.

## Workflow

1. Check prerequisites.
   - Confirm the installed Dart SDK supports `dart migrate` and meets the
     requested target version (`dart --version`).
   - Check `git status` so you know whether the working tree is clean before
     making automated edits.
   - Confirm the target package paths and target SDK version. If the user did
     not specify whether to include optional post-bump cleanups, mention that
     `dart migrate` defaults to `prepare` and `bump` only (use `--step=all` or
     `--step=cleanup` to include optional cleanups).

2. Preview changes with a dry run.
   - `dart migrate` requires either `--dry-run` (or `-n`) or `--apply`.
   - Always preview first:
     ```bash
     dart migrate --dry-run [--target-sdk=<version>] [--step=<steps>] [targets...]
     ```
   - Available `--step` values (multi-option, defaults to `prepare,bump`):
     - `prepare`: apply fixes that make code ready before bumping the SDK
       constraint.
     - `bump`: raise the SDK constraint in `pubspec.yaml`.
     - `cleanup`: apply optional fixes that adopt features of the new SDK
       version.
     - `all`: run every step, including `cleanup`.
   - Summarize the proposed edits for the user. If the change is large or
     includes unexpected edits, confirm before applying.

3. Apply the migration.
   ```bash
   dart migrate --apply [--target-sdk=<version>] [--step=<steps>] [targets...]
   ```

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
