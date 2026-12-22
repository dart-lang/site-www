// Copyright (c) 2026, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

/// Workspace pubspec files that may pin `flutter/website` dependencies.
const List<String> crossRepoPubspecPaths = [
  'site/pubspec.yaml',
  'tool/dash_site/pubspec.yaml',
];

const Duration _httpTimeout = Duration(seconds: 30);

final RegExp _flutterWebsiteUrlPattern = RegExp(
  r'^https://github\.com/flutter/website(?:\.git|/)?$',
);
final RegExp _prTagPattern = RegExp(r'#\s*flutter/website#(\d+)(?:@(\S+))?');
final RegExp _fullShaPattern = RegExp(r'^[0-9a-fA-F]{40}$');
final RegExp _refPrefixPattern = RegExp(r'^(\s*ref:\s*)');
final RegExp _dependencyOverridesPattern = RegExp(
  r'^dependency_overrides:\s*(.*)$',
);
final RegExp _overridePackagePattern = RegExp(r'^(\s+)([a-zA-Z0-9_-]+):');
final RegExp _topLevelKeyPattern = RegExp(r'^[^\s#]');

/// A `flutter/website` git dependency tagged with `# flutter/website#<PR>`.
final class CrossRepoDepRef {
  /// Creates a reference to a tagged `flutter/website` dependency.
  const CrossRepoDepRef({
    required this.file,
    required this.lineNumber,
    required this.packageName,
    required this.gitPath,
    required this.prNumber,
    required this.refPrefix,
    this.pinnedHeadSha,
  });

  /// Relative path of the `pubspec.yaml` file containing this reference.
  final String file;

  /// One-based line number of the `ref:` line in [file].
  final int lineNumber;

  /// Package name in `dependencies` or `dev_dependencies`.
  final String packageName;

  /// Subdirectory path inside `flutter/website`, or empty if root.
  final String gitPath;

  /// Pull request number in `flutter/website`.
  final int prNumber;

  /// Leading indentation and `ref: ` prefix preserved in suggestions.
  final String refPrefix;

  /// Optional full 40-character commit SHA pinned via `@<full-sha>`.
  final String? pinnedHeadSha;
}

/// Metadata for a `flutter/website` pull request from the GitHub API.
final class PullRequestInfo {
  /// Creates pull request metadata.
  const PullRequestInfo({
    required this.number,
    required this.state,
    required this.isMerged,
    required this.headCloneUrl,
    required this.headSha,
    required this.mergeCommitSha,
    this.headRepoFullName = 'flutter/website',
  });

  /// Parses pull request metadata from a decoded GitHub REST API JSON object.
  factory PullRequestInfo.fromJson(Map<String, Object?> json) {
    final number = json['number'];
    final state = json['state'];
    if (number is! int || state is! String) {
      throw const FormatException(
        'GitHub pull request response is missing number or state.',
      );
    }

    final head = json['head'];
    final headMap = head is Map<String, Object?> ? head : null;
    final headRepo = headMap?['repo'];
    final headRepoMap = headRepo is Map<String, Object?> ? headRepo : null;

    return PullRequestInfo(
      number: number,
      state: state,
      isMerged: json['merged'] as bool? ?? false,
      headCloneUrl: headRepoMap?['clone_url'] as String? ?? '',
      headSha: headMap?['sha'] as String? ?? '',
      mergeCommitSha: json['merge_commit_sha'] as String? ?? '',
      headRepoFullName: headRepoMap?['full_name'] as String? ?? '',
    );
  }

  /// Pull request number.
  final int number;

  /// Pull request state (`open` or `closed`).
  final String state;

  /// Whether the pull request has been merged.
  final bool isMerged;

  /// Clone URL of the pull request's head repository.
  final String headCloneUrl;

  /// Head commit SHA of the pull request.
  final String headSha;

  /// Merge commit SHA on `main`, if merged.
  final String mergeCommitSha;

  /// Full `owner/name` of the pull request's head repository.
  final String headRepoFullName;

  /// Whether the pull request is currently open.
  bool get isOpen => state == 'open';

  /// Whether the pull request comes from a fork outside `flutter/website`.
  bool get isFromFork => headRepoFullName != 'flutter/website';
}

