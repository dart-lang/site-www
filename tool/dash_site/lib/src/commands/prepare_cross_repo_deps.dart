// Copyright (c) 2026, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:async';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../cross_repo_deps.dart';
import '../utils.dart';

/// Generates or updates `pubspec_overrides.yaml` for any `flutter/website`
/// dependencies tagged with `# flutter/website#<PR>`.
final class PrepareCrossRepoDepsCommand extends Command<int> {
  static const String _pubGetFlag = 'pub-get';

  /// Creates the `prepare-cross-repo-deps` command.
  PrepareCrossRepoDepsCommand() {
    argParser.addFlag(
      _pubGetFlag,
      defaultsTo: true,
      help:
          'Run `dart pub get` after writing or updating '
          'pubspec_overrides.yaml.',
    );
  }

  @override
  String get description =>
      'Generate pubspec_overrides.yaml for tagged flutter/website PR '
      'dependencies.';

  @override
  String get name => 'prepare-cross-repo-deps';

  @override
  Future<int> run() async {
    final runPubGet = argResults.get<bool>(_pubGetFlag, true);
    final noteFile = File(
      p.join(repositoryRoot, '.dart_tool', 'cross_repo_deps_note.md'),
    );
    if (noteFile.existsSync()) {
      noteFile.deleteSync();
    }

    final client = GitHubApiClient();
    try {
      final refs = findCrossRepoDeps(rootDirectory: repositoryRoot);
      if (refs.isEmpty) {
        print('No pending flutter/website PR references found.');
        return 0;
      }

      final pullRequests = <int, PullRequestInfo>{};
      for (final prNumber in {for (final ref in refs) ref.prNumber}) {
        pullRequests[prNumber] = await client.fetchFlutterWebsitePullRequest(
          prNumber,
        );
      }

      final resolved = resolveOverrides(refs: refs, pullRequests: pullRequests);
      for (final dep in resolved) {
        print(
          'Overriding ${dep.packageName} -> ${dep.targetUrl} @ '
          '${dep.targetRef} (flutter/website#${dep.prNumber}, '
          '${dep.statusLabel})',
        );
      }

      final overridesFile = File(
        p.join(repositoryRoot, 'pubspec_overrides.yaml'),
      );
      final existingContent = overridesFile.existsSync()
          ? overridesFile.readAsStringSync()
          : null;
      final updatedContent = mergePubspecOverrides(
        existingContent: existingContent,
        deps: resolved,
      );
      overridesFile.writeAsStringSync(updatedContent);

      noteFile.parent.createSync(recursive: true);
      noteFile.writeAsStringSync('${buildStagingNote(resolved)}\n');

      if (runPubGet) {
        return runPubGetIfNecessary(repositoryRoot);
      }
      return 0;
    } on FormatException catch (e) {
      stderr.writeln('Error: ${e.message}');
      return 1;
    } on HttpException catch (e) {
      stderr.writeln('Error: ${e.message}');
      return 1;
    } on IOException catch (e) {
      stderr.writeln('Error: Network or I/O failure: $e');
      return 1;
    } on http.ClientException catch (e) {
      stderr.writeln('Error: GitHub request failed: ${e.message}');
      return 1;
    } on TimeoutException {
      stderr.writeln('Error: Timed out waiting for GitHub API response.');
      return 1;
    } finally {
      client.close();
    }
  }
}
