import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:io/io.dart' show copyPathSync;
import 'package:path/path.dart' as path;

import '../utils.dart';

final class ServeSiteCommand extends Command<int> {
  @override
  String get description => 'Serve the site locally.';

  @override
  String get name => 'serve';

  ServeSiteCommand() {
    argParser.addFlag(
      'release',
      defaultsTo: false,
      help: 'Build with compilers used for release builds instead of dartdevc.',
    );
  }

  @override
  Future<int> run() async {
    final release = argResults!.flag('release');

    _syncDevPagefindBundle();

    final process = await Process.start(
      Platform.resolvedExecutable,
      [
        'run',
        'jaspr_cli:jaspr',
        'serve',
        // Use build_web_compiler options specified in build.yaml instead of
        // those specified by jaspr_cli.
        '--no-managed-build-options',
        '--dart-define=PRODUCTION=false',
        ...nonProductionDartDefines(),
        if (release) '--release',
      ],
      workingDirectory: 'site',
      runInShell: true,
      mode: ProcessStartMode.inheritStdio,
    );

    final processExitCode = await process.exitCode;
    return processExitCode;
  }

  /// Copies a previously built Pagefind bundle into `site/web/pagefind` so
  /// local `jaspr serve` sessions can exercise live search.
  void _syncDevPagefindBundle() {
    final builtBundle = Directory(
      path.join(siteOutputDirectoryPath, 'pagefind'),
    );
    if (!builtBundle.existsSync()) return;

    final devBundle = Directory(
      path.join(repositoryRoot, 'site', 'web', 'pagefind'),
    );
    if (devBundle.existsSync()) {
      devBundle.deleteSync(recursive: true);
    }
    copyPathSync(builtBundle.path, devBundle.path);
  }
}
