---
name: dart-js-interop
description: Use this migration when moving Dart web code from dart:html, package:js, or dart:js_util to package:web and dart:js_interop.
---

# Migrate to package:web and dart:js_interop

Use this prototype workflow to replace legacy `dart:html`, `package:js`, or
`dart:js_util` usage with `package:web` and `dart:js_interop` (requires Dart
3.3.0 or later).

## Workflow

1. Check SDK version and dependencies.
   - Confirm `environment.sdk` is at least `^3.3.0`.
   - Add `package:web` (`dart pub add web`) when migrating `dart:html` or DOM
     APIs.

2. Find legacy imports.
   - Search for `dart:html`, `dart:js`, `dart:js_util`, and `package:js`.
   - Confirm with the user whether to migrate all libraries together or one
     file at a time.

3. Replace legacy APIs.
   - Swap `dart:html` imports for `package:web/web.dart` (often aliased as
     `web`) and update renamed DOM types and methods.
   - Replace `@JS()` class bindings from `package:js` with `extension type`
     wrappers implementing `JSObject` from `dart:js_interop`.
   - Replace `dart:js_util` calls (`getProperty`, `setProperty`, `callMethod`,
     `promiseToFuture`, `jsify`, `dartify`) with typed interop bindings or
     `dart:js_interop` / `dart:js_interop_unsafe` helpers.

4. Verify and clean up.
   - Remove unused `js` dependency from `pubspec.yaml` once no `package:js`
     imports remain.
   - Run `dart analyze` and relevant web tests (for example
     `dart test -p chrome`).
