// Copyright (c) 2025, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'package:jaspr/server.dart';
import 'package:jaspr_content/components/file_tree.dart';
import 'package:jaspr_content/components/post_break.dart';
import 'package:jaspr_content/jaspr_content.dart' hide BlogLayout;
import 'package:jaspr_content/theme.dart';
import 'package:path/path.dart' as path;
import 'package:site_shared/blog.dart';
import 'package:site_shared/components/blog/blog_index.dart';
import 'package:site_shared/components/common/card.dart';
import 'package:site_shared/components/common/fragment_target.dart';
import 'package:site_shared/components/common/tabs.dart';
import 'package:site_shared/components/common/youtube_embed.dart';
import 'package:site_shared/components/tutorial/quiz.dart';
import 'package:site_shared/components/tutorial/stepper.dart';
import 'package:site_shared/components/tutorial/summary_card.dart';
import 'package:site_shared/components/tutorial/tutorial_outline.dart';
import 'package:site_shared/markdown.dart';
import 'package:site_shared/page_extensions.dart' hide CodeBlockProcessor;

import 'main.server.options.dart'; // Generated. Do not remove or edit.
import 'src/archive/archive_table.dart';
import 'src/components/common/dash_image.dart';
import 'src/components/common/github_embed.dart';
import 'src/components/pages/changelog/changelog_index.dart';
import 'src/extensions/code_block_processor.dart';
import 'src/extensions/glossary_link_processor.dart';
import 'src/extensions/tutorial_navigation.dart';
import 'src/layouts/blog_layout.dart';
import 'src/layouts/doc_layout.dart';
import 'src/layouts/homepage_layout.dart';
import 'src/layouts/learn_layout.dart';
import 'src/loaders/data_processor.dart';
import 'src/pages/changelog_slices.dart';
import 'src/pages/custom_pages.dart';
import 'src/pages/diagnostic_index.dart';
import 'src/pages/lint_index.dart';
import 'src/pages/markdown.dart';
import 'src/pages/robots_txt.dart';
import 'src/templating/dash_template_engine.dart';
import 'src/util.dart';

/// The root of the directory where site Markdown content is stored.
final String _contentDirectory = path.join(siteSrcDirectoryPath, 'content');

void main() {
  preserveUnderscoresInSlugify = true;
  Jaspr.initializeApp(options: defaultServerOptions);

  final assetManager = AssetManager(
    directory: _contentDirectory,
    outputPrefix: 'images',
    dataProperties: const {'page.image', 'page.socialImage'},
    filterPages: (page) => page.path.startsWith('blog/'),
  );

  ServerApp.addMiddleware(assetManager.middleware);

  final passThroughPattern = RegExp(r'.*\.(txt|json)$');

  final defaultPageConfig = PageConfig(
    dataLoaders: [
      FilesystemDataLoader(path.join(siteSrcDirectoryPath, 'data')),
      DataProcessor(),
      assetManager.dataLoader,
    ],
    templateEngine: DashTemplateEngine(
      partialDirectoryPath: path.canonicalize(
        path.join(siteSrcDirectoryPath, '_includes'),
      ),
    ),
    parsers: const [
      DashMarkdownParser(),
      HtmlParser(),
    ],
    rawOutputPattern: passThroughPattern,
    extensions: [
      const AttributeProcessor(),
      const HeaderExtractorExtension(),
      const HeaderWrapperExtension(),
      const TableWrapperExtension(),
      const CodeBlockProcessor(),
      const GlossaryLinkProcessor(),
      const TutorialNavigationExtension(),
      assetManager.pageExtension,
    ],
    components: [
      const DashTabs(),
      const Stepper(),
      const YoutubeEmbed(),
      const FileTree(),
      const FragmentTargetMarkdownComponent(),
      const IconMarkdownComponent(),
      const Quiz(),
      const SummaryCard(),
      const TutorialOutline(showUnitTitle: false),
      const PostBreak(),
      CustomComponent(
        pattern: RegExp('ArchiveTable'),
        builder: (_, attrs, _) => ArchiveTable.fromAttributes(attrs),
      ),
      CustomComponent(
        pattern: RegExp('LintRuleIndex', caseSensitive: false),
        builder: (_, _, _) => const LintRuleIndex(),
      ),
      CustomComponent(
        pattern: RegExp('DiagnosticIndex', caseSensitive: false),
        builder: (_, _, _) => const DiagnosticIndex(),
      ),
      CustomComponent(
        pattern: RegExp('Card', caseSensitive: false),
        builder: (_, attrs, child) => Card.fromAttributes(attrs, child),
      ),
      CustomComponent(
        pattern: RegExp('ChangelogIndex', caseSensitive: false),
        builder: (_, _, _) => const ChangelogIndex(),
      ),
      CustomComponent(
        pattern: RegExp('BlogIndex', caseSensitive: false),
        builder: (_, _, _) => const BlogIndex(),
      ),
      CustomComponent(
        pattern: RegExp('DashImage', caseSensitive: false),
        builder: (_, attrs, _) => DashImage.fromAttributes(attrs),
      ),
      CustomComponent(
        pattern: RegExp('GitHubEmbed', caseSensitive: false),
        builder: (_, attrs, _) => GitHubEmbed.fromAttributes(attrs),
      ),
    ],
    layouts: const [
      DocLayout(),
      HomepageLayout(),
      LearnLayout(),
      BlogLayout(),
    ],
    theme: const ContentTheme.none(),
    secondaryOutputs: [
      const BlogAtomFeedOutput(),
      const RobotsTxtOutput(),
      canonicalMarkdownOutput,
    ],
  );

  // Static changelog slices emit pre-rendered Markdown and JSON directly,
  // bypassing Liquid templating, HTML layout wrapping, and secondary outputs.
  final changelogSlicePageConfig = PageConfig(
    enableFrontmatter: false,
    rawOutputPattern: changelogSlicePathPattern,
  );

  final app = ContentApp.custom(
    eagerlyLoadAllPages: true,
    loaders: [
      FilesystemLoader(
        _contentDirectory,
        filterExtensions: const {'.md', '.html', '.txt'},
        keepSuffixPattern: passThroughPattern,
      ),
      MemoryLoader(pages: allMemoryPages),
    ],
    configResolver: (source) => changelogSlicePathPattern.hasMatch(source.path)
        ? changelogSlicePageConfig
        : defaultPageConfig,
  );

  runApp(app);
}
