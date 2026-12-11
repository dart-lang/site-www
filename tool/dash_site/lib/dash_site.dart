// Copyright (c) 2024, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'package:args/command_runner.dart';

import 'src/commands/analyze_dart.dart';
import 'src/commands/build.dart';
import 'src/commands/check_all.dart';
import 'src/commands/check_changelog.dart';
import 'src/commands/check_cross_repo_deps.dart';
import 'src/commands/check_link_references.dart';
import 'src/commands/check_links.dart';
import 'src/commands/check_markdown.dart';
import 'src/commands/check_site_variable.dart';
import 'src/commands/check_tutorial_code.dart';
import 'src/commands/clean.dart';
import 'src/commands/format_dart.dart';
import 'src/commands/freshness.dart';
import 'src/commands/generate_diagnostics.dart';
import 'src/commands/generate_effective_dart_toc.dart';
import 'src/commands/generate_lints.dart';
import 'src/commands/prepare_cross_repo_deps.dart';
import 'src/commands/refresh_excerpts.dart';
import 'src/commands/serve.dart';
import 'src/commands/sync_changelog.dart';
import 'src/commands/test_dart.dart';
import 'src/commands/verify_firebase_json.dart';

/// The root command runner of the Dart documentation website tooling.
///
/// To learn about it and its subcommands,
/// run `dart run dash_site --help`.
final class DashSiteCommandRunner extends CommandRunner<int> {
  DashSiteCommandRunner()
    : super(
        'dart run dash_site',
        'Infrastructure tooling for the Dart documentation website.',
      ) {
    addCommand(CheckLinksCommand());
    addCommand(CheckLinkReferencesCommand());
    addCommand(CheckChangelogCommand());
    addCommand(CheckCrossRepoDepsCommand());
    addCommand(CheckMarkdownCommand());
    addCommand(CheckSiteVariableCommand());
    addCommand(CheckTutorialCodeCommand());
    addCommand(CleanSiteCommand());
    addCommand(VerifyFirebaseJsonCommand());
    addCommand(RefreshExcerptsCommand());
    addCommand(PrepareCrossRepoDepsCommand());
    addCommand(FormatDartCommand());
    addCommand(FreshnessCommand());
    addCommand(GenerateDiagnosticDocs());
    addCommand(GenerateLintDocs());
    addCommand(GenerateEffectiveDartToc());
    addCommand(AnalyzeDartCommand());
    addCommand(TestDartCommand());
    addCommand(CheckAllCommand());
    addCommand(BuildSiteCommand());
    addCommand(ServeSiteCommand());
    addCommand(SyncChangelog());
  }
}
