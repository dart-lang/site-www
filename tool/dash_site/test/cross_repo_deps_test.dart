// Copyright (c) 2026, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:convert';
import 'dart:io';

import 'package:dash_site/src/cross_repo_deps.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  group('parseCrossRepoDepsFromContent', () {
    test('parses tagged dependencies and dev_dependencies with line info', () {
      const content = '''
name: dart_dev_site
dependencies:
  site_shared:
    git:
      url: https://github.com/flutter/website
      path: packages/site_shared
      ref: c8d5e8e5f61ae727679f620c6a5f40c844d59369 # flutter/website#12345
dev_dependencies:
  analysis_defaults:
    git:
      ref: 'abc123' # flutter/website#99
      url: https://github.com/flutter/website.git
      path: packages/analysis_defaults
  other_git:
    git:
      url: https://github.com/other/repo
      ref: def456 # flutter/website#77
''';

      final refs = parseCrossRepoDepsFromContent(
        file: 'site/pubspec.yaml',
        content: content,
      );

      expect(refs, hasLength(2));

      expect(refs[0].file, 'site/pubspec.yaml');
      expect(refs[0].lineNumber, 7);
      expect(refs[0].packageName, 'site_shared');
      expect(refs[0].gitPath, 'packages/site_shared');
      expect(refs[0].prNumber, 12345);
      expect(refs[0].refPrefix, '      ref: ');

      expect(refs[1].lineNumber, 11);
      expect(refs[1].packageName, 'analysis_defaults');
      expect(refs[1].gitPath, 'packages/analysis_defaults');
      expect(refs[1].prNumber, 99);
    });

    test('handles CRLF line endings and trailing slash in URL', () {
      const content =
          'dependencies:\r\n'
          '  site_shared:\r\n'
          '    git:\r\n'
          '      url: https://github.com/flutter/website/\r\n'
          '      path: packages/site_shared\r\n'
          '      ref: abc123 # flutter/website#42\r\n';

      final refs = parseCrossRepoDepsFromContent(
        file: 'site/pubspec.yaml',
        content: content,
      );

      expect(refs, hasLength(1));
      expect(refs.single.lineNumber, 6);
      expect(refs.single.prNumber, 42);
    });

    test('parses optional @<full-sha> and rejects short SHAs', () {
      const fullSha = '0123456789abcdef0123456789abcdef01234567';
      final refs = parseCrossRepoDepsFromContent(
        file: 'site/pubspec.yaml',
        content:
            'dependencies:\n'
            '  site_shared:\n'
            '    git:\n'
            '      url: https://github.com/flutter/website\n'
            '      path: packages/site_shared\n'
            '      ref: base # flutter/website#123@${fullSha.toUpperCase()}\n',
      );
      expect(refs.single.pinnedHeadSha, fullSha);

      expect(
        () => parseCrossRepoDepsFromContent(
          file: 'site/pubspec.yaml',
          content:
              'dependencies:\n'
              '  site_shared:\n'
              '    git:\n'
              '      url: https://github.com/flutter/website\n'
              '      path: packages/site_shared\n'
              '      ref: base # flutter/website#123@abc123\n',
        ),
        throwsFormatException,
      );
    });

    test('throws FormatException when tag is on non-single-line ref', () {
      const content = '''
dependencies:
  site_shared:
    git:
      url: https://github.com/flutter/website # flutter/website#42
      path: packages/site_shared
      ref: abc123
''';

      expect(
        () => parseCrossRepoDepsFromContent(
          file: 'site/pubspec.yaml',
          content: content,
        ),
        throwsFormatException,
      );
    });
  });

  group('resolveOverrides', () {
    test('resolves open and merged PRs and deduplicates shared packages', () {
      const refs = [
        CrossRepoDepRef(
          file: 'site/pubspec.yaml',
          lineNumber: 36,
          packageName: 'site_shared',
          gitPath: 'packages/site_shared',
          prNumber: 100,
          refPrefix: '      ref: ',
        ),
        CrossRepoDepRef(
          file: 'site/pubspec.yaml',
          lineNumber: 47,
          packageName: 'analysis_defaults',
          gitPath: 'packages/analysis_defaults',
          prNumber: 101,
          refPrefix: '      ref: ',
        ),
        CrossRepoDepRef(
          file: 'tool/dash_site/pubspec.yaml',
          lineNumber: 34,
          packageName: 'analysis_defaults',
          gitPath: 'packages/analysis_defaults',
          prNumber: 101,
          refPrefix: '      ref: ',
        ),
      ];
      final pullRequests = {
        100: const PullRequestInfo(
          number: 100,
          state: 'open',
          isMerged: false,
          headCloneUrl: 'https://github.com/fork/website.git',
          headSha: 'headsha123456',
          mergeCommitSha: '',
        ),
        101: const PullRequestInfo(
          number: 101,
          state: 'closed',
          isMerged: true,
          headCloneUrl: '',
          headSha: '',
          mergeCommitSha: 'mergesha7890',
        ),
      };

      final resolved = resolveOverrides(refs: refs, pullRequests: pullRequests);
      expect(resolved, hasLength(2));
      expect(resolved[0].targetUrl, 'https://github.com/fork/website.git');
      expect(resolved[0].targetRef, 'headsha123456');
      expect(resolved[0].statusLabel, 'open');
      expect(resolved[1].targetUrl, 'https://github.com/flutter/website.git');
      expect(resolved[1].targetRef, 'mergesha7890');
      expect(resolved[1].statusLabel, 'merged');
    });

    test('throws FormatException when same package tags conflicting PRs', () {
      const refs = [
        CrossRepoDepRef(
          file: 'site/pubspec.yaml',
          lineNumber: 47,
          packageName: 'analysis_defaults',
          gitPath: 'packages/analysis_defaults',
          prNumber: 100,
          refPrefix: '      ref: ',
        ),
        CrossRepoDepRef(
          file: 'tool/dash_site/pubspec.yaml',
          lineNumber: 34,
          packageName: 'analysis_defaults',
          gitPath: 'packages/analysis_defaults',
          prNumber: 101,
          refPrefix: '      ref: ',
        ),
      ];

      expect(
        () => resolveOverrides(
          refs: refs,
          pullRequests: {
            100: const PullRequestInfo(
              number: 100,
              state: 'open',
              isMerged: false,
              headCloneUrl: 'https://github.com/fork/website.git',
              headSha: 'headsha123456',
              mergeCommitSha: '',
            ),
          },
        ),
        throwsFormatException,
      );
    });

    test('throws FormatException on missing PR or closed unmerged PR', () {
      const refs = [
        CrossRepoDepRef(
          file: 'site/pubspec.yaml',
          lineNumber: 36,
          packageName: 'site_shared',
          gitPath: 'packages/site_shared',
          prNumber: 100,
          refPrefix: '      ref: ',
        ),
      ];

      expect(
        () => resolveOverrides(refs: refs, pullRequests: const {}),
        throwsFormatException,
      );

      expect(
        () => resolveOverrides(
          refs: refs,
          pullRequests: const {
            100: PullRequestInfo(
              number: 100,
              state: 'closed',
              isMerged: false,
              headCloneUrl: '',
              headSha: '',
              mergeCommitSha: '',
            ),
          },
        ),
        throwsFormatException,
      );
    });

    test('requires @<full-sha> for fork PRs and uses pinned SHA when set', () {
      const pinned = '0123456789abcdef0123456789abcdef01234567';
      const forkPr = PullRequestInfo(
        number: 100,
        state: 'open',
        isMerged: false,
        headCloneUrl: 'https://github.com/fork/website.git',
        headSha: 'fedcba9876543210fedcba9876543210fedcba98',
        mergeCommitSha: '',
        headRepoFullName: 'fork/website',
      );

      expect(
        () => resolveOverrides(
          refs: const [
            CrossRepoDepRef(
              file: 'site/pubspec.yaml',
              lineNumber: 36,
              packageName: 'site_shared',
              gitPath: 'packages/site_shared',
              prNumber: 100,
              refPrefix: '      ref: ',
            ),
          ],
          pullRequests: const {100: forkPr},
        ),
        throwsFormatException,
      );

      final resolved = resolveOverrides(
        refs: const [
          CrossRepoDepRef(
            file: 'site/pubspec.yaml',
            lineNumber: 36,
            packageName: 'site_shared',
            gitPath: 'packages/site_shared',
            prNumber: 100,
            refPrefix: '      ref: ',
            pinnedHeadSha: pinned,
          ),
        ],
        pullRequests: const {100: forkPr},
      );
      expect(resolved.single.targetRef, pinned);
    });
  });

  group('mergePubspecOverrides', () {
    const deps = [
      ResolvedCrossRepoDep(
        packageName: 'site_shared',
        gitPath: 'packages/site_shared',
        prNumber: 123,
        targetUrl: 'https://github.com/fork/website.git',
        targetRef: 'abcdef1234567',
        statusLabel: 'open',
      ),
    ];

    test('creates new file when existingContent is null', () {
      final result = mergePubspecOverrides(existingContent: null, deps: deps);

      expect(result, contains('dependency_overrides:\n'));
      expect(result, contains('  site_shared:\n'));
      expect(
        result,
        contains('      url: https://github.com/fork/website.git'),
      );
      expect(result, contains('      path: packages/site_shared'));
      expect(result, contains('      ref: abcdef1234567'));
    });

    test('preserves unrelated overrides, comments, and replaces match', () {
      const existing = '''
dependency_overrides:
  site_shared:
    path: ../old/site_shared
  # Keep local jaspr checkout
  jaspr:
    path: ../jaspr/packages/jaspr
''';

      final result = mergePubspecOverrides(
        existingContent: existing,
        deps: deps,
      );

      expect(result, isNot(contains('../old/site_shared')));
      expect(result, contains('  # Keep local jaspr checkout\n'));
      expect(result, contains('  jaspr:\n    path: ../jaspr/packages/jaspr\n'));
      expect(result, contains('      ref: abcdef1234567'));
    });

    test('handles 4-space indentation, empty {}, and trailing sections', () {
      const fourSpace = '''
dependency_overrides:
    site_shared:
        path: ../old/site_shared
    jaspr:
        path: ../jaspr
extra_section:
  foo: bar
''';

      final updated = mergePubspecOverrides(
        existingContent: fourSpace,
        deps: deps,
      );
      expect(updated, contains('    site_shared:\n'));
      expect(updated, contains('    jaspr:\n'));
      expect(updated, isNot(contains('../old/site_shared')));
      expect(updated, contains('extra_section:\n  foo: bar\n'));

      final fromEmptyMap = mergePubspecOverrides(
        existingContent: 'dependency_overrides: {}\n',
        deps: deps,
      );
      expect(fromEmptyMap, contains('dependency_overrides:\n  site_shared:\n'));
      expect(fromEmptyMap, isNot(contains('{}')));
    });
  });

  group('GitHubApiClient', () {
    test(
      'retries flutter/website unauthenticated on 403 from scoped token',
      () async {
        final seenAuthHeaders = <String?>[];
        final mock = MockClient((request) async {
          seenAuthHeaders.add(request.headers['Authorization']);
          if (request.headers.containsKey('Authorization')) {
            return http.Response('{"message":"Resource not accessible"}', 403);
          }
          return http.Response(
            jsonEncode({
              'number': 42,
              'state': 'open',
              'merged': false,
              'head': {
                'sha': 'abc123',
                'repo': {'clone_url': 'https://github.com/fork/website.git'},
              },
              'merge_commit_sha': null,
            }),
            200,
          );
        });

        final client = GitHubApiClient(
          client: mock,
          sameRepoToken: 'repo-only-token',
          crossRepoToken: 'scoped-pat',
        );
        final pr = await client.fetchFlutterWebsitePullRequest(42);
        expect(pr.number, 42);
        expect(pr.headSha, 'abc123');
        expect(seenAuthHeaders, ['Bearer scoped-pat', null]);
      },
    );

    test(
      'paginates review comments and throws HttpException on non-200',
      () async {
        var page = 0;
        final mock = MockClient((request) async {
          page++;
          if (page == 1) {
            final items = List.generate(
              100,
              (i) => {
                'path': 'site/pubspec.yaml',
                'line': i + 1,
                'commit_id': 'sha1',
                'body': 'c$i',
              },
            );
            return http.Response(jsonEncode(items), 200);
          }
          return http.Response(
            jsonEncode([
              {
                'path': 'site/pubspec.yaml',
                'line': 36,
                'commit_id': 'sha1',
                'body': 'last',
              },
            ]),
            200,
          );
        });

        final client = GitHubApiClient(client: mock, sameRepoToken: 'tok');
        final comments = await client.fetchPullRequestReviewComments(
          repository: 'dart-lang/site-www',
          prNumber: 1,
        );
        expect(comments, hasLength(101));
        expect(comments.last.body, 'last');

        final errorClient = GitHubApiClient(
          client: MockClient((_) async => http.Response('Forbidden', 403)),
          sameRepoToken: 'tok',
        );
        await expectLater(
          errorClient.fetchPullRequestReviewComments(
            repository: 'dart-lang/site-www',
            prNumber: 1,
          ),
          throwsA(isA<HttpException>()),
        );
      },
    );

    test('postPullRequestReview sends expected JSON payload', () async {
      late Map<String, Object?> sentBody;
      late String? sentAuth;
      final client = GitHubApiClient(
        client: MockClient((request) async {
          sentAuth = request.headers['Authorization'];
          sentBody = jsonDecode(request.body) as Map<String, Object?>;
          return http.Response('{}', 200);
        }),
        sameRepoToken: 'same-repo-tok',
      );

      final result = await client.postPullRequestReview(
        repository: 'dart-lang/site-www',
        prNumber: 10,
        commitId: 'headsha',
        body: 'Update ref',
        comments: const [
          ReviewSuggestionComment(
            path: 'site/pubspec.yaml',
            line: 36,
            body: '```suggestion\n      ref: deadbeef\n```',
          ),
        ],
      );

      expect(result.ok, isTrue);
      expect(sentAuth, 'Bearer same-repo-tok');
      expect(sentBody['commit_id'], 'headsha');
      expect(sentBody['event'], 'COMMENT');
      expect(sentBody['comments'], hasLength(1));
    });
  });

  test('buildStagingNote formats markdown note with PR link and short SHA', () {
    final note = buildStagingNote(const [
      ResolvedCrossRepoDep(
        packageName: 'site_shared',
        gitPath: 'packages/site_shared',
        prNumber: 12345,
        targetUrl: 'https://github.com/fork/website.git',
        targetRef: 'abcdef1234567',
        statusLabel: 'open',
      ),
    ]);

    expect(
      note,
      '> [!NOTE]\n'
      '> Built with temporary `flutter/website` dependency overrides:\n'
      '> - `site_shared`: https://github.com/flutter/website/pull/12345 '
      '(`open` at `abcdef1`)',
    );
  });

  test('buildGitHubEditUrl builds link with branch and line fragment', () {
    expect(
      buildGitHubEditUrl(
        repository: 'dart-lang/site-www',
        headRef: 'feat/tree-shakeable-icons',
        file: 'site/pubspec.yaml',
        lineNumber: 36,
      ),
      'https://github.com/dart-lang/site-www/edit/feat/tree-shakeable-icons/'
      'site/pubspec.yaml#L36',
    );
    expect(
      buildGitHubEditUrl(
        repository: '',
        headRef: 'feat/x',
        file: 'site/pubspec.yaml',
        lineNumber: 36,
      ),
      isNull,
    );
  });

  test('buildMergeUpdateCommentBody formats yaml snippet and edit link', () {
    expect(
      buildMergeUpdateCommentBody(
        prNumber: 14151,
        refPrefix: '      ref: ',
        mergeCommitSha: 'deadbeef',
        file: 'site/pubspec.yaml',
        editUrl:
            'https://github.com/dart-lang/site-www/edit/main/'
            'site/pubspec.yaml#L36',
      ),
      '`flutter/website#14151` merged. Replace this line with:\n\n'
      '```yaml\n      ref: deadbeef\n```\n\n'
      '[Edit `site/pubspec.yaml` on GitHub]('
      'https://github.com/dart-lang/site-www/edit/main/'
      'site/pubspec.yaml#L36)',
    );
  });
}
