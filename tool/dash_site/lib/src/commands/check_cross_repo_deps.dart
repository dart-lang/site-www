// Copyright (c) 2026, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:async';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:http/http.dart' as http;

import '../cross_repo_deps.dart';
import '../utils.dart';

/// Checks for pending `# flutter/website#<PR>` tags in `pubspec.yaml` files
/// and posts inline review comments with the merge SHA once upstream PRs merge.
final class CheckCrossRepoDepsCommand extends Command<int> {
  @override
  String get description =>
      'Check referenced flutter/website PR dependencies and post update '
      'instructions once merged.';

  @override
  String get name => 'check-cross-repo-deps';

  @override
  Future<int> run() async {
    final summary = StringBuffer();
    final client = GitHubApiClient();

    try {
      final refs = findCrossRepoDeps(rootDirectory: repositoryRoot);
      if (refs.isEmpty) {
        const message = 'No pending flutter/website PR references found.';
        print(message);
        _appendSummary('$message\n');
        return 0;
      }

      final pullRequests = <int, PullRequestInfo>{};
      for (final prNumber in {for (final ref in refs) ref.prNumber}) {
        pullRequests[prNumber] = await client.fetchFlutterWebsitePullRequest(
          prNumber,
        );
      }

      summary
        ..writeln('### Cross-repo `flutter/website` dependencies')
        ..writeln();

      final env = Platform.environment;
      final repository = env['GITHUB_REPOSITORY'] ?? '';
      final headRef = env['HEAD_REF'] ?? '';

      var anyOpen = false;
      var anyMissingForkPin = false;
      var anyClosedUnmerged = false;
      final reviewComments = <ReviewSuggestionComment>[];

      for (final ref in refs) {
        final pr = pullRequests[ref.prNumber]!;
        if (pr.isOpen) {
          anyOpen = true;
          if (pr.isFromFork && ref.pinnedHeadSha == null) {
            anyMissingForkPin = true;
            print(
              '::error file=${ref.file},line=${ref.lineNumber}::'
              'flutter/website#${ref.prNumber} (${ref.packageName}) is from '
              'a fork (${pr.headRepoFullName}); pin a full commit SHA with '
              '# flutter/website#${ref.prNumber}@<full-sha>.',
            );
            summary.writeln(
              '- `${ref.packageName}` (`${ref.file}:${ref.lineNumber}`): '
              '**open fork PR missing `@<full-sha>` pin** — '
              'https://github.com/flutter/website/pull/${ref.prNumber}',
            );
          } else {
            print(
              '::error file=${ref.file},line=${ref.lineNumber}::'
              'Waiting on flutter/website#${ref.prNumber} '
              '(${ref.packageName}) to merge.',
            );
            final pinDetail = switch (ref.pinnedHeadSha) {
              final pinned? when pinned != pr.headSha =>
                ' (pinned at `${pinned.substring(0, 7)}`, '
                    'head at `${pr.headSha.substring(0, 7)}`)',
              final pinned? => ' (pinned at `${pinned.substring(0, 7)}`)',
              null => '',
            };
            summary.writeln(
              '- `${ref.packageName}` (`${ref.file}:${ref.lineNumber}`): '
              '**open**$pinDetail — '
              'https://github.com/flutter/website/pull/${ref.prNumber}',
            );
          }
        } else if (!pr.isMerged || pr.mergeCommitSha.isEmpty) {
          anyClosedUnmerged = true;
          print(
            '::error file=${ref.file},line=${ref.lineNumber}::'
            'flutter/website#${ref.prNumber} (${ref.packageName}) '
            'was closed without merging.',
          );
          summary.writeln(
            '- `${ref.packageName}` (`${ref.file}:${ref.lineNumber}`): '
            '**closed without merging** — '
            'https://github.com/flutter/website/pull/${ref.prNumber}',
          );
        } else {
          final editUrl = env['IS_FORK'] == 'true'
              ? null
              : buildGitHubEditUrl(
                  repository: repository,
                  headRef: headRef,
                  file: ref.file,
                  lineNumber: ref.lineNumber,
                );
          final editLink = editUrl != null
              ? ' ([Edit `${ref.file}`]($editUrl))'
              : '';
          summary.writeln(
            '- `${ref.packageName}` (`${ref.file}:${ref.lineNumber}`): '
            '**merged** at `${pr.mergeCommitSha}` — '
            'https://github.com/flutter/website/pull/${ref.prNumber}'
            '$editLink',
          );
          reviewComments.add(
            ReviewSuggestionComment(
              path: ref.file,
              line: ref.lineNumber,
              body: buildMergeUpdateCommentBody(
                prNumber: ref.prNumber,
                refPrefix: ref.refPrefix,
                mergeCommitSha: pr.mergeCommitSha,
                file: ref.file,
                editUrl: editUrl,
              ),
            ),
          );
        }
      }

      if (anyClosedUnmerged) {
        summary
          ..writeln()
          ..writeln(
            'One or more referenced `flutter/website` PRs were closed '
            'without merging.',
          );
        _appendSummary(summary.toString());
        return 1;
      }

      if (anyOpen) {
        summary.writeln();
        if (anyMissingForkPin) {
          summary.writeln(
            'Fork PRs in `flutter/website` require pinning a full commit SHA '
            'using `# flutter/website#<PR>@<full-sha>`.',
          );
        }
        summary.writeln(
          'Once all referenced `flutter/website` PRs merge, click '
          '**Re-run all jobs** on this check to post the merge commit SHA.',
        );
        _appendSummary(summary.toString());
        return 1;
      }

      await _postMissingComments(
        client: client,
        comments: reviewComments,
        summary: summary,
      );
      _appendSummary(summary.toString());
      return 1;
    } on FormatException catch (e) {
      return _failWithError(e.message, summary);
    } on HttpException catch (e) {
      return _failWithError(e.message, summary);
    } on IOException catch (e) {
      return _failWithError('Network or I/O error: $e', summary);
    } on http.ClientException catch (e) {
      return _failWithError('GitHub request failed: ${e.message}', summary);
    } on TimeoutException {
      return _failWithError(
        'Timed out waiting for GitHub API response.',
        summary,
      );
    } finally {
      client.close();
    }
  }