/// A resolved `pubspec_overrides.yaml` target for a [CrossRepoDepRef].
final class ResolvedCrossRepoDep {
  /// Creates a resolved dependency override target.
  const ResolvedCrossRepoDep({
    required this.packageName,
    required this.gitPath,
    required this.prNumber,
    required this.targetUrl,
    required this.targetRef,
    required this.statusLabel,
  });

  /// Package name to override.
  final String packageName;

  /// Subdirectory path inside the repository, or empty if root.
  final String gitPath;

  /// Referenced `flutter/website` pull request number.
  final int prNumber;

  /// Git repository URL to fetch from.
  final String targetUrl;

  /// Commit SHA to pin in `pubspec_overrides.yaml`.
  final String targetRef;

  /// Human-readable pull request status (`open` or `merged`).
  final String statusLabel;

  /// Abbreviated 7-character commit SHA for display.
  String get shortRef =>
      targetRef.length > 7 ? targetRef.substring(0, 7) : targetRef;
}

/// An existing pull request review comment used for deduplication.
final class ExistingReviewComment {
  /// Creates a record of an existing pull request review comment.
  const ExistingReviewComment({
    required this.path,
    required this.line,
    required this.commitId,
    required this.body,
  });

  /// Parses a review comment from a decoded GitHub REST API JSON object.
  factory ExistingReviewComment.fromJson(Map<String, Object?> json) {
    final lineValue = json['line'];
    return ExistingReviewComment(
      path: json['path'] as String? ?? '',
      line: lineValue is int ? lineValue : null,
      commitId: json['commit_id'] as String? ?? '',
      body: json['body'] as String? ?? '',
    );
  }

  /// File path the comment is attached to.
  final String path;

  /// Current diff line number, or `null` if the comment is outdated.
  final int? line;

  /// Commit SHA the comment was originally posted on.
  final String commitId;

  /// Markdown body of the comment.
  final String body;
}

/// A single inline suggestion comment to include in a pull request review.
final class ReviewSuggestionComment {
  /// Creates a review suggestion comment on [path] at [line].
  const ReviewSuggestionComment({
    required this.path,
    required this.line,
    required this.body,
  });

  /// File path in the pull request diff.
  final String path;

  /// One-based line number in the pull request diff.
  final int line;

  /// Markdown body containing a GitHub `suggestion` fenced block.
  final String body;

  /// Serializes this comment for the GitHub pull request review API.
  Map<String, Object?> toJson() => {
    'path': path,
    'line': line,
    'side': 'RIGHT',
    'body': body,
  };
}

/// Finds all `flutter/website` git dependencies tagged with
/// `# flutter/website#<PR>` in [pubspecRelativePaths] under [rootDirectory].
List<CrossRepoDepRef> findCrossRepoDeps({
  required String rootDirectory,
  Iterable<String> pubspecRelativePaths = crossRepoPubspecPaths,
}) {
  final refs = <CrossRepoDepRef>[];

  for (final relativePath in pubspecRelativePaths) {
    final file = File(p.join(rootDirectory, relativePath));
    if (!file.existsSync()) continue;
    refs.addAll(
      parseCrossRepoDepsFromContent(
        file: relativePath,
        content: file.readAsStringSync(),
      ),
    );
  }

  return refs;
}

