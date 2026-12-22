// Copyright (c) 2026, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/markdown.dart';

import '../components/pages/changelog/changelog_index.dart';

export 'package:site_shared/markdown.dart'
    show CanonicalMarkdownOutput, createMarkdownHeader;

final RegExp _changelogTagPattern = RegExp(
  r'<ChangelogIndex\s*(?:/>|>\s*</ChangelogIndex>)',
  caseSensitive: false,
);

/// The Markdown secondary output shared by routing and page layouts.
final CanonicalMarkdownOutput canonicalMarkdownOutput = CanonicalMarkdownOutput(
  createBody: renderChangelogMarkdown,
);

/// Renders the Markdown body when [page] contains a `<ChangelogIndex />` tag,
/// or returns `null` when default rendering applies.
String? renderChangelogMarkdown(Page page) {
  if (!_changelogTagPattern.hasMatch(page.content)) {
    return null;
  }

  final changesData = page.data['changelog'] as List<Object?>?;
  final renderedChangelog = changesData != null
      ? ChangelogIndex.renderMarkdown(changesData)
      : '';
  return page.content.replaceFirst(_changelogTagPattern, renderedChangelog);
}