  int _failWithError(String message, StringBuffer summary) {
    stderr.writeln('Error: $message');
    summary
      ..writeln()
      ..writeln('Error checking cross-repo dependencies: $message');
    _appendSummary(summary.toString());
    return 1;
  }

  Future<void> _postMissingComments({
    required GitHubApiClient client,
    required List<ReviewSuggestionComment> comments,
    required StringBuffer summary,
  }) async {
    final env = Platform.environment;
    final repository = env['GITHUB_REPOSITORY'] ?? '';
    final prNumber = int.tryParse(env['PR_NUMBER'] ?? '');
    final headSha = env['HEAD_SHA'] ?? '';
    final isFork = env['IS_FORK'] == 'true';

    if (repository.isEmpty || prNumber == null || headSha.isEmpty || isFork) {
      summary
        ..writeln()
        ..writeln(
          'Update the tagged `ref:` line(s) in `pubspec.yaml` to the merge '
          'commit SHA(s) above and remove the `# flutter/website#<PR>` '
          'comment.',
        );
      return;
    }

    final existing = await client.fetchPullRequestReviewComments(
      repository: repository,
      prNumber: prNumber,
    );

    // Active comments in GitHub's API carry a non-null `line` even across new
    // commits; outdated comments have `line == null`.
    final pending = comments.where((candidate) {
      return !existing.any(
        (c) =>
            c.line != null &&
            c.path == candidate.path &&
            c.line == candidate.line &&
            c.body == candidate.body,
      );
    }).toList();

    if (pending.isEmpty) {
      print('PR review update comment(s) already posted for this diff.');
      summary
        ..writeln()
        ..writeln(
          'PR review update comment(s) already posted. Update the tagged '
          '`ref:` line(s) and remove `# flutter/website#<PR>` to pass this '
          'check.',
        );
      return;
    }

    final result = await client.postPullRequestReview(
      repository: repository,
      prNumber: prNumber,
      commitId: headSha,
      body:
          'Upstream `flutter/website` PR(s) merged. Update the tagged `ref:` '
          'line(s) below to the merge commit SHA(s) and remove the '
          '`# flutter/website#<PR>` comment.',
      comments: pending,
    );

    if (result.ok) {
      print('Posted PR review update comment(s) for commit $headSha.');
      summary
        ..writeln()
        ..writeln(
          'Posted PR review update comment(s) with the merge commit SHA(s) '
          'and edit link(s).',
        );
    } else {
      print(
        '::warning::Could not post inline PR review comment '
        '(${result.errorMessage}). Update pubspec.yaml manually with the '
        'merged SHA(s) listed above.',
      );
      summary
        ..writeln()
        ..writeln(
          'Could not post inline PR review comment '
          '(${result.errorMessage}). Update the tagged `ref:` line(s) in '
          '`pubspec.yaml` manually to the merge commit SHA(s) above.',
        );
    }
  }

  void _appendSummary(String content) {
    final summaryPath = Platform.environment['GITHUB_STEP_SUMMARY'];
    if (summaryPath == null || summaryPath.isEmpty) return;
    try {
      File(summaryPath).writeAsStringSync(content, mode: FileMode.append);
    } on IOException catch (e) {
      stderr.writeln('Warning: Failed to write to GITHUB_STEP_SUMMARY: $e');
    }
  }
}
