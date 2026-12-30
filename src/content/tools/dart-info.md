---
title: dart info
description: >-
  Command-line tool for outputting Dart tooling diagnostic information
  and recording performance traces.
---

The `dart info` command collects diagnostic data
to help troubleshoot Dart tooling issues or file bug reports.
By default, `dart info` (shorthand for [`dart info dump`][])
prints a diagnostic text report.
To investigate slow IDE analysis or unresponsive code completion,
use [`dart info record-performance`][] to capture performance traces.

## Print diagnostic information

To print your system details, Dart SDK version,
and running Dart processes, run `dart info` from any directory:

```console
$ dart info
```

For example, on macOS,
the output looks similar to the following:

```text
#### General info

- Dart 2.19.2 (stable) (Tue Feb 7 18:37:17 2023 +0000) on "macos_arm64"
- on macos / Version 13.1 (Build 22C65)
- locale is en-US

#### Process info

| Memory |   CPU | Elapsed time | Command line                      |
| -----: | ----: | -----------: | ----------------------------------|
| 253 MB | 49.7% |        00:00 | analysis_server.dart.snapshot ... |
|  69 MB | 18.7% |        00:00 | dart analyze                      |
```

### Include project information

To include project information in the report,
run `dart info` in a directory with a `pubspec.yaml` file.
The output includes an additional `Project info` section:

```text
#### Project info

- sdk constraint: '>=2.19.2 <3.0.0'
- dependencies: path
- dev_dependencies: lints, test
```

### Options for `dart info dump` {:#dump-options}

The following options are available for `dart info`
(and `dart info dump`):

| Option | Description |
| :--- | :--- |
| `-h`, `--help` | Prints usage information for `dart info dump`. |
| `--[no-]remove-file-paths` | Removes file paths and path dependencies from the displayed project and process information. Defaults to `true`. |

{:.table .table-striped}

For example, to include file paths in the output:

```console
$ dart info --no-remove-file-paths
```

Before posting `dart info` output in a public bug report,
review it to confirm it only includes details you're comfortable sharing,
especially when using `--no-remove-file-paths`.

## Record tooling performance

:::version-note
Support for `dart info record-performance` was introduced in Dart 3.12.
:::

Use `dart info record-performance` to capture execution timelines
and CPU profiling data from running Dart tooling processes,
such as the Dart Analysis Server.

1.  Start the relevant tooling,
    such as opening your project in your IDE or editor
    to start the analysis server.

1.  Start recording from a terminal:

    ```console
    $ dart info record-performance
    ```

    The command discovers running Dart tooling processes,
    prints the matched processes and output directory path,
    and displays `Press Ctrl-C to exit`.

1.  Reproduce the slow behavior in your IDE or editor.

1.  Return to the terminal and press <kbd>Ctrl</kbd>+<kbd>C</kbd>
    to stop recording.

    Dart writes one Perfetto-format trace file per recorded process,
    named `<PID>.timeline` (where `<PID>` is the process ID),
    into the printed output directory.

1.  Inspect or share the `.timeline` file:

    - To inspect the trace locally,
      open the `.timeline` file in [Perfetto UI][].
    - To file a performance issue on the [Dart SDK issue tracker][],
      compress the `.timeline` file into a ZIP archive
      and attach the archive to the issue.

:::warning
Performance traces (`.timeline` files) can contain file paths
and symbol names from your project.
Before attaching a trace to a public bug report,
check whether your project's privacy requirements allow sharing it.
:::

For additional steps to diagnose slow IDE analysis,
refer to [Troubleshoot analyzer performance][].

### Options for `dart info record-performance` {:#record-performance-options}

The following options are available for `dart info record-performance`:

| Option | Description |
| :--- | :--- |
| `-h`, `--help` | Prints usage information for `dart info record-performance`. |
| `-o`, `--output-dir <DIRECTORY>` | Saves `<PID>.timeline` files to `<DIRECTORY>`, creating it if needed. Defaults to a new `recording*` directory in your system temporary directory. |
| `--tag <TAG>` | Filters recorded processes by tag, such as `das` for the Dart Analysis Server. Defaults to all discovered processes. |
| `--record-new-processes` | Also records processes started after recording begins. Defaults to `false`. |
| `--record-only-new-processes` | Records only processes started after recording begins, ignoring already-running processes. Defaults to `false`. |
| `--[no-]enable-profiler` | Enables or disables CPU profiler sampling. Defaults to `true`. |
| `--enable-async-spans` | Includes asynchronous execution spans in the timeline. Defaults to `false`. |
| `--streams <STREAM>` | Specifies one or more timeline streams to record. Defaults to `gc,dart`. Allowed values: `api`, `compiler`, `compilerVerbose`, `dart`, `debugger`, `embedder`, `gc`, `isolate`, `microtask`, `vm`, or `all`. |

{:.table .table-striped}

For example, to record only the Dart Analysis Server
and save traces to `./traces`:

```console
$ dart info record-performance --tag das -o ./traces
```

To profile IDE startup or an analysis server restart instead:

```console
$ dart info record-performance --tag das --record-only-new-processes
```

[`dart info dump`]: #print-diagnostic-information
[`dart info record-performance`]: #record-tooling-performance
[Perfetto UI]: https://ui.perfetto.dev/
[Dart SDK issue tracker]: {{site.repo.dart.sdk}}/issues
[Troubleshoot analyzer performance]: /tools/analyzer-performance
