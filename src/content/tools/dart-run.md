---
title: dart run
description: Command-line tool for running a Dart program.
---

The `dart run` command supports running a Dart program—located in a file,
in the current package, in one of the dependencies of the current package,
or in a remote package—from the command line.
You can also run an inline Dart program directly with `-e`.
This command provides functionality that was previously in `pub run`
and the Dart VM tool.

```plaintext
dart run [options] [<DART_FILE> | <PACKAGE_TARGET> | -e <CODE>] [args]
```

Here's an example of creating a new app and running it:

```console
$ dart create myapp
$ cd myapp
$ dart run
```

## Run an executable from a remote package

:::version-note
Support for running remote package executables was introduced in Dart 3.12.
:::

To run an executable from a remote package without adding it as a dependency
or installing it globally, specify the package name followed by an `@` symbol.

For example, the following command
resolves [`package:dhttpd`][] from [pub.dev][],
selects the latest stable version compatible with your active Dart SDK,
and compiles and runs the package's default executable:

```console
$ dart run dhttpd@
```

Dart caches the compiled native executable for subsequent runs.
Use this form for one-off tools and temporary utilities.
For a tool you use regularly,
install it globally with [`dart install`][] instead.

The complete syntax is:

```plaintext
dart run <PACKAGE>[:<EXECUTABLE>]@[<DESCRIPTOR>] [args]
```

The `@` symbol is required to indicate a remote package,
while `:<EXECUTABLE>` and `<DESCRIPTOR>` are optional:

- `:<EXECUTABLE>` selects an executable declared in the
  [`executables`][] section of the `pubspec.yaml` file.
  If you omit `:<EXECUTABLE>`, `dart run` executes the entry
  matching `<PACKAGE>`.
- `<DESCRIPTOR>` specifies a [package descriptor][],
  such as a version constraint or a flow-style YAML dependency source
  (for example, a Git repository, local path, or custom package server).
  Quote YAML descriptors so your shell passes them as a single argument.

For example, the following commands run a version-constrained package
with arguments, a non-default executable, and a Git package:

```console
$ dart run dhttpd@^4.0.0 --path doc/api
$ dart run coverage:test_with_coverage@
$ dart run "pubviz@{git: https://github.com/kevmoo/pubviz.git}"
```

:::note
Dart compiles remote package executables ahead-of-time (AOT)
into standalone native binaries.
When running a remote package,
`dart run` doesn't support Dart VM options or [debugging flags][]
(such as `--observe` and `--enable-asserts`).
:::

[`package:dhttpd`]: {{site.pub-pkg}}/dhttpd
[pub.dev]: {{site.pub}}
[`dart install`]: /tools/dart-install
[`executables`]: /tools/pub/pubspec#executables
[package descriptor]: /tools/pub/dependencies#package-descriptors
[debugging flags]: #debugging

{% render 'tools/dart-tool-note.md' %}

## Evaluate inline Dart code

:::version-note
Support for evaluating inline Dart code with `-e` / `--eval` was introduced
in Dart 3.14.
:::

To run an inline Dart program without creating a file,
pass `-e` (or `--eval`) to `dart run`:

```console
$ dart run -e 'void main() => print("Hello, world!");'
```

The `-e` option belongs to `dart run` (not top-level `dart -e`) and
requires a complete Dart program with a `main()` function.
Bare expressions or statements, such as `dart run -e 'print(1)'`,
aren't supported.

### Pass arguments to inline code

Pass program arguments after the `-e` argument.
Because `-e` is an option rather than a positional target,
`dart run` parses any leading `-` flags as its own options until it
sees `--` or a positional argument.
Insert `--` before leading program flags so `dart run` passes them
to `main()`:

```console
$ dart run -e 'void main(List<String> args) => print(args);' -- --verbose hello
```

### Import packages in inline code

If your inline program imports `package:` libraries,
`dart run -e` resolves dependencies automatically:

- If the current directory, or one of its parent directories,
  has a `.dart_tool/package_config.json` that already contains all imported
  packages (and you don't pass `-P`), `dart run` reuses that configuration.
  Pass `--packages=<path>` to specify a different package configuration file.
- Otherwise, `dart run` resolves the imported packages from [pub.dev][]
  in a temporary workspace.

To pin a version constraint or specify a custom [package descriptor][],
pass one or more `-P` (or `--package-constraint`) options using the
`<PACKAGE>[:<DESCRIPTOR>]` syntax (with `:` rather than `@`):

```console
$ dart run -P 'path:^1.9.0' -e 'import "package:path/path.dart" as p; void main() => print(p.join("a", "b"));'
```

Pass `--offline` to resolve from your local pub cache without network access.

## Running a Dart file

You can run a Dart file by passing its relative path:

```console
$ dart run tool/debug.dart
```

## Running a program that's in a package

The instructions in this section assume that
you're executing the `dart run` command
from the directory that's at the top of a Dart package
(the _current package_).
For information on the directory structure of Dart packages, see
[package layout conventions](/tools/pub/create-packages).

### In a depended-on package

You can run programs that are
distributed in the `bin` directory of any package
that the current package depends on.
To run such a program,
specify the depended-on package name and the program name.
You can omit the program name if it's the same as the package name.

For example, say you're in the top directory of a package
that depends on the `bar` package.
To run the main program that's in the `bar` package (`bin/bar.dart`),
you can use this command:

```console
$ dart run bar
```

If the program name doesn't match the package name,
use the form `<package name>:<program name>`. For example,
to run the program `bin/baz.dart` that's in the `bar` package,
use this command:

```console
$ dart run bar:baz
```

The `bin` directory is the only place with visible programs.
All other directories in the depended-on package are private.

### In the current package

When the current directory matches the package name
(that is, you're in the directory that matches
the `name` property in the pubspec),
then you can omit the package name.
If the program name matches the package name
(that is, it's the main program),
then you can also omit the program name.

Here's the shortest form of `dart run`,
which runs the main program for the current package.
For example, if you're in the top directory of the `foo` package,
this command runs `bin/foo.dart`:

```console
$ dart run
```

If the program name doesn't match the package name,
then add a colon and the program name.
For example, this command runs `bin/baz.dart` in the current package:

```console
$ dart run :baz
```

To run a program that's in the current package but not in the `bin` directory,
pass a relative path (as shown before):

```console
$ dart run tool/debug.dart
```

## Supplying arguments to main()

To supply [arguments to the `main()` function][args],
put them at the end of the command:

```console
$ dart run tool/debug.dart arg1 arg2
```

When you're running the main program for the current package,
add the package name.
Here's an example of running `bin/foo.dart` with arguments
while you're in the top directory of the `foo` package:

```console
$ dart run foo arg1 arg2
```

[args]: /language/functions#the-main-function

## Debugging

To enable debugging,
add one or more of these common debugging options
to your `dart run` command:

- To enable [`assert` statements][assert],
  add the `--enable-asserts` flag:

  ```console
  $ dart run --enable-asserts tool/debug.dart
  ```

- To enable debugging and performance analysis
  through [Dart DevTools](/tools/dart-devtools),
  add the `--observe` flag:

  ```console
  $ dart run --observe tool/debug.dart
  ```

  To learn more about debugging with Dart DevTools,
  see [Using DevTools with a command-line app][].

To learn more about other debugging options, run `dart run --help`.

[assert]: /language/error-handling#assert
[Using DevTools with a command-line app]: /tools/dart-devtools#command-line-apps

## Enabling experimental features

To enable new features and enhancements that are currently in development,
use [experiment flags](/tools/experiment-flags).