/// Parses tagged `flutter/website` git dependencies from [content] of [file].
///
/// Throws a [FormatException] if a `# flutter/website#<PR>` tag appears on a
/// `flutter/website` git dependency that does not use single-line
/// `ref: <sha> # flutter/website#<PR>` syntax.
List<CrossRepoDepRef> parseCrossRepoDepsFromContent({
  required String file,
  required String content,
}) {
  final root = loadYamlNode(content);
  if (root is! YamlMap) return const [];

  final lines = content.replaceAll('\r\n', '\n').split('\n');
  final refs = <CrossRepoDepRef>[];

  for (final sectionName in const ['dependencies', 'dev_dependencies']) {
    final section = root[sectionName];
    if (section is! YamlMap) continue;

    for (final entry in section.entries) {
      final pkgName = entry.key.toString();
      final pkgSpec = entry.value;
      if (pkgSpec is! YamlMap) continue;

      final gitSpec = pkgSpec['git'];
      if (gitSpec is! YamlMap) continue;

      final url = gitSpec['url']?.toString().trim() ?? '';
      if (!_flutterWebsiteUrlPattern.hasMatch(url)) continue;

      final refNode = gitSpec.nodes['ref'];
      if (refNode == null) {
        if (_prTagPattern.hasMatch(gitSpec.span.text)) {
          throw FormatException(
            'Found `# flutter/website#<PR>` in $file for `$pkgName`, '
            'but `git.ref` is missing.',
          );
        }
        continue;
      }

      final zeroBasedLine = refNode.span.start.line;
      if (zeroBasedLine < 0 || zeroBasedLine >= lines.length) continue;

      final sourceLine = lines[zeroBasedLine];
      final prMatch = _prTagPattern.firstMatch(sourceLine);
      final prefixMatch = _refPrefixPattern.firstMatch(sourceLine);

      if (prMatch != null && prefixMatch != null) {
        final prNumber = int.parse(prMatch.group(1)!);
        final rawSha = prMatch.group(2);
        if (rawSha != null && !_fullShaPattern.hasMatch(rawSha)) {
          throw FormatException(
            'Invalid pinned SHA "$rawSha" for flutter/website#$prNumber in '
            '$file for `$pkgName`. Expected a full 40-character hexadecimal '
            'commit SHA.',
          );
        }
        refs.add(
          CrossRepoDepRef(
            file: file,
            lineNumber: zeroBasedLine + 1,
            packageName: pkgName,
            gitPath: gitSpec['path']?.toString().trim() ?? '',
            prNumber: prNumber,
            refPrefix: prefixMatch.group(1)!,
            pinnedHeadSha: rawSha?.toLowerCase(),
          ),
        );
      } else if (_prTagPattern.hasMatch(gitSpec.span.text)) {
        throw FormatException(
          'Invalid `# flutter/website#<PR>` placement in $file for '
          '`$pkgName` (line ${zeroBasedLine + 1}). Place it at the end of a '
          'single-line `ref: <sha> # flutter/website#<PR>` entry.',
        );
      }
    }
  }

  return refs;
}

/// Resolves unique package overrides and validates consistency.
///
/// Throws a [FormatException] if the same package references conflicting PRs,
/// `git.path` values, or pinned `@<full-sha>` values; if [pullRequests] is
/// missing a referenced PR; if an open PR has no accessible head repository;
/// if an open PR from a fork is missing `@<full-sha>`; if a merged PR has no
/// `merge_commit_sha`; or if a referenced PR was closed without merging.
List<ResolvedCrossRepoDep> resolveOverrides({
  required List<CrossRepoDepRef> refs,
  required Map<int, PullRequestInfo> pullRequests,
}) {
  final seenByPackage =
      <String, ({int prNumber, String gitPath, String? pinnedHeadSha})>{};
  final resolved = <ResolvedCrossRepoDep>[];

  for (final ref in refs) {
    final previous = seenByPackage[ref.packageName];
    if (previous != null) {
      if (previous.prNumber != ref.prNumber) {
        throw FormatException(
          "Package '${ref.packageName}' references conflicting PRs "
          '(#${previous.prNumber} vs #${ref.prNumber}).',
        );
      }
      if (previous.gitPath != ref.gitPath) {
        throw FormatException(
          "Package '${ref.packageName}' references conflicting git paths "
          "('${previous.gitPath}' vs '${ref.gitPath}').",
        );
      }
      if (previous.pinnedHeadSha != ref.pinnedHeadSha) {
        throw FormatException(
          "Package '${ref.packageName}' references conflicting pinned SHAs "
          "('${previous.pinnedHeadSha}' vs '${ref.pinnedHeadSha}').",
        );
      }
      continue;
    }
    seenByPackage[ref.packageName] = (
      prNumber: ref.prNumber,
      gitPath: ref.gitPath,
      pinnedHeadSha: ref.pinnedHeadSha,
    );

    final pr = pullRequests[ref.prNumber];
    if (pr == null) {
      throw FormatException(
        'Missing pull request metadata for flutter/website#${ref.prNumber}.',
      );
    }

    if (pr.isOpen) {
      if (pr.headCloneUrl.isEmpty || pr.headSha.isEmpty) {
        throw FormatException(
          'flutter/website#${pr.number} is open but has no accessible head '
          'repository.',
        );
      }
      if (pr.isFromFork && ref.pinnedHeadSha == null) {
        throw FormatException(
          'flutter/website#${pr.number} is from a fork '
          '(${pr.headRepoFullName}); pin a full commit SHA with '
          '`# flutter/website#${pr.number}@<full-sha>`.',
        );
      }
      resolved.add(
        ResolvedCrossRepoDep(
          packageName: ref.packageName,
          gitPath: ref.gitPath,
          prNumber: ref.prNumber,
          targetUrl: pr.headCloneUrl,
          targetRef: ref.pinnedHeadSha ?? pr.headSha,
          statusLabel: 'open',
        ),
      );
    } else if (pr.isMerged) {
      if (pr.mergeCommitSha.isEmpty) {
        throw FormatException(
          'flutter/website#${pr.number} is merged but has no '
          'merge_commit_sha.',
        );
      }
      resolved.add(
        ResolvedCrossRepoDep(
          packageName: ref.packageName,
          gitPath: ref.gitPath,
          prNumber: ref.prNumber,
          targetUrl: 'https://github.com/flutter/website.git',
          targetRef: pr.mergeCommitSha,
          statusLabel: 'merged',
        ),
      );
    } else {
      throw FormatException(
        'flutter/website#${pr.number} was closed without merging.',
      );
    }
  }

  return resolved;
}

