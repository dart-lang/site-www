// Copyright (c) 2025, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/components/common/page_header.dart';
import 'package:site_shared/components/layout/trailing_content.dart';
import 'package:site_shared/navigation.dart';

import '../components/layout/toc.dart';
import '../models/on_this_page_model.dart';
import '../pages/markdown.dart';
import 'dash_layout.dart';

/// The Jaspr Content layout to use for normal docs pages,
/// adding elements such as breadcrumbs, TOC, and prev/next cards.
class DocLayout extends DashLayout {
  const DocLayout();

  @override
  String get name => 'docs';

  bool get showTocDefault => true;

  @override
  ({Set<String> prerender, Set<String> prefetch}) speculationUrls(Page page) {
    final pageData = page.data.page;
    return (
      prerender: {?PageNavigationEntry.urlFromData(pageData['next'])},
      prefetch: {?PageNavigationEntry.urlFromData(pageData['prev'])},
    );
  }

  @override
  Component buildBody(Page page, Component child) {
    final pageData = page.data.page;

    final pageTitle = pageData['title'] as String;
    final pageDescription = (pageData['description'] as String?)?.trim();
    final tocData = showTocDefault ? OnThisPageData.fromPage(page) : null;

    return super.buildBody(
      page,
      Component.fragment(
        [
          if (tocData == null)
            const Document.body(attributes: {'data-toc': 'false'})
          else
            NarrowTableOfContents(
              tocData,
              currentTitle: pageTitle,
            ),
          ?buildBanner(page),
          div(classes: 'after-leading-content', [
            if (tocData != null)
              aside(id: 'side-menu', [
                WideTableOfContents(tocData),
              ]),
            article([
              div(classes: 'content', [
                PageHeader(
                  title: pageTitle,
                  description: pageDescription,
                  showBreadcrumbs: pageData['showBreadcrumbs'] as bool? ?? true,
                  splitTitleByUnderscores:
                      pageData['underscore_breaker_titles'] as bool? ?? false,
                  markdownTitle: false,
                  markdownUrl: canonicalMarkdownOutput.routeForPage(page),
                ),
                child,
                PrevNext(
                  previousPage: PageNavigationEntry.fromData(pageData['prev']),
                  nextPage: PageNavigationEntry.fromData(pageData['next']),
                  markdownTitle: false,
                ),
                const TrailingContent(
                  productName: 'Dart',
                  versionKey: 'documentedDartVersion',
                  versionConfigPath: 'src/data/site.yaml',
                  versionExample: '3.14',
                ),
              ]),
            ]),
          ]),
        ],
      ),
    );
  }
}
