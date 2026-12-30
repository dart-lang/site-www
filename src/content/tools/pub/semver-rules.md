---
title: SemVer compatibility and breaking changes
breadcrumb: SemVer rules
description: >-
  A comprehensive guide to what changes are breaking major changes, non-breaking
  minor features, or patch bug fixes in Dart packages.
---

When you change a Dart package's public API, [Semantic Versioning][semver]
signals to package users whether the new release is backward-compatible or
introduces a breaking change.

Every Dart package provides a set of features along with an implicit contract
that package users can rely on those features to keep working. Adding new
features preserves that contract, whereas removing or restricting capabilities
breaks it. The following rules cover common Dart API changes and the version
bump (`MAJOR`, `MINOR`, or `PATCH`) each one requires.

:::tip
For a conceptual overview of how `pub` handles semantic versioning,
refer to the [Package versioning][package-versioning] guide.
:::

## Quick reference

The following table summarizes common Dart API changes and
their required version bump.
Refer to the linked sections for rules,
exceptions, and code examples.

| Change | Version bump | Details |
| :--- | :--- | :--- |
| Add a top-level declaration, `static` member, or concrete member on a `final class`, `base class`, `mixin`, `enum`, or `extension` | `MINOR` | [Top-level declarations][top-level-declarations], [Classes and modifiers][classes-and-modifiers], [Enums][enums], [Extensions][extension-methods] |
| Add an instance member to an unrestricted `class`, `abstract class`, or `interface class`, or an abstract member to a `base class` or `mixin` | `MAJOR` | [Unrestricted classes][unrestricted-classes], [`interface class`][interface-class], [`base class`][base-class], [Mixins][mixin-and-mixin-class] |
| Remove or rename a public declaration, member, constructor, or named parameter | `MAJOR` | [Declarations and capabilities][declarations-and-capabilities], [Constructors][constructors], [Parameters][parameters] |
| Add a required positional or named parameter | `MAJOR` | [Parameters][parameters] |
| Add an optional parameter | `MINOR` (top-level, `static`, or `final` methods) or `MAJOR` (overridable instance methods) | [Add an optional parameter][add-optional-parameter] |
| Widen a parameter type or narrow a return type | `MINOR` (non-overridable) or `MAJOR` (overridable) | [Parameters][parameters], [Return types][return-types] |
| Narrow a parameter type or widen a return type | `MAJOR` | [Parameters][parameters], [Return types][return-types] |
| Change nullability (`T` ↔ `T?`) | `MINOR` or `MAJOR` (follows widening and narrowing) | [Nullability changes][nullability-changes] |
| Add an enum value or a direct subtype to a `sealed class` | `MAJOR` | [Enums][enums], [`sealed class`][sealed-class] |
| Deprecate a public API with `@Deprecated` | `MINOR` (removing it later is `MAJOR`) | [Deprecating public APIs][deprecating-public-apis] |
| Increase the Dart SDK lower bound | `MINOR` | [Dependencies and SDK constraints][dependencies-and-sdk] |
| Fix internal bugs, improve performance, or update internal dependencies | `PATCH` | [Choosing between `MINOR` and `PATCH`][minor-vs-patch] |
| Drop a supported platform, or remove or break `bin/` executables | `MAJOR` (adding support is `MINOR`) | [Platforms and executables][platforms-and-executables] |

## Semantic versioning and `package:pub_semver`

Dart's package manager, pub, follows [Semantic Versioning][semver] as
implemented by [`package:pub_semver`][pub_semver].

A standard version number is formatted as `MAJOR.MINOR.PATCH`, such as `1.2.3`.
The three numbers are hierarchical: `MINOR` versions are only comparable if they
have the same `MAJOR` version, and `PATCH` versions are only comparable if they
have the same `MAJOR` and `MINOR` versions. For example, `1.3.0` and `1.2.5`
have comparable `MINOR` versions, but `1.3.0` and `2.1.0` don't.

When comparing two versions, the first number that differs determines what kind
of change separates them. The version with the larger number in that position
contains:

* **`MAJOR`**: Incompatible breaking changes to the public API.
* **`MINOR`**: Backward-compatible new features.
* **`PATCH`**: Backward-compatible bug fixes.

Versions before `1.0.0`, which have a `MAJOR` version of `0`, are interpreted
differently. For details, refer to [Pre-1.0.0 versions][pre-1-0-0-versions].

## The public API boundary

In short, the public API is everything that users of your package can import
and use in the officially supported way, which excludes importing libraries
from its `lib/src/` directory.

More precisely, the _public API_ of your package consists of the declarations
that are exported by each of its _public libraries_, and that aren't
explicitly marked as non-public:

* A library is public if its file is in `lib/`, but not inside `lib/src/`,
  such as `lib/my_package.dart` or `lib/foo/bar.dart`.
* A declaration is marked as non-public if it's annotated with `@internal` or
  `@visibleForTesting` from [`package:meta`][meta], or if it's
  explicitly documented as only for internal use.

Anything else is private to the package and isn't intended for package users.

:::note
Nothing prevents a user from importing a library from inside another package's
`lib/src/` directory, such as `import 'package:example/src/secret.dart';`, or
from using an otherwise visible declaration that's marked `@internal`. However,
being non-public means that doing so is heavily discouraged. The package author
makes no promises that using such declarations is safe or continues to work.
:::

### Declarations and capabilities

There are two kinds of things you can remove from a public API, and removing
either one is a breaking change:

* **Declarations**, such as functions, classes, members, getters, and setters.
  A declaration is either there or not, and it has a signature or interface,
  such as a function's parameter and return types. Across all declaration kinds:
  * Adding a new name to a library's export scope or to the `static` scope of an
    exported type is `MINOR`.
  * Removing or renaming a name from an exported or `static` scope is `MAJOR`
    (renaming a declaration or named parameter is equivalent to removing the
    original name and adding a new one).
* **Capabilities**, which are about _how_ users can use a declaration. For
  example, whether a variable or constructor can be used in constant
  expressions, or whether a class can be used as a superclass, mixin, or
  superinterface, as controlled by its class modifiers.

### Guiding principles: Contracts and intended usage

All specific rules in this guide follow from three general principles:

1. **Require less, provide more.** A change is backward-compatible (`MINOR`)
   when a declaration requires less from callers (such as widening a parameter
   type or making a parameter optional) or provides more (such as narrowing a
   return type or adding a method to a `final` class). A change is breaking
   (`MAJOR`) when it requires more or provides less.
1. **Documented contracts and intended usage.** If a declaration explicitly
   documents restrictions on its use—for example, stating in doc comments that a
   class must not be implemented, or that an enum might gain new values in minor
   releases—changes that only affect unsupported usage are non-breaking
   (`MINOR` or `PATCH`).
1. **Pragmatic ecosystem conventions.** In Dart, almost any addition can
   theoretically cause a static error in rare patterns, such as unprefixed
   imports, local type inference (`var x = fn();`), method tear-offs, or
   extension ambiguity. By convention, Dart treats these edge cases as
   non-breaking (`MINOR`) so packages can evolve without constant major bumps.
   A package's SemVer guarantees cover only its own API, not name conflicts
   with other packages in a user's program.

### Choosing between `MINOR` and `PATCH`

Use `PATCH` when the public API surface and minimum Dart SDK stay the same,
and use `MINOR` whenever you add new public capabilities or raise the SDK floor:

* **`PATCH` changes:** Preserve the existing public API surface:
  * Fixing internal bugs without changing documented contracts.
  * Improving performance or reducing memory usage.
  * Updating documentation, doc comments, or README files.
  * Adding or refining `Error` checks for invalid inputs that previously caused
    undefined behavior (refer to
    [Programmatic errors: `Error` subclasses][programmatic-errors]).
  * Raising minimum dependency constraints within the same major version,
    or updating internal-only dependencies.
* **`MINOR` changes:** Expand what package users can do or what SDK they need:
  * Adding any new public declaration, member, constructor, optional parameter,
    or supported platform.
  * Widening a parameter type or narrowing a return type on a non-overridable
    API.
  * Deprecating a public API with `@Deprecated`.
  * Increasing the minimum Dart SDK constraint in `pubspec.yaml`.

### Type widening and narrowing {:#widening-and-narrowing-types}

