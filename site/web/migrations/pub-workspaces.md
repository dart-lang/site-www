---
name: pub-workspaces
description: Use this migration when converting a multi-package Dart repository to a pub workspace.
---

# Migrate to a pub workspace

Use this prototype workflow to convert a multi-package Dart repository into a
single pub workspace with shared dependency resolution (requires Dart 3.6.0 or
later).

## Workflow

1. Inventory packages in the repository.
   - Find every `pubspec.yaml` and confirm each package's SDK constraint
     supports `^3.6.0` or higher (ask the user before bumping if a package is
     older).
   - Confirm whether any nested example or fixture packages should be excluded
     from the workspace.

2. Create or update the root `pubspec.yaml`.
   - Set `name: _`, `publish_to: none`, `environment: { sdk: ^3.6.0 }` (or the
     repository's existing newer constraint), and list each member path under
     `workspace:`.

3. Opt in each member package.
   - Add `resolution: workspace` to each member package's `pubspec.yaml`.
   - Remove redundant per-package `pubspec_overrides.yaml` entries that only
     existed to wire sibling workspace packages together.
   - Delete stale per-package `pubspec.lock` files (the root now owns
     `pubspec.lock`).

4. Resolve and verify.
   - Run `dart pub get` at the repository root.
   - Fix any dependency version conflicts introduced by shared resolution.
   - Run `dart analyze` and `dart test` across affected packages.
