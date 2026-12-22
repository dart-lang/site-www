---
name: cross-repo-contributions
description: >-
  Guides coordinated changes across dart-lang/site-www and flutter/website
  for shared packages such as site_shared, analysis_defaults, and excerpter.
  Use when modifying shared packages alongside dart.dev changes, testing local
  overrides, or linking and finalizing dependent pull requests.
---

# Create dependent cross-repository contributions

`dart-lang/site-www` consumes `site_shared`, `analysis_defaults`, and
`excerpter` from `flutter/website` via commit-pinned Git dependencies in
`site/pubspec.yaml` and `tool/dash_site/pubspec.yaml`.
Follow this workflow when changes span both repositories.
Only push branches or open pull requests when the user explicitly instructs
you to; otherwise, inform the user of the remaining steps.

## 1. Develop locally with `pubspec_overrides.yaml`

For local iteration, create an untracked `pubspec_overrides.yaml` at the
repository root (already gitignored) pointing to your local `flutter/website`
checkout, then fetch packages:

```yaml
dependency_overrides:
  site_shared:
    path: ../path/to/flutter/website/packages/site_shared
```

```bash
dart pub get
```

Never commit `pubspec_overrides.yaml` or local `path:` overrides.

## 2. Upstream PR in `flutter/website`

Linking requires an open `flutter/website` pull request number (`<PR>`).
If that PR does not exist yet and the user has not asked you to push or open
it, inform the user to push the `flutter/website` branch, open the PR, and
either share the `<PR>` number or add `# flutter/website#<PR>` once opened.

## 3. Link the `flutter/website` PR in `site-www`

Once the `flutter/website` PR number (`<PR>`) is known, append an inline
`# flutter/website#<PR>` comment (or `# flutter/website#<PR>@<full-sha>` to
pin a specific commit) to the `ref:` line of each modified package
in `site/pubspec.yaml` and/or `tool/dash_site/pubspec.yaml`:

```yaml
  site_shared:
    git:
      url: https://github.com/flutter/website
      path: packages/site_shared
      ref: <current-base-sha> # flutter/website#<PR>
```

Rules to follow:

- Keep the existing base `ref:` SHA intact so the initial `dart pub get` can
  resolve the pub workspace before `dash_site prepare-cross-repo-deps` runs.
- Keep `url:` pointing to `https://github.com/flutter/website`.
- If the `flutter/website` PR comes from a fork (rather than a branch in
  `flutter/website`), pin a full 40-character commit SHA using
  `# flutter/website#<PR>@<full-sha>`.
- If a package appears in multiple workspace `pubspec.yaml` files (such as
  `analysis_defaults`) and both are tagged, tag both with the same `<PR>`
  and optional `@<full-sha>`.

## 4. CI and Cloud Build staging behavior

Once the `site-www` PR is opened or updated:

- CI workflows and Cloud Build staging automatically run
  `dart run dash_site prepare-cross-repo-deps`, which queries
  `flutter/website#<PR>` and writes a temporary `pubspec_overrides.yaml`
  pointing to the PR's head repository and the pinned `@<full-sha>` (or PR
  head commit when omitted, for non-fork PRs), plus a note on the staging
  preview comment.
- The **Dependencies** workflow runs
  `dart run dash_site check-cross-repo-deps` (**Check upstream PRs**) and
  fails while `flutter/website#<PR>` is open to prevent premature merging.

## 5. After `flutter/website` merges

Once `flutter/website#<PR>` squash-merges onto `main`, the author re-runs the
failed **Check upstream PRs** check on the `site-www` PR.
The check posts a PR review containing the merge commit SHA and a link to edit
`pubspec.yaml` directly on GitHub (or `ref:` can be updated locally to the
merged commit or a later commit on `main`). Once `ref:` is updated and
`# flutter/website#<PR>` is removed, the check passes so the PR can merge.