Most type-related rules in this guide follow from two general rules:

* **Return types** can be narrowed to a subtype, such as from `num` to `int`
  (except when changing to `void` or away from `dynamic`). Changing a return
  type to a type that isn't a subtype of the original, such as widening it from
  `int` to `num`, is breaking, because callers might rely on the original type.
  For details, refer to [Return types][return-types].
* **Parameter types** can be widened to a supertype, such as from `int` to
  `num`. Changing a parameter type to a type that isn't a supertype of the
  original, such as narrowing it from `num` to `int`, is breaking, because
  callers might pass values of the original type. For details, refer to
  [Parameters][parameters].

These rules also apply to getters and setters, including the implicit getter
and setter of a variable. A getter's type is a return type, and a setter's type
is a parameter type. That's why you can narrow the type of a `const` or `final`
variable, which only has a getter, but can't change the type of a mutable
variable, which has both, in either direction.

These compatible signature changes (narrowing return types, widening parameter
types, and adding optional parameters) apply to all _non-overridable_
declarations: top-level functions, constructors, `static` members, `extension`
and `extension type` members, `enum` members, and instance members of `final`
classes. If users can override an instance member—such as on an unrestricted,
`interface`, or `base` class or `mixin`—changing its signature in _either_
direction is `MAJOR`, because the requirements for overriding a member are the
opposite of those for calling it.

## Top-level declarations

### MINOR: Add a new top-level declaration

Adding a new public top-level function, class, typedef, enum, extension, or
constant is backward-compatible.
Existing callers continue to compile and function as before.

```dart
// Before (v1.0.0):
// lib/my_package.dart
void calculateTotal() {}

// After (v1.1.0 - MINOR):
// lib/my_package.dart
void calculateTotal() {}
void calculateTax() {} // Added: safe because existing callers are unaffected.
```

:::note
While introducing a new top-level name can cause a naming conflict if a
package user imports multiple libraries without prefixes, Dart versioning
convention treats top-level additions as non-breaking (`MINOR`).
:::

### MAJOR: Remove or rename a public top-level declaration

Removing or renaming any public top-level declaration is a breaking change.
Renaming a public symbol is functionally equivalent to removing the original
name and introducing a new one;
any caller referencing the original name fails to compile.

```dart
// Before (v1.0.0):
void performTask() {}

// After (v2.0.0 - MAJOR):
// Removed or renamed: callers referencing `performTask` fail to compile.
void executeTask() {}
```

### MAJOR: Stop exporting a declaration from a public library

Removing a declaration from the exports of a public library is a breaking
change, no matter what happens to the declaration elsewhere. Code that imports
the original library and refers to the declaration fails to compile. This is
true even if you move the declaration to another public library, because
existing imports still refer to the original library.

```dart
// Before (v1.0.0):
// lib/my_package.dart
export 'src/engine.dart';

// After (v2.0.0 - MAJOR):
// lib/my_package.dart
// `src/engine.dart` is no longer exported here.

// lib/engine.dart
// Moved: code importing `package:my_package/my_package.dart` can no longer
// access engine symbols.
export 'src/engine.dart';
```

### MAJOR: Widen or change the type of a variable

Changing a variable to a broader type, such as changing `const int maxRetries`
to `const num maxRetries`, or to an unrelated type breaks callers expecting
members of the original type. This applies to all variables, whether they're
`const`, `final`, or mutable, because reading a variable calls its implicit
getter, and changing the return type of any function, including a getter, to a
type that isn't a subtype of the original is breaking. For details, refer to
[Type widening and narrowing][widening-and-narrowing-types].

```dart
// Before (v1.0.0):
const int maxRetries = 3;

// After (v2.0.0 - MAJOR):
const num maxRetries = 3; // Widened: callers expecting `int` methods break.
```

### MINOR: Narrow the type of a `const` or `final` variable

Narrowing the static type of a read-only `const` or `final` variable to a more
specific subtype, such as changing `const num timeout` to `const int timeout` or
`const Object key` to `const String key`, is backward-compatible.
Because callers only read the value,
a more specific subtype satisfies all existing type expectations while
providing additional type safety.

```dart
// Before (v1.0.0):
const num timeout = 30;

// After (v1.1.0 - MINOR):
// Narrowed: callers only read the value and receive a more specific subtype.
const int timeout = 30;
```

### MAJOR: Change the type of a mutable top-level variable

For mutable variables that can be both read from and written to, changing the
static type in either direction is a breaking change, because the variable has
both a getter and a setter (refer to
[Type widening and narrowing][widening-and-narrowing-types]):

* Narrowing the type, such as `num` to `int`, narrows the setter's parameter
  type, which breaks callers assigning a `double` into the variable.
* Widening the type, such as `int` to `num`, widens the getter's return type,
  which breaks callers expecting `int` methods when reading the variable.

```dart
// Before (v1.0.0):
num threshold = 10.5;

// After (v2.0.0 - MAJOR):
// Narrowed: callers assigning a double (for example, `threshold = 1.5;`)
// fail to compile.
int threshold = 10;
```

### MAJOR: Change a mutable variable to `final` or `const`

A mutable variable has an implicit setter. Making the variable `final` or
`const` removes that setter from your public API, and removing a declaration is
a breaking change: users assigning values to the variable fail to compile.

```dart
// Before (v1.0.0):
String globalConfig = 'default';

// After (v2.0.0 - MAJOR):
// Callers assigning `globalConfig = 'custom';` fail to compile.
final String globalConfig = 'default';
```

### MAJOR: Change a `const` variable to non-`const`

Changing a `const` variable to `final` or to a mutable variable removes a
capability instead of a declaration: if users can use a declaration in a
constant expression, changing it so that they no longer can is a breaking
change. For example, a variable that's no longer `const` can't be used in
default parameter values, `const` collections, or `switch` cases. The same
applies to changing a `const` constructor to non-`const` (refer to
[Constructors][constructors]).

Declaring a variable or constructor `const` is a promise that it can be used in
constant expressions, so only do so if you intend to keep that promise.

```dart
// Before (v1.0.0):
const defaultTimeout = Duration(seconds: 30);

// Package user:
void connect({Duration timeout = defaultTimeout}) {}

// After (v2.0.0 - MAJOR):
// Breaks: `defaultTimeout` is no longer a constant, so it can't be a default
// value.
final defaultTimeout = Duration(seconds: 30);
```

## Classes, mixins, and class modifiers

Dart 3 introduced class modifiers: `final`, `base`, `interface`, `sealed`, and
`mixin`. These modifiers let you explicitly define how package users can use
your classes. The SemVer impact of adding or modifying members depends on
these modifiers.

### Class modifier changes

Changing the modifier on an already-published class alters what external
packages are permitted to do with it:

#### Change a concrete class to an abstract class

Changing a concrete class to `abstract class` prevents users from creating
instances by calling its generative constructors:

* **`MAJOR`** if the class has a public generative constructor, including the
  implicit default constructor, because calls such as `MyClass()` fail to
  compile.
* **`PATCH`** if the class has no public generative constructors. Any factory
  constructors still work on an abstract class, so the public API doesn't
  change.

```dart
// Before (v1.0.0):
class Formatter {}

// Package user:
final formatter = Formatter();

// After (v2.0.0 - MAJOR):
// Breaks: `Formatter()` can no longer be directly instantiated.
abstract class Formatter {}
```

#### MINOR: Change an abstract class to a concrete class

Making an abstract class concrete enables external instantiation without
breaking existing subclasses or implementers.

```dart
// Before (v1.0.0):
abstract class Formatter {}

// After (v1.1.0 - MINOR):
// Safe: allows direct instantiation without breaking existing subtypes.
class Formatter {}
```

#### MAJOR: Add the `base` modifier to an existing class

Adding `base` prevents package users from implementing the class using
`implements MyClass`, and requires any external subclass using
`extends MyClass` to also be marked `base`, `final`, or `sealed`.

```dart
// Before (v1.0.0):
class Worker {}

// Package user:
class CustomWorker implements Worker {}

// After (v2.0.0 - MAJOR):
// Breaks: external implementers (`implements Worker`) and unmarked subclasses
// (`class Sub extends Worker`) fail to compile.
base class Worker {}
```

#### MAJOR: Add the `interface` modifier to an existing class

