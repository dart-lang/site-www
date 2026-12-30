---
title: dart install
description: Install Dart CLI tools for global use.
---

:::version-note
Dart 3.10 introduced `dart install`.
Dart 3.12 introduced `@<descriptor>` package descriptor syntax.
:::

The `dart install` command compiles and installs Dart CLI tools
for global use as standalone native executables.
It replaces the legacy `dart pub global activate` command.

To run an executable from a remote package without installing it globally,
use [`dart run <package>@`][remote-run] instead.

[remote-run]: /tools/dart-run#run-an-executable-from-a-remote-package

<FragmentTarget id="install-a-general-package" />

## Install a package

To install a package, pass its name and an optional [package descriptor][]
after an `@` symbol:

```plaintext
dart install <package>[@<descriptor>] [options]
```

This command compiles every executable declared in the package's
`pubspec.yaml` [`executables`][] section and places installed executables
in your [`$DART_DATA_HOME/install/bin` directory](#add-installed-tools-to-your-path).
If the same package is already installed,
`dart install` replaces the previous installation.

[`executables`]: /tools/pub/pubspec#executables

<FragmentTarget id="install-a-pubdev-package" />

### Install from pub.dev

To install the latest compatible stable release of a package from [pub.dev][],
pass the package name:

```console
$ dart install markdown
```

To target a specific version or version constraint,
append `@` followed by a [version constraint][].
Double-quote constraints that contain spaces or shell operators
such as `^`, `<`, or `>`:

```console
$ dart install "markdown@^7.0.0"
$ dart install "markdown@>=7.0.0 <8.0.0"
```

[pub.dev]: {{site.pub}}
[version constraint]: /tools/pub/dependencies#version-constraints

### Install from a custom package server

To install a package from a custom package repository,
pass a hosted [package descriptor][] in flow-style YAML.
Double-quote YAML descriptors so your shell passes them as a single argument
across macOS, Linux, and Windows:

```console
$ dart install "my_package@{hosted: https://dart-packages.example.com, version: ^1.0.0}"
```

<FragmentTarget id="install-a-git-package" />

### Install from a Git repository

To install a package hosted in a Git repository,
pass a Git [package descriptor][]:

```console
$ dart install "my_package@{git: https://git.example.com/example_org/my_package.git}"
```

To target a specific branch, tag, commit, or subdirectory,
include `ref` or `path` keys in the descriptor:

```console
$ dart install "my_package@{git: {url: https://git.example.com/example_org/my_repo.git, ref: main, path: pkgs/my_package}}"
```

### Install from a local path

To install a package from a local directory on your machine,
pass a path [package descriptor][]:

```console
$ dart install "my_package@{path: ../my_package}"
```

:::version-note
Dart 3.12 introduced `@<descriptor>` syntax to align `dart install`
with `dart run`, `dart pub add`, and `dart pub unpack`.
Older positional forms and flags
(`--git-path`, `--git-ref`, `--hosted-url`, and space-separated
version constraints) remain accepted for backward compatibility,
but prefer `@<descriptor>` for new commands and scripts.
:::

## Add installed tools to your PATH

`dart install` places installed executables in `$DART_DATA_HOME/install/bin`.
When `DART_DATA_HOME` isn't set,
Dart uses the following default directories:

| Platform | Default path |
| :--- | :--- |
| **macOS** | `$HOME/Library/Application Support/Dart/install/bin` |
| **Linux** | `$HOME/.local/state/Dart/install/bin` (or `$XDG_STATE_HOME/Dart/install/bin`) |
| **Windows** | `%LOCALAPPDATA%\Dart\install\bin` |

Add this directory to your `PATH` environment variable
so you can run installed executables by name from any directory.

On macOS, add the following line to your shell configuration file
(such as `~/.zshrc`):

```bash
export PATH="$HOME/Library/Application Support/Dart/install/bin:$PATH"
```

On Linux, add the following line to your shell configuration file
(such as `~/.bashrc` or `~/.zshrc`):

```bash
export PATH="$HOME/.local/state/Dart/install/bin:$PATH"
```

On Windows, add `%LOCALAPPDATA%\Dart\install\bin` to your user `Path`
environment variable.

:::tip Avoid shadowing from legacy `pub global` executables
Place the `dart install` `bin` directory ahead of your pub cache `bin`
directory on `PATH`, or remove legacy activations by running
`dart pub global deactivate <package>`.
:::

## Command reference

Use the following commands to install, inspect,
and remove global Dart CLI tools.
Run `dart help` to view global options that apply to all `dart` commands.

<FragmentTarget id="options-for-the-dart-install-command" />
<FragmentTarget id="overwrite" />

### dart install

Installs or upgrades a Dart CLI tool for global use.

```plaintext
dart install <package>[@<descriptor>] [options]
```

| Option | Description |
| :--- | :--- |
| `-h, --help` | Prints usage information for `dart install`. |
| `--overwrite` | Overwrites executables with the same name installed by other packages. |

For example, the following command installs `package:markdown`
and overwrites any conflicting executable from another package:

```console
$ dart install markdown --overwrite
```

### dart installed

Lists globally installed Dart CLI tools.

```plaintext
dart installed [options]
```

| Option | Description |
| :--- | :--- |
| `-h, --help` | Prints usage information for `dart installed`. |
| `-a, --[no-]all` | Includes inactive installed packages that have no executables on `PATH`. |

For example, the following command lists active installed tools:

```console
$ dart installed
```

### dart uninstall

Deletes all installed versions of a package
and removes its executables from `PATH`.

```plaintext
dart uninstall <package> [options]
```

For example, the following command removes `package:markdown`:

```console
$ dart uninstall markdown
```

[package descriptor]: /tools/pub/dependencies#package-descriptors
