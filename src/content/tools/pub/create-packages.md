---
title: Creating packages
description: Learn how to create packages in Dart.
---

The Dart ecosystem uses [packages](/tools/pub/packages)
to share software such as libraries and tools.
This page tells you how to create a standard shared 
[package](/resources/glossary#package).

## Creating a new package

To create the initial directory and structure for a package,
use the [`dart create`][] command
and the `package` template:

```console
$ dart create -t package <PACKAGE_NAME>
```

To learn more about available templates and how to use the `-t` flag, 
see the [`dart create` documentation][].

[`dart create`]: /tools/dart-create
[`dart create` documentation]: /tools/dart-create#available-templates

## What makes a package

The following diagram shows the simplest layout of a package:

<img
  src="/assets/img/libraries/simple-lib2.png"
  class="diagram-wrap"
  width="284"
  height="72"
  alt="root directory contains pubspec.yaml and lib/file.dart">

The minimal requirements for a library are:

pubspec file
: The `pubspec.yaml` file for a library is the same
  as for an [application package][]—there is no special
  designation to indicate that the package is a library.

lib directory
: As you might expect, the library code lives under the _lib_
  directory and is public to other packages.
  You can create any hierarchy under lib, as needed.
  By convention, implementation code is placed under _lib/src_.
  Code under lib/src is considered private;
  other packages should never need to import `src/...`.
  To make APIs under lib/src public, you can export lib/src files
  from a file that's directly under lib.

[application package]: /resources/glossary#application-package

## Organizing a package

Packages are easiest to maintain, extend, and test
when you create small, individual libraries, referred to as
_mini libraries_.
In most cases, each class should be in its own mini library, unless
you have a situation where two classes are tightly coupled.

:::note
You might know about the `part` directive.
This directive allows you to split a library into multiple Dart files.
Though part files can incorporate generated code into a library,
the Dart team doesn't recommend using them.
Instead, create small libraries.
:::

Create a "main" library file directly under lib,
lib/_&lt;package-name&gt;_.dart, that
exports all of the public APIs.
This allows the user to get all of a library's functionality
by importing a single file.

The lib directory might also include other importable, non-src, libraries.
For example, perhaps your main library works across platforms, but
you create separate libraries that rely on `dart:io` or `dart:js_interop`.
Some packages have separate libraries that are meant to be imported
with a prefix, when the main library is not.

Let's look at the organization of a real-world package: shelf. The
[shelf]({{site.repo.dart.org}}/shelf)
package provides an easy way to create web servers using Dart,
and is laid out in a structure that is commonly used for Dart packages:

<img
  src="/assets/img/libraries/shelf.png"
  class="diagram-wrap"
  width="658"
  height="207"
  alt="shelf root directory contains example, lib, test, and tool subdirectories">

Directly under lib, the main library file,
`shelf.dart`, exports API from several files in `lib/src`.
To avoid exposing more API than intended—and 
to give developers an overview of the entire
public API of the package—`shelf.dart` 
uses `show` to specify exactly which symbols to export:

```dart title="lib/shelf.dart"
export 'src/cascade.dart' show Cascade;
export 'src/handler.dart' show Handler;
export 'src/hijack_exception.dart' show HijackException;
export 'src/middleware.dart' show Middleware, createMiddleware;
export 'src/middleware/add_chunked_encoding.dart' show addChunkedEncoding;
export 'src/middleware/logger.dart' show logRequests;
export 'src/middleware_extensions.dart' show MiddlewareExtensions;
export 'src/pipeline.dart' show Pipeline;
export 'src/request.dart' show Request;
export 'src/response.dart' show Response;
export 'src/server.dart' show Server;
export 'src/server_handler.dart' show ServerHandler;
```

The shelf package also contains a mini library: shelf_io.
This adapter handles HttpRequest objects from `dart:io`.

:::tip
For the best performance when developing with the
development JavaScript compiler through [`webdev serve`][],
put [implementation files](/tools/pub/package-layout#implementation-files) 
under `/lib/src`, instead of elsewhere under `/lib`.
Also, avoid imports of <code>package:<em>package_name</em>/src/...</code>.
:::

[`webdev serve`]: /tools/webdev#serve

## Importing library files

When importing a library file from another package, use
the `package:` directive to specify the URI of that file.

```dart
import 'package:utilities/utilities.dart';
```

When importing a library file from your own package,
use a relative path when both files are inside of lib,
or when both files are outside of lib. 
Use `package:` when the imported file is in lib and the importer is outside.

The following graphic shows how
to import `lib/foo/a.dart` from both lib and web.

<img
  src="/assets/img/libraries/import-lib-rules.png"
  class="diagram-wrap"
  width="615"
  height="292"
  alt="lib/bar/b.dart uses a relative import; web/main.dart uses a package import">


## Conditionally importing and exporting library files

If your library supports multiple platforms,
then you might need to conditionally import or export library files.
A common use case is a library that supports both web and native platforms.

To conditionally import or export,
you need to check for the presence of `dart:*` libraries.
Here's an example of conditional export code that
checks for the presence of `dart:io` and `dart:js_interop`:

<?code-excerpt "create_libraries/lib/hw_mp.dart (export)"?>
```dart title="lib/hw_mp.dart"
export 'src/hw_none.dart' // Stub implementation
    if (dart.library.io) 'src/hw_io.dart' // dart:io implementation
    if (dart.library.js_interop) 'src/hw_web.dart'; // package:web implementation
```

Here's what that code does:

* In an app that can use `dart:io`
  (for example, a command-line app),
  export `src/hw_io.dart`.
* In an app that can use `dart:js_interop`
  (a web app),
  export `src/hw_web.dart`.
* Otherwise, export `src/hw_none.dart`.

To conditionally import a file, use the same code as above,
but change `export` to `import`.

:::note
Conditional imports or exports only work with keys in the compilation
environment. Any sequence of dot-separated identifiers is valid syntax.
Currently, only keys of the form  `dart.library.name` are provided.
`dart.library.name` is set to `"true"` in the compilation 
environment if the library `dart:name` is _available for use_ on
the current platform, not whether it's actually imported or used.
:::

All of the conditionally exported libraries must implement the same API.
For example, here's the `dart:io` implementation:

<?code-excerpt "create_libraries/lib/src/hw_io.dart"?>
```dart title="lib/src/hw_io.dart"
import 'dart:io';

void alarm([String? text]) {
  stderr.writeln(text ?? message);
}

String get message => 'Hello World from the VM!';
```

And here's the default implementation,
which uses stubs that throw `UnsupportedError`:

<?code-excerpt "create_libraries/lib/src/hw_none.dart"?>
```dart title="lib/src/hw_none.dart"
void alarm([String? text]) => throw UnsupportedError('hw_none alarm');

String get message => throw UnsupportedError('hw_none message');
```

On any platform,
you can import the library that has the conditional export code:

<?code-excerpt "create_libraries/example/hw_example.dart" replace="/create_libraries/hw_mp/g"?>
```dart
import 'package:hw_mp/hw_mp.dart';

void main() {
  print(message);
}
```

## Providing additional files

A well-designed package is easy to test.
We recommend that you write tests using the
[test]({{site.repo.dart.org}}/test) package,
placing the test code in the `test` directory at the
top of the package.

If you create any command-line tools intended for public consumption,
place them in the `bin` directory, which is public,
and list them in the [`executables` section][] of the `pubspec.yaml` file.
Users can then install a tool globally using [`dart install`][]
or run it directly without installing it using
[`dart run <package>@`][remote-run].
For details, refer to [Packaging and distributing Dart CLI tools][].

It's helpful if you include an example of how to use your library.
This goes into the `example` directory at the top of the package.

Any tools or executables that you create during development that aren't for
public use go into the `tool` directory.

* Dart packages are not limited to source code;
  they include images, CSS and other non code files,
  but note assets are optional and may not be included in every package.
* [Public assets](/tools/pub/package-layout#public-assets) belong under `lib/`.
* Do note that Hidden files and files excluded by `.pubignore` or `.gitignore`
  are [not normally published](/tools/pub/publishing#what-files-are-published).
* It is good to note that when both exist in the same directory
  `.pubignore` takes precedence.
* The command `dart pub publish --dry-run` allows developers to verify
  which files will be published.

Other files that are required if you publish your library to the
[pub.dev]({{site.pub}}) site, such as `README.md` and `CHANGELOG.md`, are
described in [Publishing a package](/tools/pub/publishing).
For more information on how to organize a package directory,
see the [pub package layout conventions](/tools/pub/package-layout).

[`executables` section]: /tools/pub/pubspec#executables
[`dart install`]: /tools/dart-install
[remote-run]: /tools/dart-run#run-an-executable-from-a-remote-package
[Packaging and distributing Dart CLI tools]: /tools/cli-distribution

## Documenting a library

You can generate API docs for your library using
the [`dart doc`][] tool.
`dart doc` parses the source looking for
[documentation comments](/effective-dart/documentation#doc-comments),
which use the `///` syntax:

```dart
/// The event handler responsible for updating the badge in the UI.
void updateBadge() {
  ...
}
```

For an example of generated docs, see the
[shelf documentation.]({{site.pub-api}}/shelf/latest)

To include any *library-level* documentation in the generated docs,
add a `library` directive and attach the comment directly above it.
For the how-and-why of documenting libraries, see
[Effective Dart: Documentation](/effective-dart/documentation#consider-writing-a-library-level-doc-comment).


## Distributing an open source library {:#distributing-a-library}

If your library is open source,
we recommend sharing it on the [pub.dev site.]({{site.pub}})
To publish or update the library,
use [pub publish](/tools/pub/cmd/pub-lish),
which uploads your package and creates or updates its page.
For example, see the page for the [shelf package.]({{site.pub-pkg}}/shelf)
See [Publishing a package](/tools/pub/publishing)
for details on how to prepare your package for publishing.

The pub.dev site not only hosts your package,
but also generates and hosts your package's API reference docs.
A link to the latest generated docs is in the package's **About** box;
for example, see the shelf package's
[API docs.]({{site.pub-api}}/shelf)
Links to previous versions' docs are in the
**Versions** tab of the package's page.

To ensure that your package's API docs look good on the pub.dev site,
follow these steps:

* Before publishing your package, run the [`dart doc`][] tool
  to make sure that your docs generate successfully and look as expected.
* After publishing your package, check the **Versions** tab
  to make sure that the docs generated successfully.
* If the docs didn't generate at all,
  click **failed** in the **Versions** tab to see the `dart doc` output.

## Resources

Use the following resources to learn more about packages:

* [Libraries and imports](/language/libraries) covers
  using library files.
* The [package](/tools/pub/packages) documentation is useful, particularly the
  [package layout conventions](/tools/pub/package-layout).
* [What not to commit](/tools/pub/private-files)
  covers what shouldn't be checked into a source code repository.
* The newer packages under the
  [dart-lang]({{site.repo.dart.org}}) organization tend
  to show best practices. Consider studying these examples:
  [dart_style,]({{site.repo.dart.org}}/dart_style)
  [path,]({{site.repo.dart.org}}/core/tree/main/pkgs/path)
  [shelf,]({{site.repo.dart.org}}/shelf)
  [source_gen,]({{site.repo.dart.org}}/source_gen) and
  [test.]({{site.repo.dart.org}}/test)

[`dart doc`]: /tools/dart-doc