Adding `interface` prevents external package users from extending the class
using `extends MyClass`, breaking all existing external subclasses.

```dart
// Before (v1.0.0):
class Service {}

// Package user:
class CustomService extends Service {}

// After (v2.0.0 - MAJOR):
// Breaks: external subclasses (`extends Service`) fail to compile.
interface class Service {}
```

#### MAJOR: Add the `final` or `sealed` modifier to an existing class

Adding `final` or `sealed` prevents external package users from extending,
implementing, or mixing in the class, breaking all existing external subtypes.
In addition, `sealed` implicitly makes the class `abstract`, breaking direct
construction (`MyClass()`).

```dart
// Before (v1.0.0):
class Database {}

// Package user:
class MockDatabase extends Database {}

// After (v2.0.0 - MAJOR):
// Breaks: external subclasses fail to compile.
final class Database {}
```

#### MAJOR: Remove the `mixin` modifier from a `mixin class`

Removing `mixin` prevents external package users from using the class as a
mixin with `with MyClass`. Conversely, adding `mixin` to turn a `class` into a
`mixin class` is `MINOR`.

```dart
// Before (v1.0.0):
mixin class TaskRunner {}

// Package user:
class Worker with TaskRunner {}

// After (v2.0.0 - MAJOR):
// Breaks: external mixin uses (`with TaskRunner`) fail to compile.
class TaskRunner {}
```

#### MAJOR: Remove the `sealed` modifier from a class

Removing `sealed` from a class breaks callers' exhaustive `switch` statements
and expressions over its subtypes, because the compiler can no longer guarantee
that the known subtypes are exhaustive.

#### MINOR: Remove or loosen `base`, `interface`, or `final` on a class

Removing `base`, `interface`, or `final`—or loosening `final` to `base` or
`interface`—relaxes restrictions on package users,
granting new capabilities without invalidating existing code.
Removing `final` or `base`, or changing `final` to `interface`,
is a one-way door:
once external libraries can implement the class,
adding new instance members in future releases becomes a `MAJOR` change.

```dart
// Before (v1.0.0):
final class Database {}

// After (v1.1.0 - MINOR):
// Safe: loosens restrictions and lets package users extend or implement.
class Database {}
```

### Unrestricted classes: `class` and `abstract class`

Unrestricted classes are `class` declarations with no `interface`, `base`,
`final`, or `sealed` modifier restricting their use. They can be `abstract` or
not. Other packages can construct them (unless they're `abstract`), extend them
using `extends`, and implement them using `implements`.

#### MAJOR: Add an instance member to an unrestricted class

Adding any instance method, getter, setter, or field to an unrestricted `class`
or `abstract class` is a breaking change unless the class explicitly documents
that it must not be implemented. Because external libraries are permitted to
write `class MyImpl implements Foo`, any new member in `Foo` breaks existing
implementers due to missing overrides. To allow adding concrete members in
`MINOR` releases with compiler enforcement, declare the class as `base` or
`final`.

```dart
// Before (v1.0.0):
abstract class HttpClient {
  void get(String url);
}

// Package user (v1.0.0):
class MockHttpClient implements HttpClient {
  @override
  void get(String url) {}
}

// After (v2.0.0 - MAJOR, or broken if released as MINOR):
abstract class HttpClient {
  void get(String url);
  // Added: MockHttpClient fails to compile due to missing `post`.
  void post(String url, Object body);
}
```

#### MAJOR: Remove or rename an instance member

Removing or renaming an instance method, getter, setter, or field breaks all
callers, extenders, and implementers.

```dart
// Before (v1.0.0):
class Account {
  void close() {}
}

// After (v2.0.0 - MAJOR):
class Account {
  // `close()` was removed or renamed: existing callers fail to compile.
}
```

#### MINOR: Add a static member to a class

Static members are namespaced to the declaring type, such as `Class.member`, and
don't affect subclasses or external implementations (this applies to all
classes regardless of modifiers, as well as mixins, enums, extensions, and
extension types).

```dart
// Before (v1.0.0):
class MathUtils {
  static double add(double a, double b) => a + b;
}

// After (v1.1.0 - MINOR):
class MathUtils {
  static double add(double a, double b) => a + b;
  // Safe: namespaced static member addition.
  static double multiply(double a, double b) => a * b;
}
```

#### MAJOR: Remove or rename a static member

Removing or renaming a static member breaks call sites referencing
`Class.staticMember`.

```dart
// Before (v1.0.0):
class MathUtils {
  static double multiply(double a, double b) => a * b;
}

// After (v2.0.0 - MAJOR):
class MathUtils {
  // `multiply` was removed: call sites referencing `MathUtils.multiply`
  // fail to compile.
}
```

### `final class` and `abstract final class`

A `final` class can't be extended, implemented, or mixed in outside of the
defining library.

#### MINOR: Add an instance member to a final class

Because external code can't extend or implement a `final class`, adding new
instance methods, getters, setters, or fields is completely backward-compatible.
Package users only call existing members and can't be broken by added members.

```dart
// Before (v1.0.0):
final class Config {
  final String host;
  final int port;
  Config(this.host, this.port);
}

// After (v1.1.0 - MINOR):
final class Config {
  final String host;
  final int port;
  Config(this.host, this.port);

  // Added: safe because package users can't implement or extend Config.
  bool get isSecure => port == 443;
}
```

#### MAJOR: Remove or rename an instance member of a final class

Existing callers referencing the removed member fail to compile.

```dart
// Before (v1.0.0):
final class Config {
  final String host;
  final int port;
  Config(this.host, this.port);
}

// After (v2.0.0 - MAJOR):
final class Config {
  final String host;
  // `port` removed: callers referencing `config.port` fail to compile.
  Config(this.host);
}
```

### `base class`

A `base` class can be extended outside the library,
but can't be implemented using `implements`.

#### MINOR: Add a concrete instance member to a base class

Because external libraries can only extend rather than implement a `base class`,
subclasses automatically inherit the new default implementation without needing
to override it.

```dart
// Before (v1.0.0):
base class Controller {
  void start() {}
}

// Package user:
class AppController extends Controller {}

// After (v1.1.0 - MINOR):
base class Controller {
  void start() {}
  // Added: AppController automatically inherits the concrete implementation.
  void stop() {}
}
```

#### MAJOR: Add an abstract member to a base class

Subclasses in external libraries fail to compile because they don't
provide an implementation for the new abstract member.

```dart
// Before (v1.0.0):
abstract base class Controller {
  void start();
}

// Package user:
class AppController extends Controller {
  @override
  void start() {}
}

// After (v2.0.0 - MAJOR):
abstract base class Controller {
  void start();
  // Added abstract: AppController fails to compile (missing `stop`).
  void stop();
}
```

#### MAJOR: Remove or rename an instance member of a base class

Removing or renaming an instance member of a `base` class breaks both callers
and extending subclasses.

### `interface class` and `abstract interface class`

An `interface` class can be implemented outside the library,
but can't be extended using `extends`.

#### MAJOR: Add an instance member to an interface class

External classes can implement an `interface class`. Adding any new instance
method, getter, setter, or field requires implementers to provide the new
member, breaking compilation. Adding a `static` member is `MINOR`.

```dart
// Before (v1.0.0):
abstract interface class Repository {
  void fetch();
}

// Package user:
class CustomRepository implements Repository {
  @override
  void fetch() {}
}

// After (v2.0.0 - MAJOR):
abstract interface class Repository {
  void fetch();
  // Added: CustomRepository fails to compile due to missing `save()`.
  void save();
}
```

#### MAJOR: Remove or rename an instance member of an interface class

Removing or renaming an instance member of an `interface` class breaks callers
and implementers.

### `sealed class`

A `sealed` class is implicitly abstract and can't be extended, implemented, or
mixed in outside the library.
It's designed for exhaustive pattern matching.

#### MAJOR: Add a direct subtype to a sealed class family

Adding a new subclass to a `sealed` class is a breaking change because
exhaustive `switch` statements or pattern matches in package users' code that
don't have a wildcard `_` or `default` case fail to compile.

