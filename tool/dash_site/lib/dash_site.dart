// Copyright (c) 2024, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:dash_site_core/dash_site_core.dart';
import 'package:path/path.dart' as path;

import 'src/commands/check_changelog.dart';
import 'src/commands/check_cross_repo_deps.dart';
import 'src/commands/check_markdown.dart';
import 'src/commands/check_site_variable.dart';
import 'src/commands/check_tutorial_code.dart';
import 'src/commands/freshness.dart';
import 'src/commands/generate_diagnostics.dart';
import 'src/commands/generate_effective_dart_toc.dart';
import 'src/commands/generate_lints.dart';
import 'src/commands/prepare_cross_repo_deps.dart';
import 'src/commands/sync_changelog.dart';

/// Configuration for the `dart.dev` site.
final SiteConfig dartDevSiteConfig = SiteConfig(
  name: 'site',
  host: 'dart.dev',
  directory: 'site',
  buildOutputDirectory: '_site',
  jasprOutputDirectory: path.join('site', 'build', 'jaspr'),
  firebaseConfigPath: 'firebase.json',
  firebaseWorkingDirectory: '.',
  firebaseEmulatorPort: 5501,
  defaultFirebaseProjectId: 'default',
  jasprBuildArgs: const ['--no-managed-build-options'],
  jasprServeArgs: const ['--no-managed-build-options'],
  excerptConfig: ExcerptConfig(
    contentDirectory: path.join('src', 'content'),
    defaultTransforms: [
      SimpleReplaceTransform('//!<br>', ''),
      SimpleReplaceTransform(RegExp(r'ellipsis(<\w+>)?(\(\))?;?'), '...'),
      BackReferenceReplaceTransform(RegExp(r'/\*(\s*\.\.\.\s*)\*/'), r'$1'),
      SimpleReplaceTransform(RegExp(r'[\r\n]+$'), ''),
    ],
  ),
);

/// Repository configuration for `dart.dev` tooling.
final DashSiteConfig dartDevDashSiteConfig = DashSiteConfig(
  description: 'Infrastructure tooling for the Dart documentation website.',
  sites: [dartDevSiteConfig],
  rootSentinelPath: 'firebase.json',
  pubGetExecutable: Platform.executable,
  verifyFirebaseEmulatorPort: false,
  formatDirectories: () {
    final root = verifiedRepositoryRoot('firebase.json');
    final examplesDir = Directory(path.join(root, 'examples'));
    return [
      'tool',
      'site',
      if (examplesDir.existsSync())
        for (final entity in examplesDir.listSync())
          if (entity is Directory &&
              !path.basename(entity.path).startsWith('.'))
            path.relative(entity.path, from: root),
    ];
  },
  analyzeMode: AnalyzeMode.workspaceRoot,
  testTargets: () => [
    (path.join('tool', 'dash_site'), 'dart'),
    ('site', 'dart'),
    for (final directory in findRepoDirectoriesWithPubspec(
      dartDevDashSiteConfig,
      'examples',
    ))
      (directory, 'dart'),
  ],
  testFailFast: true,
  runPubGetBeforeTest: true,
  checkAllTasks: (_) => const [
    ['format-dart', '--check'],
    ['analyze-dart'],
    ['test-dart'],
    ['verify-firebase-json'],
    ['check-changelog'],
    ['check-markdown'],
    ['check-tutorial-code'],
    ['refresh-excerpts', '--fail-on-update', '--dry-run'],
  ],
);

/// `dart.dev`-specific commands registered alongside shared commands.
List<Command<int>> get dartDevExtraCommands => [
  CheckChangelogCommand(),
  CheckCrossRepoDepsCommand(),
  CheckMarkdownCommand(),
  CheckSiteVariableCommand(),
  CheckTutorialCodeCommand(),
  FreshnessCommand(),
  GenerateDiagnosticDocs(),
  GenerateLintDocs(),
  GenerateEffectiveDartToc(),
  PrepareCrossRepoDepsCommand(),
  SyncChangelog(),
];

/// Creates the root command runner of the Dart documentation website tooling.
CommandRunner<int> createDashSiteRunner() => DashSiteCommandRunner(
  dartDevDashSiteConfig,
  extraCommands: dartDevExtraCommands,
);