/// Merges [deps] into [existingContent] (if any) of `pubspec_overrides.yaml`,
/// preserving unrelated package overrides, comments, and other sections.
String mergePubspecOverrides({
  required String? existingContent,
  required List<ResolvedCrossRepoDep> deps,
}) {
  if (existingContent == null || existingContent.trim().isEmpty) {
    return '# Generated by dart run dash_site prepare-cross-repo-deps\n'
        'dependency_overrides:\n'
        '${_formatOverrideEntries(deps, indent: '  ')}';
  }

  final replaceNames = {for (final dep in deps) dep.packageName};
  final lines = existingContent.replaceAll('\r\n', '\n').split('\n');
  while (lines.isNotEmpty && lines.last.isEmpty) {
    lines.removeLast();
  }

  final detectedIndent = _detectOverrideIndent(lines) ?? '  ';
  final newEntries = _formatOverrideEntries(deps, indent: detectedIndent);

  final buffer = StringBuffer();
  var inOverrides = false;
  var skipPackage = false;
  var sawOverrides = false;
  var inserted = false;
  var pkgIndentLen = detectedIndent.length;

  void appendNewEntries() {
    if (!inserted) {
      buffer.write(newEntries);
      inserted = true;
    }
  }

  for (final line in lines) {
    final headerMatch = _dependencyOverridesPattern.firstMatch(line);
    if (headerMatch != null) {
      inOverrides = true;
      skipPackage = false;
      sawOverrides = true;
      final rest = headerMatch.group(1)?.trim() ?? '';
      // Normalize empty flow/null forms (`{}`, `null`) to a block mapping.
      if (rest == '{}' || rest == 'null' || rest == '~') {
        buffer.writeln('dependency_overrides:');
      } else {
        buffer.writeln(line);
      }
      continue;
    }

    if (inOverrides) {
      if (_topLevelKeyPattern.hasMatch(line)) {
        appendNewEntries();
        inOverrides = false;
        skipPackage = false;
        buffer.writeln(line);
        continue;
      }

      final trimmed = line.trimLeft();
      final leadingSpaces = line.length - trimmed.length;

      // Preserve blank lines and comments not nested deeper than package keys.
      if (trimmed.isEmpty ||
          (trimmed.startsWith('#') && leadingSpaces <= pkgIndentLen)) {
        if (trimmed.startsWith('#') && leadingSpaces <= pkgIndentLen) {
          skipPackage = false;
        }
        if (!skipPackage || trimmed.isEmpty) {
          buffer.writeln(line);
        }
        continue;
      }

      final pkgMatch = _overridePackagePattern.firstMatch(line);
      if (pkgMatch != null && leadingSpaces <= pkgIndentLen) {
        pkgIndentLen = pkgMatch.group(1)!.length;
        skipPackage = replaceNames.contains(pkgMatch.group(2));
        if (!skipPackage) {
          buffer.writeln(line);
        }
        continue;
      }

      if (!skipPackage) {
        buffer.writeln(line);
      }
      continue;
    }

    buffer.writeln(line);
  }

  if (sawOverrides) {
    appendNewEntries();
  } else {
    buffer.writeln('dependency_overrides:');
    appendNewEntries();
  }

  return buffer.toString();
}