```dart
// Before (v1.0.0):
sealed class Result {}
class Success extends Result {}
class Failure extends Result {}

// Package user:
String describe(Result result) => switch (result) {
  Success() => 'Success',
  Failure() => 'Failure',
};

// After (v2.0.0 - MAJOR):
sealed class Result {}
class Success extends Result {}
class Failure extends Result {}
// Added: the caller's `describe` switch is no longer exhaustive and fails
// to compile.
class Pending extends Result {}
```

#### MINOR: Add a member to a sealed class

External code can't directly implement or extend a `sealed` class, so adding
`static` members is always non-breaking.

Adding an instance member to a `sealed` class also adds that member to all of
its subtypes. Therefore, adding an instance member is `MINOR` only if the
addition is also non-breaking for every public subtype (for example, when all
public subtypes are `final`, or `base` and the added member has a concrete
implementation). If a public subtype is unrestricted or `interface`, adding an
instance member to the `sealed` superclass breaks external implementers of that
subtype and requires a `MAJOR` bump.

```dart
// Before (v1.0.0):
sealed class Result {}
final class Success extends Result {}
final class Failure extends Result {}

// After (v1.1.0 - MINOR):
sealed class Result {
  // Added: safe because `Result` and its public subtypes can't be
  // implemented externally.
  bool get isSuccess => this is Success;
}
final class Success extends Result {}
final class Failure extends Result {}
```

### `mixin` and `mixin class`

#### MINOR: Add a concrete member to a mixin

Classes using `with MyMixin` automatically receive the concrete implementation.

:::note
Adding an instance member to a mixin can conflict with a member of an
incompatible signature in a package user's superclass or change extension member
resolution. As described in [Guiding principles][guiding-principles], scope and
declaration clashes in external hierarchies are outside the package's control
and aren't considered API breaks. However, if a mixin isn't declared `base
mixin`, package users _can_ implement its interface with `implements MyMixin`;
by convention, mixins are intended to be applied with `with` (use `base mixin`
to enforce this in the compiler).
:::

```dart
// Before (v1.0.0):
mixin Logger {
  void log(String message) => print(message);
}

// After (v1.1.0 - MINOR):
mixin Logger {
  void log(String message) => print(message);
  // Added: classes using `with Logger` inherit the method.
  void logError(String error) => log('ERROR: $error');
}
```

#### MAJOR: Add an abstract member to a mixin

Adding an abstract member requires all classes applying the mixin to supply an
implementation for the new abstract member.

```dart
// Before (v1.0.0):
mixin Serializer {
  String serialize();
}

// Package user:
class User with Serializer {
  @override
  String serialize() => '{}';
}

// After (v2.0.0 - MAJOR):
mixin Serializer {
  String serialize();
  // Added abstract: User fails to compile due to missing `deserialize`.
  void deserialize(String json);
}
```

#### MAJOR: Tighten the `on` constraint on a mixin

Restricting the superclass requirements, such as from `on Object` to `on
State`, prevents existing classes that don't meet the new requirement from
mixing it in.

```dart
// Before (v1.0.0):
mixin Lifecycle on Object {}

// Package user:
class Service with Lifecycle {}

// After (v2.0.0 - MAJOR):
// Breaks: Service doesn't extend State and fails to compile.
mixin Lifecycle on State {}
```

#### MAJOR: Add a new super-invocation to a mixin member

Adding a new `super` member invocation (such as `super.length`) inside a mixin
member introduces a requirement that the superclass at every mixin application
provide a concrete implementation of that member. If a package user applied the
mixin to an abstract superclass that left that member abstract, the mixin
application fails to compile. (If the mixin already contained a
super-invocation of the same member, no new restriction is introduced.)

```dart
// Before (v1.0.0):
mixin FixedLengthList<E> on List<E> {
  @override
  void clear() => throw UnsupportedError('Cannot clear a fixed-length list');
}

// Package user (`ListBase` leaves `length` abstract):
abstract class CustomList<E> extends ListBase<E> with FixedLengthList<E> {}

// After (v2.0.0 - MAJOR):
mixin FixedLengthList<E> on List<E> {
  @override
  void clear() {
    // Added `super.length`: `ListBase with FixedLengthList` fails to compile
    // because `ListBase.length` is abstract.
    if (super.length > 0) {
      throw UnsupportedError('Cannot clear a fixed-length list');
    }
  }
}
```

## Type aliases: `typedef`

Type aliases define names for function types, records, or existing class types.

### MINOR: Add a new type alias

Adding a new public `typedef` exposes a new type name without affecting existing
code.

```dart
// Before (v1.0.0):
void process(void Function(int) callback) {}

// After (v1.1.0 - MINOR):
typedef NumberCallback = void Function(int);
// Safe: adds type alias without altering contract.
void process(NumberCallback callback) {}
```

### MAJOR: Remove or rename a type alias

Any caller referencing the removed `typedef` name fails to compile.

```dart
// Before (v1.0.0):
typedef DataHandler = void Function(String);

// After (v2.0.0 - MAJOR):
// `DataHandler` was removed.
// Callers referencing `DataHandler` fail to compile.
```

### MAJOR: Change a type alias to an incompatible type

Changing the underlying type that a type alias references—such as changing
`typedef Callback = void Function(int);` to `typedef Callback = void
Function(String);`, or `typedef Items = List<int>;` to `typedef Items =
Set<int>;`—is a breaking change when the new type is incompatible with existing
uses of the alias or alters its subtype relationships with other public types.

If the new aliased type has a backward-compatible API and preserves existing
subtype relationships and capabilities, changing the target of a `typedef` can
be `MINOR` or `PATCH`.

```dart
// Before (v1.0.0):
typedef Callback = void Function(int count);

// After (v2.0.0 - MAJOR):
// Incompatible type: callbacks expecting `int` fail to compile.
typedef Callback = void Function(String message);
```

### Replace a `typedef` with a class or vice versa

Whether replacing a `typedef` with a class of the same name (or vice versa) is
breaking depends on whether the replacement preserves all existing type
relationships and capabilities:

* **`MINOR` or `PATCH` when the types and capabilities are equivalent:**
  * **Promoting an alias of a private class to a public class.** Changing
    `typedef C<T> = _C<T>;` to a public `class C<T>` with the same API removes a
    layer of indirection without breaking existing uses.
  * **Aliasing a renamed class.** Renaming `class OldName` to `class NewName`
    while keeping `typedef OldName = NewName;` (typically annotated with
    `@Deprecated(...)`) is a standard `MINOR` pattern, because `OldName` and
    `NewName` refer to the exact same type.
* **`MAJOR` when the replacement isn't type-compatible:**
  * **Function type alias to callable class.** In Dart, function
    literals (closures) are function values, not instances of a class that
    defines a `call()` method. Replacing `typedef Callback = void Function();`
    with `class Callback { void call(); }` breaks callers assigning closures
    like `Callback cb = () => ...;`.
  * **Class type alias to subclass.** Replacing `typedef A = B;` with
    `class A extends B {}` breaks code that assigns a `B` where an `A` is
    expected, because `B` is no longer a subtype of `A`.

```dart
// Before (v1.0.0):
typedef Callback = void Function();

// Package user:
Callback cb = () => print('done');

// After (v2.0.0 - MAJOR):
// Function values aren't instances of class Callback: callers assigning
// `cb = () => ...` fail to compile.
abstract class Callback {
  void call();
}
```

## Constructors

Constructor parameters follow the same compatibility rules as other
non-overridable functions (refer to [Parameters][parameters]): adding an optional
parameter or widening a parameter type is `MINOR`, while adding a required
parameter, removing a parameter, or narrowing a parameter type is `MAJOR`.

### MINOR: Add a new public constructor or factory

Adding named constructors, such as `MyClass.named()`, or factories to a class
that already declares an explicit constructor provides new construction options
without affecting existing callers.

:::note
Changing an existing generative constructor to a `factory` constructor on an
extendable class is `MAJOR`, because subclasses can no longer invoke it in
`super(...)`.
:::

```dart
// Before (v1.0.0):
class Request {
  Request(String url);
}

// After (v1.1.0 - MINOR):
class Request {
  Request(String url);
  // Added: provides a new constructor while preserving `Request(String)`.
  Request.json(String url);
}
```

### MAJOR: Remove or rename a constructor

Removing or renaming a public constructor breaks call sites that invoke it
and subclasses that call it with `super(...)`.

