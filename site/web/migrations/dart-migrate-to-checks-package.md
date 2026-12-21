---
name: dart-migrate-to-checks-package
description: Use this migration when replacing expect and package:matcher calls with package:checks in Dart tests.
---

# Migrate Dart tests to package:checks

Use this workflow to migrate a Dart test suite from `package:matcher`
(exported by `package:test/test.dart`) to `package:checks`.

## Workflow

1. Add the dependency.
   ```bash
   dart pub add dev:checks
   ```
   Remove `matcher` from `dev_dependencies` if it is listed directly and no
   longer needed.

2. Find target test files.
   - Locate `expect(` and `expectLater(` calls under `test/`.
   - Confirm with the user whether to migrate the whole suite or specific
     files incrementally.

3. Update imports in each target file.
   - Replace `import 'package:test/test.dart';` with:
     ```dart
     import 'package:checks/checks.dart';
     import 'package:test/scaffolding.dart';
     ```
   - For incremental migrations within a file, temporarily add
     `import 'package:test/expect.dart';` and remove it once all `expect`
     calls in that file are converted.

4. Translate assertions.
   - Watch for these common pitfalls:
     - Use `.deepEquals(expected)` instead of `.equals(expected)` for `List`,
       `Map`, and `Set` values, because `.equals` checks `operator ==`.
     - Pass `because:` before the subject instead of trailing `reason:`:
       `check(because: '...', actual).equals(expected)`.
     - Wrap regex strings in `RegExp(...)` for `.matchesPattern(...)`, because
       a plain `String` matches literally.
     - Replace `TypeMatcher.having(fn, name, matcher)` with
       `check(actual).isA<T>().has(fn, name)...`.
     - For `Map` keys, use `.containsKey(key)` instead of `.contains(key)`.
     - Synchronous `check(() => ...).throws<E>()` returns `Subject<E>` and
       chains directly; asynchronous `await check(future).throws<E>((it) => ...)`
       returns `Future<void>` and requires a callback.
     - For `bool?`, use `.equals(true)` or `.isNotNull().isTrue()` instead of
       calling `.isTrue()` directly.
     - For `RegExp` equality, refine with `.isA<RegExp>()` and check
       properties instead of `.equals(RegExp(...))`.
   - Common replacements:
     - `expect(a, b)` -> `check(a).equals(b)` (or `.deepEquals(b)` for
       collections)
     - `expect(a, isNull)` / `isNotNull` -> `check(a).isNull()` /
       `.isNotNull()`
     - `expect(a, hasLength(n))` -> `check(a).length.equals(n)`
     - `expect(a, contains(x))` -> `check(a).contains(x)` (`.containsKey(x)`
       for maps)
     - `expect(a, isA<T>())` -> `check(a).isA<T>()`
     - `expectLater(f, completion(x))` ->
       `await check(f).completes((it) => it.equals(x))`
     - `expectLater(f, throwsA(isA<E>()))` -> `await check(f).throws<E>()`

5. Verify.
   - Run `dart analyze` and `dart test`.
   - Pay attention to `unawaited_futures` warnings on async checks and fix
     any assertion mismatches.
