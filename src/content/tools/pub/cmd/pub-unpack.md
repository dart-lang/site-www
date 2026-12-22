---
title: dart pub unpack
description: Downloads a package and unpacks its contents in place.
---

:::version-note
The `unpack` subcommand was introduced in Dart 3.4.
To download the archive of a package with an earlier SDK,
visit the **Versions** tab of a package on the [pub.dev site]({{site.pub}}).
:::

_Unpack_ is one of the commands of the [pub tool](/tools/pub/cmd).

```plaintext
$ dart pub unpack <package>[@<descriptor>] [--[no-]resolve] [--output=<output directory>] [--[no-]force] [other options]
```

This command downloads the specified `<package>` and
extracts its contents to a `<package>-<version>` directory.

For example, the following command downloads and extracts the
latest stable version of `package:http` from the [pub.dev site]({{site.pub}}),
to the current directory:

```console
$ dart pub unpack http
```

To change the source or version of the downloaded package,
add a [package descriptor][] after the package name and an `@` symbol.
For example, the following command downloads the `1.2.0` release
of `package:http` from the pub.dev site:

```console
$ dart pub unpack http@1.2.0
```

:::version-note
Dart 3.12 introduced `@` as the preferred descriptor separator
for `dart pub unpack`.
The legacy colon (`:`) separator remains supported for backward compatibility.
:::

To learn more about configuring the dependency source,
check out the documentation on [package descriptors][package descriptor].

[package descriptor]: /tools/pub/dependencies#package-descriptors

## Options

For options that apply to all pub commands, check out
[Global options](/tools/pub/cmd#global-options).

### `--force` or `-f` {:#force-option}

Overwrite existing folders that conflict
with the package folder or its contents during extraction.

### `--[no-]resolve` {:#resolve-option}

By default, `dart pub get` runs automatically to complete
package resolution after downloading and unpacking a package.
To disable automatic resolution,
specify the `--no-resolve` flag:

```console
$ dart pub unpack http --no-resolve
```

### `--output=<dir>` or `-o <dir>` {:#output-option}

By default, extract the package to the current directory (`.`).
To change the directory the package is extracted to,
specify the desired output directory with the `--output` option.

For example, the following command unpacks the
`1.2.0` release of `package:http` to the `local_http_copies` directory.

```console
$ dart pub unpack http@1.2.0 -o local_http_copies
```


{% render 'pub-problems.md' %}