You can also inadvertently remove the implicit default constructor `MyClass()`
by adding _any_ explicit constructor declaration—even a named constructor, a
private constructor like `MyClass._()`, or a `factory`—to a class that
previously had no explicit constructors. Unless you also explicitly declare
`MyClass();`, callers and subclasses relying on the default constructor fail to
compile.

```dart
// Before (v1.0.0):
class AppUtils {
  // Implicit public default constructor `AppUtils()`
}

// After (v2.0.0 - MAJOR):
class AppUtils {
  // Removes the implicit `AppUtils()` constructor: callers using `AppUtils()`
  // fail to compile.
  AppUtils._();
}
```

### MAJOR: Change a `const` constructor to non-`const`

Changing a `const` constructor to non-`const` breaks any call site using
`const MyClass(...)`.

```dart
// Before (v1.0.0):
class Point {
  final int x;
  const Point(this.x);
}

// Package user:
const origin = Point(0);

// After (v2.0.0 - MAJOR):
class Point {
  final int x;
  Point(this.x); // Removed `const`: `const Point(0)` fails to compile.
}
```

### MINOR: Change a non-`const` constructor to `const`

Adding `const` capability doesn't break existing non-const call sites using
`MyClass(...)`.

```dart
// Before (v1.0.0):
class Point(final int x);

// After (v1.1.0 - MINOR):
// Safe: non-const invocations `Point(0)` remain valid.
class const Point(final int x);
```

## Functions, methods, and parameters

### Parameters

#### MAJOR: Add a required positional or named parameter

Existing call sites omitting the parameter fail to compile.

```dart
// Before (v1.0.0):
void logMessage(String message) {}

// After (v2.0.0 - MAJOR):
// Callers using `logMessage('data')` fail to compile.
void logMessage(String message, {required String level}) {}
```

#### Add an optional parameter

* **`MINOR`** for non-overridable functions and methods—top-level functions,
  constructors, `static` methods, `extension` and `extension type` methods,
  `enum` methods, and instance methods on `final` classes (or `sealed` classes
  whose public subtypes can't be extended or implemented externally)—because
  existing call sites can omit the new optional parameter without issue.
* **`MAJOR`** for instance methods on classes or mixins that package users can
  `extend` or `implement`, because existing subclass overrides (such as
  `@override void logMessage(String message)`) fail to compile due to an
  incompatible signature.

```dart
// Before (v1.0.0):
void logMessage(String message) {}

// After (v1.1.0 - MINOR for non-overridable functions and methods):
// Safe for callers: `logMessage('data')` continues to compile.
void logMessage(String message, [String level = 'INFO']) {}
```

:::note Tear-offs and optional parameters
In Dart, tearing off a method like `final fn = obj.myMethod;` produces a
function whose static type reflects its exact signature. Adding an optional
parameter changes the static type of the tear-off, which can cause a type
mismatch if a caller assigned it to a specific `typedef`. In practice,
adding optional parameters to non-overridable functions and methods is standard
for `MINOR` releases unless a package's primary contract relies on exact
function signatures.
:::

#### MAJOR: Remove any parameter

Call sites passing the removed argument fail to compile.

```dart
// Before (v1.0.0):
void connect(String host, int port) {}

// After (v2.0.0 - MAJOR):
void connect(String host) {} // Callers passing two arguments fail to compile.
```

#### MAJOR: Rename a named parameter

Renaming a named parameter is equivalent to removing the old parameter name and
adding a new one: call sites passing `func(paramName: value)` fail to
compile when `paramName` changes. Renaming a positional parameter is
non-breaking, because callers can't pass positional arguments by name.

```dart
// Before (v1.0.0):
void fetchData({int timeoutSeconds = 30}) {}

// After (v2.0.0 - MAJOR):
// Callers passing `fetchData(timeoutSeconds: 10)` fail to compile.
void fetchData({int timeout = 30}) {}
```

#### MAJOR: Reorder positional parameters

Reordering positional parameters changes the expected argument positions at call
sites. Even if the parameter types are identical, it causes callers to pass
arguments to the wrong parameters, altering behavior or causing compile-time
type errors.

```dart
// Before (v1.0.0):
void setDimensions(double width, double height) {}

// After (v2.0.0 - MAJOR):
// Callers pass width as height and height as width.
void setDimensions(double height, double width) {}
```

#### MAJOR: Narrow a parameter type

Changing a parameter from `num` to `int` breaks callers that passed `double`.

```dart
// Before (v1.0.0):
void setPadding(num padding) {}

// After (v2.0.0 - MAJOR):
// Callers passing a double (`setPadding(8.5)`) fail to compile.
void setPadding(int padding) {}
```

#### Widen a parameter type

* **`MINOR`** for non-overridable functions and members (top-level functions,
  constructors, `static` members, `extension` and `extension type` members,
  `enum` members, and instance members of `final` classes), because callers can
  pass a wider variety of inputs, such as widening a parameter from `Future<T>`
  to `FutureOr<T>` or from `int` to `num`.
* **`MAJOR`** for instance members on an extendable or implementable class or
  mixin, because it changes the signature required for external overrides.

```dart
// Before (v1.0.0):
void setPadding(int padding) {}

// After (v1.1.0 - MINOR for non-overridable functions and members):
// Safe: callers can now pass `int` or `double` without breaking existing
// callers.
void setPadding(num padding) {}
```

:::note Tear-offs and widened parameter types
Widening a parameter type changes the static type of a tear-off. Because
a variable typed as `void Function(Object)` can't be reassigned a narrower
callback (`void Function(String)`), tearing off the function into an inferred
variable (like `var callback = doStuff; callback = (String s) {};`) can fail
to compile. In practice, this is rare, so widening parameter types on
non-overridable functions is treated as non-breaking.
:::

#### Change the default value of an optional parameter

Changing a default parameter value doesn't break compilation or static type
checks, but alters runtime behavior for callers omitting the argument:

* **`MINOR` or `PATCH`** if the new default preserves the documented behavioral
  contract (such as tuning a buffer size or default timeout).
* **`MAJOR`** if the new default alters the observable behavioral contract in an
  incompatible way for existing callers that omit the argument.

```dart
// Before (v1.0.0):
void connect([int timeoutSeconds = 10]) {}

// After (v1.1.0 - MINOR if contract-compatible):
// Compiles without error; changes default runtime value.
void connect([int timeoutSeconds = 30]) {}
```

### Return types

Return types in Dart are _covariant_: callers expect a return value conforming
to at least the declared type, while subclasses overriding a method or getter
must return a subtype of the superclass member's return type.

#### Narrow a return type

Narrowing a return type to a more specific subtype—such as `num` to `int`,
`Object?` to `String`, or any type to `Never`—or changing a return type from
`void` to a non-`void` type:

* **`MINOR` for callers of non-overridable functions and members** (top-level
  functions, `static` members, `extension` and `extension type` members, `enum`
  members, and instance members of `final` classes):
  * **Direct invocations.** Callers receive a more specific type with additional
    available members and tighter type safety.
  * **From `void` to a non-`void` type.** Changing a return type from `void` to
    any non-`void` type `T` (including `Object?`) is backward-compatible.
    Callers ignoring the return value continue to work, and callbacks passed to
    `void Function(...)` continue to compile because Dart treats `T
    Function(...)` as a subtype of `void Function(...)` for any type `T`.
  * **Bottom type (`Never`).** For functions that unconditionally throw or exit,
    narrowing the return type to `Never` is backward-compatible because `Never`
    is a universal subtype of all Dart types.
* **`MAJOR` if the member can be overridden in external subclasses or implementers:**
  * External subclasses that declare the previous wider return type, such as
    `@override num get scale` or `@override void method()`, fail to compile
    with an override error, because the subclass's wider return type isn't a
    valid subtype of the new narrower return type.
* **`MAJOR` when changing away from `dynamic` or changing to `void`:**
  * Even though `Object?`, `dynamic`, and `void` are all top types (mutual
    supertypes of all types), changing a return type away from `dynamic`
    (such as `dynamic` to `Object?` or `String`) is `MAJOR`, because callers
    relying on dynamic member access or implicit downcasts fail to compile.
  * Changing a return type from any non-`void` type to `void` (including
    from `Object?` or `dynamic`) is `MAJOR`, because callers can no longer use
    the returned value.

```dart
// Before (v1.0.0):
num getScale() => 1;

// After (v1.1.0 - MINOR for non-overridable functions and members):
// Safe: callers expecting `num` continue to work, and callers can access
// `int` methods.
int getScale() => 1;
```

#### MAJOR: Widen a return type or change to `void`

Widening a return type to a broader supertype—such as `int` to `num` or
`Future<T>` to `FutureOr<T>`—or changing a non-`void` return type to `void`:

* **`MAJOR` for callers:**
  * Callers expecting specific members on the returned object, like `int`
    methods or `.then()` on a `Future<T>`, fail to compile.
  * Changing a return type from a non-`void` type to `void` (even from another
    top type such as `Object?` or `dynamic`) breaks any callers attempting to
    read or use the returned value.
* Subclasses that already returned a narrower subtype remain valid overrides.

```dart
// Before (v1.0.0):
int getCount() => 42;

// After (v2.0.0 - MAJOR):
// Callers expecting `int` (for example, `int count = getCount();`)
// fail to compile.
num getCount() => 42.0;
```

### Generics and type parameters

#### MAJOR: Add a bound to an unconstrained type parameter

Adding a type parameter constraint, such as changing `class Store<T>` to `class
Store<T extends State>`, breaks existing callers using type arguments that
don't conform to the new bound, like `Store<String>`.

```dart
// Before (v1.0.0):
class Store<T> {}

// After (v2.0.0 - MAJOR):
// Existing uses like `Store<String>` fail to compile.
class Store<T extends State> {}
```

#### MAJOR: Tighten a type parameter bound

Changing `<T extends Object>` to `<T extends num>` breaks callers using
non-number type arguments.

```dart
// Before (v1.0.0):
class NumericList<T extends Object> {}

// After (v2.0.0 - MAJOR):
// Existing uses like `NumericList<String>` fail to compile.
class NumericList<T extends num> {}
```

#### Loosen or remove a type parameter bound

Changing `<T extends int>` to `<T extends num>` or removing a bound permits more
type arguments:

* **`MINOR`** for generic type declarations (classes, mixins, typedefs, enums,
  extensions, and extension types) and for direct calls to non-overridable
  generic functions and methods.
* **`MAJOR`** for overridable generic instance methods (on unrestricted,
  `interface`, or `base` classes and mixins), because Dart requires overriding
  methods to declare equivalent type parameter bounds.

:::note Tear-offs and generic bounds
In Dart's type system, generic function types are invariant in their type
parameter bounds (`void Function<T extends num>(T)` isn't a subtype of
`void Function<T extends int>(T)`), so loosening a bound on a generic function
can break typed tear-offs. As with optional parameters, this edge case is
treated as `MINOR` unless the function is primarily intended to be torn off at
a fixed function type.
:::

```dart
// Before (v1.0.0):
class NumericList<T extends int> {}

// After (v1.1.0 - MINOR):
// Safe: existing `NumericList<int>` remains valid, and `NumericList<double>`
// is now supported.
class NumericList<T extends num> {}
```

#### MAJOR: Add or remove a type parameter

Dart doesn't support default type arguments. Although raw type references (such
as `Store x`) fill in type arguments automatically from their bounds, adding or
removing a type parameter on a type or an already-generic function breaks any
code that passes explicit type arguments (such as `Store<String>`).

