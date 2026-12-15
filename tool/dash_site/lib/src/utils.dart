// Copyright (c) 2024, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:io';
import 'dart:isolate';

import 'package:args/args.dart';
import 'package:path/path.dart' as path;

/// The root path of the website repository.
final String repositoryRoot = () {
  final packageConfigPath = path.fromUri(Isolate.packageConfigSync);
  final maybeRoot = path.dirname(path.dirname(packageConfigPath));

  // As a quick confidence check, verify that the
  // root directory contains the firebase.json file.
  if (!File(path.join(maybeRoot, 'firebase.json')).existsSync()) {
    throw StateError('Try running the tool from the root directory.');
  }

  return maybeRoot;
}();

/// The path of the site output directory.
String get siteOutputDirectoryPath => path.join(repositoryRoot, '_site');

final bool _runningInCi = Platform.environment['CI'] == 'true';

void groupStart(String text) {
  if (_runningInCi) {
    print('::group::$text');
  } else {
    print('');
  }
}

void groupEnd() {
  if (_runningInCi) {
    print('::endgroup::');
  }
}

int runPubGetIfNecessary(String directory) {
  final pubGetOutput = Process.runSync(Platform.executable, const [
    'pub',
    'get',
  ], workingDirectory: directory);

  if (pubGetOutput.exitCode != 0) {
    final normalOutput = pubGetOutput.stdout.toString();
    final errorOutput = pubGetOutput.stderr.toString();

    stderr.write(normalOutput);
    stderr.write(errorOutput);
    stderr.writeln('Error: Pub get in $directory failed.');
    return 1;
  }

  return 0;
}

extension ArgResultExtensions on ArgResults? {
  /// Assuming its type is [T], get the value specified for
  /// the argument named [key], or the [defaultValue] if not specified.
  T get<T>(String key, T defaultValue) => this?[key] as T? ?? defaultValue;

  /// Assuming its type is [T], get the value specified for
  /// the argument named [key], or throw a [StateError] if not specified.
  T getOrThrow<T>(String key) {
    if (this?[key] case final value?) {
      return value as T;
    }
    throw StateError('Missing required argument: $key');
  }
}

String? _nonEmptyEnv(String name) {
  final value = Platform.environment[name]?.trim();
  return value == null || value.isEmpty ? null : value;
}

/// Additional `--dart-define` arguments forwarded from process environment
/// variables for non-production site builds and local dev servers.
List<String> nonProductionDartDefines() {
  final dartBaseUrl = _nonEmptyEnv('DART_BASE_URL');
  final flutterDocsBaseUrl = _nonEmptyEnv('FLUTTER_DOCS_BASE_URL');
  final flutterDocsPagefindUrl =
      _nonEmptyEnv('FLUTTER_DOCS_PAGEFIND_URL') ??
      (flutterDocsBaseUrl != null ? '$flutterDocsBaseUrl/pagefind/' : null);
  final flutterWwwBaseUrl = _nonEmptyEnv('FLUTTER_WWW_BASE_URL');
  final flutterWwwPagefindUrl =
      _nonEmptyEnv('FLUTTER_WWW_PAGEFIND_URL') ??
      (flutterWwwBaseUrl != null ? '$flutterWwwBaseUrl/pagefind/' : null);

  return [
    if (dartBaseUrl != null) '--dart-define=DART_BASE_URL=$dartBaseUrl',
    if (flutterDocsBaseUrl != null)
      '--dart-define=FLUTTER_DOCS_BASE_URL=$flutterDocsBaseUrl',
    if (flutterDocsPagefindUrl != null)
      '--dart-define=FLUTTER_DOCS_PAGEFIND_URL=$flutterDocsPagefindUrl',
    if (flutterWwwBaseUrl != null)
      '--dart-define=FLUTTER_WWW_BASE_URL=$flutterWwwBaseUrl',
    if (flutterWwwPagefindUrl != null)
      '--dart-define=FLUTTER_WWW_PAGEFIND_URL=$flutterWwwPagefindUrl',
  ];
}

/// A collection of the paths of all Dart projects with
/// a pubspec.yaml file in the `/examples` directory,
/// excluding ones in hidden directories or codelabs.
final List<String> dartProjectExampleDirectories =
    findNestedDirectoriesWithPubspec(
      Directory('examples'),
      skipPaths: {},
      skipHidden: true,
    )..sort();

List<String> findNestedDirectoriesWithPubspec(
  Directory rootDirectory, {
  Set<String> skipPaths = const {},
  bool skipHidden = true,
}) {
  final normalizedPath = path.normalize(rootDirectory.path);

  // Base case: Doesn't exist, skipped, or hidden.
  if (skipPaths.contains(normalizedPath) ||
      (skipHidden && path.basename(normalizedPath).startsWith('.')) ||
      !rootDirectory.existsSync()) {
    return const <String>[];
  }

  final directoriesWithPubspec = <String>[];

  for (final entity in rootDirectory.listSync()) {
    if (entity is Directory) {
      // If this entity is a direct, recurse in to it
      // to find any pubspec files.
      directoriesWithPubspec.addAll(
        findNestedDirectoriesWithPubspec(
          entity,
          skipPaths: skipPaths,
          skipHidden: skipHidden,
        ),
      );
    } else if (entity is File && path.basename(entity.path) == 'pubspec.yaml') {
      // If the directory has a pubspec.yaml file, this directory counts.
      directoriesWithPubspec.add(normalizedPath);
    }
  }

  return directoriesWithPubspec;
}