String? _detectOverrideIndent(List<String> lines) {
  var inOverrides = false;
  for (final line in lines) {
    if (_dependencyOverridesPattern.hasMatch(line)) {
      inOverrides = true;
      continue;
    }
    if (!inOverrides) continue;
    if (_topLevelKeyPattern.hasMatch(line)) break;
    final trimmed = line.trimLeft();
    if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
    final match = _overridePackagePattern.firstMatch(line);
    if (match != null) return match.group(1);
  }
  return null;
}

String _formatOverrideEntries(
  List<ResolvedCrossRepoDep> deps, {
  required String indent,
}) {
  final buffer = StringBuffer();
  for (final dep in deps) {
    buffer.writeln('$indent${dep.packageName}:');
    buffer.writeln('$indent  git:');
    buffer.writeln('$indent    url: ${dep.targetUrl}');
    if (dep.gitPath.isNotEmpty) {
      buffer.writeln('$indent    path: ${dep.gitPath}');
    }
    buffer.writeln('$indent    ref: ${dep.targetRef}');
  }
  return buffer.toString();
}

/// Formats the Markdown note appended to staging preview PR comments.
String buildStagingNote(List<ResolvedCrossRepoDep> deps) {
  final buffer = StringBuffer()
    ..writeln('> [!NOTE]')
    ..writeln('> Built with temporary `flutter/website` dependency overrides:');
  for (final dep in deps) {
    buffer.writeln(
      '> - `${dep.packageName}`: '
      'https://github.com/flutter/website/pull/${dep.prNumber} '
      '(`${dep.statusLabel}` at `${dep.shortRef}`)',
    );
  }
  return buffer.toString().trimRight();
}

/// Builds the GitHub Web UI edit URL for [file] at [lineNumber] on [headRef].
String? buildGitHubEditUrl({
  required String repository,
  required String headRef,
  required String file,
  required int lineNumber,
}) {
  if (repository.isEmpty || headRef.isEmpty) return null;
  return Uri(
    scheme: 'https',
    host: 'github.com',
    path: '/$repository/edit/$headRef/$file',
    fragment: 'L$lineNumber',
  ).toString();
}

/// Formats an inline review comment body with the merged `ref:` line and an
/// optional GitHub edit link (avoiding `suggestion` blocks so commits are
/// attributed solely to the user and pass CLA checks).
String buildMergeUpdateCommentBody({
  required int prNumber,
  required String refPrefix,
  required String mergeCommitSha,
  required String file,
  String? editUrl,
}) {
  final buffer = StringBuffer()
    ..writeln('`flutter/website#$prNumber` merged. Replace this line with:')
    ..writeln()
    ..writeln('```yaml')
    ..writeln('$refPrefix$mergeCommitSha')
    ..write('```');

  if (editUrl != null && editUrl.isNotEmpty) {
    buffer
      ..writeln()
      ..writeln()
      ..write('[Edit `$file` on GitHub]($editUrl)');
  }

  return buffer.toString();
}