:::note
Adding a type parameter to a previously _non-generic_, non-overridable function
(such as changing `void log(Object? value)` to `void log<T>(T value)`) doesn't
break existing invocations because no existing call site could pass explicit
type arguments, so type inference supplies them automatically.
:::

```dart
// Before (v1.0.0):
class Store<T> {}

// After (v2.0.0 - MAJOR):
// Breaks explicit type argument usages like `Store<String>` due to wrong
// type argument count.
class Store<T, M> {}
```

## Nullability changes

Under Dart's sound null safety,
every non-nullable type `T` is a subtype of its nullable counterpart `T?`.
As a result,
nullability changes map directly onto
[Type widening and narrowing][widening-and-narrowing-types]:

* Changing `T` to `T?` _widens_ the type.
* Changing `T?` to `T` _narrows_ the type.

Changing the nullability of a mutable variable (or a field with both a
getter and a setter) in _either_ direction is always `MAJOR`,
because widening breaks readers and narrowing breaks writers.

### MAJOR: Make a return type or read-only variable nullable

Changing a return type, getter, or `final` or `const` variable from `T` to `T?`
(such as `String` to `String?`) widens the return type.
Callers that don't handle `null` fail to compile.

```dart
// Before (v1.0.0):
String formatName(String first, String last) => '$first $last';

// After (v2.0.0 - MAJOR):
// Widened return type: callers expecting non-nullable `String` fail to compile.
String? formatName(String first, String last) => '$first $last';
```

### Make a return type or read-only variable non-nullable

Changing a return type, getter, or `final` or `const` variable from `T?` to `T`
(such as `String?` to `String`) narrows the return type:

* **`MINOR`** for non-overridable declarations:
  top-level functions, `static` members, `extension` and `extension type`
  members, `enum` members, instance members of `final` classes,
  and top-level or `static` `const` and `final` variables.
  Callers receive a stricter type that still satisfies `String?`.
* **`MAJOR`** for overridable instance methods, getters, and `final` fields on
  non-`final` classes or mixins that external packages can extend or implement.
  Because return types are covariant,
  external overrides declaring the wider nullable type (`@override String?`)
  fail to compile.

```dart
// Before (v1.0.0):
String? getDefaultHost() => 'localhost';

// After (v1.1.0 - MINOR for non-overridable functions and members):
// Narrowed return type: callers expecting `String?` continue to compile.
String getDefaultHost() => 'localhost';
```

### Make a parameter nullable

Changing a parameter type from `T` to `T?` (such as `String` to `String?`)
widens the parameter type:

* **`MINOR`** for non-overridable functions, constructors, and methods
  (including `static` methods and instance methods of `final` classes),
  because callers can now pass `null` in addition to non-null values.
* **`MAJOR`** for overridable instance methods on extendable or implementable
  classes or mixins.
  Because overriding parameter types must be supertypes of the base parameter
  type,
  existing overrides declaring non-nullable `String` fail to compile.

```dart
// Before (v1.0.0):
void logMessage(String message) {}

// After (v1.1.0 - MINOR for non-overridable functions and methods):
// Widened parameter: callers can pass `String` or `null`.
void logMessage(String? message) {}
```

### MAJOR: Make a parameter non-nullable

Changing a parameter type from `T?` to `T` (such as `String?` to `String`)
narrows the parameter type.
Callers passing `null` or a nullable expression fail to compile.

```dart
// Before (v1.0.0):
void logMessage(String? message) {}

// After (v2.0.0 - MAJOR):
// Narrowed parameter: callers passing `null` or `String?` fail to compile.
void logMessage(String message) {}
```

## Enums

### MAJOR: Add a new enum value

Adding a value to an `enum` breaks exhaustive `switch` statements and pattern
matches in package users' code that don't include a `default` or wildcard `_`
clause.

```dart
// Before (v1.0.0):
enum Status {
  pending,
  success,
  failure,
}

// Package user:
String label(Status status) => switch (status) {
  Status.pending => 'Pending',
  Status.success => 'Success',
  Status.failure => 'Failure',
};

// After (v2.0.0 - MAJOR):
enum Status {
  pending,
  success,
  failure,
  // Added: the caller's `label` switch is no longer exhaustive and fails
  // to compile.
  cancelled,
}
```

### MAJOR: Remove or rename an enum value

Any code referencing `MyEnum.oldValue` fails to compile.

```dart
// Before (v1.0.0):
enum Status {
  pending,
  success,
  failure,
}

// After (v2.0.0 - MAJOR):
enum Status {
  pending,
  // `failure` was removed or renamed: callers referencing `Status.failure`
  // fail to compile.
  success,
}
```

### MAJOR: Reorder enum values

Reordering enum declarations doesn't cause static compilation errors, but
alters each value's `.index` property at runtime. If your package or package
users serialize enums by index, like in databases or network protocols,
reordering values is a breaking runtime change.

```dart
// Before (v1.0.0):
enum Priority {
  low,    // index: 0
  medium, // index: 1
  high,   // index: 2
}

// After (v2.0.0 - MAJOR runtime break for serialized indices):
enum Priority {
  high,   // index: 0 (changed!)
  medium, // index: 1
  low,    // index: 2 (changed!)
}
```

### MINOR: Add a member to an enum

Enums can't be extended or implemented, and their constructors can't be called
externally, so adding members (or constructor parameters) to an `enum` is safe
for package users.

```dart
// Before (v1.0.0):
enum Status {
  pending,
  success;
}

// After (v1.1.0 - MINOR):
enum Status {
  pending(false),
  // Safe: package users only access existing enum values and members and
  // can't instantiate or implement enums.
  success(true);

  final bool isDone;
  const Status(this.isDone);
}
```

## Extension methods and extension types

### Extension methods: `extension on`

#### MINOR: Add an extension or extension member

Adding extension members is backward-compatible. Static ambiguity can
occasionally occur if a package user already has another extension in scope
with the same member name.

```dart
// Before (v1.0.0):
extension StringUtils on String {
  bool get isBlank => trimRight().isEmpty;
}

// After (v1.1.0 - MINOR):
extension StringUtils on String {
  bool get isBlank => trimRight().isEmpty;
  // Added: backward-compatible new extension member.
  bool get isNotBlank => !isBlank;
}
```

#### MAJOR: Remove or rename an extension or extension member

Removing or renaming an extension member breaks call sites invoking that member.
Renaming a public `extension` itself is also breaking because it breaks explicit
extension invocations (such as `StringUtils(s).isBlank`) and `show` or `hide`
import combinators.

```dart
// Before (v1.0.0):
extension StringUtils on String {
  bool get isBlank => trimRight().isEmpty;
}

// After (v2.0.0 - MAJOR):
extension StringUtils on String {
  // `isBlank` was removed: callers invoking `'text'.isBlank` fail to compile.
}
```

#### MAJOR: Narrow or change the extended type to a non-supertype

Changing the target (`on`) type of an extension to a type that isn't a
supertype of the original—such as narrowing `extension Helpers on num` to
`extension Helpers on int`, or changing `on String` to `on StringBuffer`—removes
the extension members from instances of the original type, breaking existing
call sites.

```dart
// Before (v1.0.0):
extension Formatter on String {
  String format() => trim();
}

// After (v2.0.0 - MAJOR):
// Changed from `on String` to `on StringBuffer`: existing `'text'.format()`
// calls fail to compile.
extension Formatter on StringBuffer {
  String format() => toString().trim();
}
```

#### MINOR: Widen the extended type

Widening the extended type, such as from `on int` to `on num`, lets the
extension apply to more types while preserving all existing call sites.

```dart
// Before (v1.0.0):
extension NumberUtils on int {
  num doubleValue() => this * 2;
}

// After (v1.1.0 - MINOR):
// Widened from `on int` to `on num`: all existing `int` call sites continue
// to work.
extension NumberUtils on num {
  num doubleValue() => this * 2;
}
```

:::note Extension ambiguity and name collisions
Widening an extension's target type (or adding a new extension) can
occasionally introduce static ambiguity if a package user already has
another extension with the same member name in scope, because Dart's extension
resolution rules might rank them with equal specificity.

By convention, potential naming collisions and resolution ambiguities in
package users' scopes are treated as non-breaking (`MINOR`), because callers can
disambiguate them using explicit extension invocation syntax (such as
`NumberUtils(x).doubleValue()`) or `hide` directives.
:::

### Extension types: `extension type`

#### Change or rename the representation field

An extension type's primary constructor declaration `extension type Id(int
value)` defines both a representation getter (`int get value`, if the field is
public) and a primary constructor (`Id(int value)`, if the constructor is
public):

* **`MAJOR`** if both the representation field and primary constructor are public
  and you change the representation type in either direction (because widening
  breaks callers of the getter `id.value`, while narrowing breaks callers of the
  constructor `Id(...)`, like a mutable variable).
* **`MAJOR`** if you rename a public representation field (such as changing
  `Id(int value)` to `Id(int id)`), because it removes the public getter
  `id.value`.
* **`MINOR`** if the representation field is private (such as `extension type
  Id(int _value)`) and you widen the representation type (such as `int` to
  `num`), provided it still satisfies any `implements` clauses, because it only
  widens the constructor parameter type.

```dart
// Before (v1.0.0):
extension type Id(int value) {}

// After (v2.0.0 - MAJOR):
// Breaks callers passing `int` to `Id(...)` or expecting `int` from `id.value`.
extension type Id(String value) {}
```

#### MINOR: Add a member to an extension type

Extension type members are resolved statically, and other extension types that
implement an extension type (`implements Id`) are allowed to redeclare members
without virtual override conflicts, making new member additions non-breaking.

:::note
If the extension type implements superinterfaces (`implements ...`), adding a
member that redeclares (shadows) an already-exposed superinterface member is
only `MINOR` if the new member's signature is backward-compatible with the
superinterface member it replaces; otherwise, it breaks existing calls and is
`MAJOR`.
:::

```dart
// Before (v1.0.0):
extension type Id(int value) {}

// After (v1.1.0 - MINOR):
extension type Id(int value) {
  // Added: safe for existing callers and implementing extension types.
  bool get isValid => value > 0;
}
```

#### MAJOR: Remove or rename a member of an extension type

Removing or renaming a member of an extension type breaks call sites
referencing the member.

```dart
// Before (v1.0.0):
extension type Id(int value) {
  bool get isValid => value > 0;
}

// After (v2.0.0 - MAJOR):
extension type Id(int value) {
  // `isValid` removed: callers using `id.isValid` fail to compile.
}
```

## Errors and exceptions

In Dart, all errors and exceptions are unchecked at compile time, meaning
functions don't declare a `throws` clause in their signature. Determining the
SemVer impact of changing thrown errors or exceptions depends on the distinction
between [programmatic errors][effective-dart-errors] and [runtime
exceptions][effective-dart-errors], as well as your documented API contract.

### Documented exceptions

When a library explicitly documents that a function or method throws a specific
exception, such as `/// Throws [AuthException] on invalid credentials.`:

#### MAJOR: Change a documented exception to a non-subtype

Changing the thrown exception to a type that isn't a subtype of the originally
documented exception, such as throwing `SecurityException` instead of
`AuthException`, breaks callers with `try ... on AuthException catch (e)`
handlers. The new exception bypasses the handler and crashes at runtime.

```dart
// Before (v1.0.0):
/// Throws [AuthException] on invalid credentials.
void authenticate(String token) {
  throw AuthException('Invalid token');
}

// Package user:
// try { authenticate(token); } on AuthException catch (e) { ... }

// After (v2.0.0 - MAJOR):
/// Throws [SecurityException] on invalid credentials.
void authenticate(String token) {
  // Breaks: `on AuthException` no longer catches this error.
  throw SecurityException('Invalid token');
}
```

#### MINOR: Throw a subtype of the documented exception

Throwing a more specific subtype, such as throwing `ExpiredTokenException
extends AuthException`, is backward-compatible. Existing callers catching `on
AuthException` continue to catch the new subtype without changes.

```dart
// Before (v1.0.0):
/// Throws [AuthException] on invalid credentials.
void authenticate(String token) {
  throw AuthException('Invalid token');
}

// After (v1.1.0 - MINOR):
/// Throws [ExpiredTokenException] on invalid credentials.
void authenticate(String token) {
  // Safe: `ExpiredTokenException extends AuthException`, so `on AuthException`
  // still catches it.
  throw ExpiredTokenException('Token expired');
}
```

#### MAJOR: Throw an exception on previously succeeding inputs or states

Throwing a documented or undocumented exception in scenarios where the function
previously succeeded alters control flow and breaks working caller code.
Switching an asynchronous function between throwing synchronously and returning
a failed `Future` is also `MAJOR`, because synchronous `try-catch` blocks
without `await` fail to catch the error. Always emit runtime exceptions from
asynchronous functions through the returned `Future`.

#### MINOR: Stop throwing an exception by succeeding instead

Handling an edge case or providing a fallback so that a function succeeds
instead of throwing is backward-compatible. Existing `try-catch` blocks
aren't triggered.

### Programmatic errors: `Error` subclasses