/// Minimal GitHub REST API client that isolates cross-repo requests from
/// repo-scoped tokens such as `GITHUB_TOKEN`.
final class GitHubApiClient {
  /// Creates a GitHub API client.
  ///
  /// When tokens are not provided explicitly, [sameRepoToken] falls back to
  /// `GH_TOKEN`, `GH_PAT_TOKEN`, or `GITHUB_TOKEN`, while [crossRepoToken]
  /// falls back to `CROSS_REPO_GH_TOKEN` or `GH_PAT_TOKEN` (never
  /// `GITHUB_TOKEN`, which is scoped to the current repository).
  GitHubApiClient({
    http.Client? client,
    String? sameRepoToken,
    String? crossRepoToken,
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null,
       _sameRepoToken = sameRepoToken ?? resolveSameRepoToken(),
       _crossRepoToken = crossRepoToken ?? resolveCrossRepoToken();

  final http.Client _client;
  final bool _ownsClient;
  final String? _sameRepoToken;
  final String? _crossRepoToken;

  /// Resolves a token for requests to the current repository (`site-www`).
  static String? resolveSameRepoToken() {
    for (final key in const ['GH_TOKEN', 'GH_PAT_TOKEN', 'GITHUB_TOKEN']) {
      final value = Platform.environment[key];
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  /// Resolves an optional token usable for cross-repo reads (`flutter/website`).
  static String? resolveCrossRepoToken() {
    for (final key in const ['CROSS_REPO_GH_TOKEN', 'GH_PAT_TOKEN']) {
      final value = Platform.environment[key];
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  Map<String, String> _headersFor({String? token}) => {
    'Accept': 'application/vnd.github+json',
    'User-Agent': 'dart-lang-site-www-dash-site',
    'X-GitHub-Api-Version': '2022-11-28',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  /// Fetches pull request metadata for [prNumber] from `flutter/website`.
  ///
  /// If a configured cross-repo token is rejected with 401/403/404 (for
  /// example, a fine-grained PAT scoped only to `dart-lang/site-www`), retries
  /// unauthenticated because `flutter/website` is public.
  Future<PullRequestInfo> fetchFlutterWebsitePullRequest(int prNumber) async {
    final uri = Uri.https(
      'api.github.com',
      '/repos/flutter/website/pulls/$prNumber',
    );
    var response = await _client
        .get(uri, headers: _headersFor(token: _crossRepoToken))
        .timeout(_httpTimeout);

    if (_crossRepoToken != null &&
        (response.statusCode == 401 ||
            response.statusCode == 403 ||
            response.statusCode == 404)) {
      response = await _client
          .get(uri, headers: _headersFor())
          .timeout(_httpTimeout);
    }

    if (response.statusCode != 200) {
      throw HttpException(
        'Failed to fetch flutter/website#$prNumber '
        '(${response.statusCode}): ${response.body}',
        uri: uri,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException(
        'Unexpected JSON type in GitHub pull request response.',
      );
    }
    return PullRequestInfo.fromJson(decoded);
  }

  /// Fetches all inline review comments on [repository] PR [prNumber].
  Future<List<ExistingReviewComment>> fetchPullRequestReviewComments({
    required String repository,
    required int prNumber,
  }) async {
    final comments = <ExistingReviewComment>[];
    var page = 1;
    while (true) {
      final uri = Uri.https(
        'api.github.com',
        '/repos/$repository/pulls/$prNumber/comments',
        {'per_page': '100', 'page': '$page'},
      );
      final response = await _client
          .get(uri, headers: _headersFor(token: _sameRepoToken))
          .timeout(_httpTimeout);
      if (response.statusCode != 200) {
        throw HttpException(
          'Failed to fetch review comments for $repository#$prNumber '
          '(${response.statusCode}): ${response.body}',
          uri: uri,
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! List<Object?>) {
        throw const FormatException(
          'Unexpected JSON type in GitHub review comments response.',
        );
      }
      for (final item in decoded) {
        if (item is Map<String, Object?>) {
          comments.add(ExistingReviewComment.fromJson(item));
        }
      }
      if (decoded.length < 100) break;
      page++;
    }
    return comments;
  }

  /// Posts a PR review on [repository] PR [prNumber] with inline [comments].
  Future<({bool ok, String errorMessage})> postPullRequestReview({
    required String repository,
    required int prNumber,
    required String commitId,
    required String body,
    required List<ReviewSuggestionComment> comments,
  }) async {
    final uri = Uri.https(
      'api.github.com',
      '/repos/$repository/pulls/$prNumber/reviews',
    );
    final payload = jsonEncode({
      'commit_id': commitId,
      'event': 'COMMENT',
      'body': body,
      'comments': [for (final c in comments) c.toJson()],
    });
    final response = await _client
        .post(
          uri,
          headers: {
            ..._headersFor(token: _sameRepoToken),
            'Content-Type': 'application/json',
          },
          body: payload,
        )
        .timeout(_httpTimeout);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return (ok: true, errorMessage: '');
    }
    return (
      ok: false,
      errorMessage: 'HTTP ${response.statusCode}: ${response.body}',
    );
  }

  /// Closes the underlying HTTP client if owned by this instance.
  void close() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