Subclasses of `Error`, such as `ArgumentError`, `StateError`, `RangeError`, and
`AssertionError`, indicate a bug in the caller's code, representing contract
violations or invalid arguments. Package users aren't expected to catch
`Error` types in application logic.

#### MAJOR: Throw an `Error` on previously valid inputs or states

Throwing an `Error` for inputs or states that were previously valid and
supported narrows the acceptable input domain, breaking existing callers.

#### PATCH: Add or refine `Error` checks for invalid arguments

Throwing a clear `ArgumentError` or `StateError` on invalid inputs that
previously caused undefined behavior, corrupted state, or internal unhandled
errors (such as `TypeError` or `NoSuchMethodError`), or changing which `Error`
subclass is thrown for an invalid call, is a `PATCH` bug fix or hardening
improvement.

#### MINOR: Support previously invalid arguments without throwing an `Error`

Expanding the acceptable input domain, such as accepting negative numbers or
null values where an `ArgumentError` was previously thrown, is a
backward-compatible feature addition.

## Deprecating public APIs

### MINOR: Deprecate a public API with `@Deprecated`

Annotating a public declaration with [`@Deprecated`][deprecated-annotation]
(typically alongside introducing a replacement API) is a `MINOR` change,
not `MAJOR`.
Although `@Deprecated` triggers `deprecated_member_use` analyzer info messages
for callers,
existing code continues to compile and run unchanged.

Include both the recommended replacement and the planned removal version in the
deprecation message so package users know how and when to migrate.

```dart
// Before (v1.0.0):
int parseValue(String input) => int.parse(input);

// After (v1.1.0 - MINOR):
@Deprecated('Use parseInt instead. Scheduled for removal in 2.0.0.')
int parseValue(String input) => parseInt(input);

int parseInt(String input) => int.parse(input);
```

### MAJOR: Remove a deprecated public API

Removing a previously deprecated declaration from your public API still breaks
any callers that haven't migrated yet and requires a `MAJOR` version bump.

## Dependencies and SDK constraints

### MINOR: Increase the Dart SDK constraint lower bound

Increasing the SDK constraint, such as from `sdk: ^3.5.0` to `sdk: ^3.6.0`, is
standard for minor releases to adopt new language features, provided package
users on supported SDKs can resolve it.

:::note
Bumping the minimum SDK constraint across a major Dart language version (such
as from `<3.0.0` to `>=3.0.0`) changes your package's default language version,
which can alter API semantics (for example, in Dart 3.0+, classes can no longer
be used as mixins unless marked `mixin class`, which is a `MAJOR` break if
package users mixed them in).
:::

### MINOR: Export a new dependency

Re-exporting another package's library using `export 'package:foo/foo.dart';`
exposes new public API surface. Re-exporting a dependency (or using
its types in your public signatures) couples your package's public API to that
dependency: upgrading to a new major version of that dependency requires a
`MAJOR` version bump for your package as well.

### MAJOR: Remove an exported dependency

Package users relying on your package to re-export those symbols fail to
compile.

### PATCH: Raise minimum dependency constraints or update internal dependencies

Raising the lower bound of a dependency constraint in `pubspec.yaml` (within the
existing major range) or updating dependencies used only internally doesn't
require a major or minor bump as long as your package's own public API surface
is unchanged.

## Platforms and executables

A package's public contract extends beyond its Dart library exports in `lib/`
to the platforms it supports and the command-line executables it provides.

### MAJOR: Drop support for a platform

Dropping support for a previously supported platform breaks package users
targeting that platform.
Examples include removing an entry from the
[`platforms:`][pubspec-platforms] map in `pubspec.yaml`,
importing platform-specific libraries such as `dart:io` into a previously
cross-platform library,
or breaking web or WebAssembly (Wasm) compatibility.

### MINOR: Add support for a new platform

Adding support for a previously unsupported platform—such as adding an entry to
the [`platforms:`][pubspec-platforms] map in `pubspec.yaml` or adding
WebAssembly compatibility—is backward-compatible.

### MAJOR: Remove, rename, or break package executables

Scripts in `bin/` and entries declared under
[`executables:`][pubspec-executables] in `pubspec.yaml` are part of your
package's public interface.
Removing or renaming an executable,
removing or renaming CLI flags or subcommands,
or making incompatible changes to exit codes or documented output formats
requires a `MAJOR` bump.

### MINOR: Add a package executable or optional CLI flag

Adding a new executable script in `bin/` (or a new entry under
[`executables:`][pubspec-executables]),
adding a new subcommand,
or adding a new optional CLI flag with a backward-compatible default is
backward-compatible.

## Pre-1.0.0 versions {:#pre-1-0-0-versions}

While standard SemVer allows any change before version `1.0.0`, pub and
[`pub_semver`][pub_semver] enforce a stricter convention so that package users
can safely depend on pre-1.0.0 packages using [caret syntax][caret-syntax]:

* **`0.y.z` versions where `y > 0`, such as `0.2.0`:**
  * Bumping `y` from `0.2.0` to `0.3.0` is treated as a breaking change,
    which is equivalent to a major bump.
  * Bumping `z` from `0.2.0` to `0.2.1` is treated as a backward-compatible
    change, combining both minor and patch changes (pre-1.0.0 versions don't
    distinguish `MINOR` from `PATCH`, though
    [`+` build suffixes][package-versioning]
    are occasionally used for tiny fixes prior to `1.0.0`).
  * Caret syntax `^0.2.0` allows `>=0.2.0 <0.3.0`.
* **`0.0.z` versions, such as `0.0.1`:**
  * Bumping `z` from `0.0.1` to `0.0.2` is treated as a breaking change.
  * Caret syntax `^0.0.1` allows only `>=0.0.1 <0.0.2`.

## Migrating users across breaking changes

When a `MAJOR` release is necessary,
a few practices help package users upgrade smoothly:

* **Deprecate before removing.**
  Introduce replacement APIs and annotate old ones with `@Deprecated` in a
  `MINOR` release for at least one release cycle before removing them in a
  `MAJOR` release (refer to
  [Deprecating public APIs][deprecating-public-apis]).
* **Document migration steps in `CHANGELOG.md`.**
  List each breaking change with before-and-after snippets so package users can
  update their code without reading the package's source diff.
* **Provide automated fixes.**
  Author [Data-driven fixes][data-driven-fixes] in `lib/fix_data.yaml` so
  package users can migrate automatically using [`dart fix`][dart-fix] or IDE
  quick fixes.

[add-optional-parameter]: #add-an-optional-parameter
[base-class]: #base-class
[caret-syntax]: /tools/pub/dependencies#caret-syntax
[classes-and-modifiers]: #classes-mixins-and-class-modifiers
[constructors]: #constructors
[dart-fix]: /tools/dart-fix
[data-driven-fixes]: /tools/pub/data-driven-fixes
[declarations-and-capabilities]: #declarations-and-capabilities
[dependencies-and-sdk]: #dependencies-and-sdk-constraints
[deprecated-annotation]: {{site.dart-api}}/dart-core/Deprecated-class.html
[deprecating-public-apis]: #deprecating-public-apis
[effective-dart-errors]: /effective-dart/usage#error-handling
[enums]: #enums
[extension-methods]: #extension-methods-and-extension-types
[guiding-principles]: #guiding-principles-contracts-and-intended-usage
[interface-class]: #interface-class-and-abstract-interface-class
[meta]: {{site.pub-pkg}}/meta
[minor-vs-patch]: #choosing-between-minor-and-patch
[mixin-and-mixin-class]: #mixin-and-mixin-class
[nullability-changes]: #nullability-changes
[package-versioning]: /tools/pub/versioning
[parameters]: #parameters
[platforms-and-executables]: #platforms-and-executables
[pre-1-0-0-versions]: #pre-1-0-0-versions
[programmatic-errors]: #programmatic-errors-error-subclasses
[pub_semver]: {{site.pub-pkg}}/pub_semver
[pubspec-executables]: /tools/pub/pubspec#executables
[pubspec-platforms]: /tools/pub/pubspec#platforms
[return-types]: #return-types
[sealed-class]: #sealed-class
[semver]: https://semver.org/spec/v2.0.0-rc.1.html
[top-level-declarations]: #top-level-declarations
[unrestricted-classes]: #unrestricted-classes-class-and-abstract-class
[widening-and-narrowing-types]: #widening-and-narrowing-types
