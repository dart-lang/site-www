// Copyright (c) 2025, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/components/common/breadcrumbs.dart';
import 'package:site_shared/components/common/page_header.dart';
import 'package:site_shared/components/layout/trailing_content.dart';
import 'package:site_shared/navigation.dart';
import 'package:site_shared/seo.dart';
import 'package:site_shared/structured_data.dart';

import '../components/layout/toc.dart';
import '../models/on_this_page_model.dart';
import '../pages/markdown.dart';
import '../utils/active_nav.dart';
import 'dash_layout.dart';

/// The Jaspr Content layout to use for normal docs pages,
/// adding elements such as breadcrumbs, TOC, and prev/next cards.
class DocLayout extends DashLayout {
  const DocLayout();

  @override
  String get name => 'docs';

  bool get showTocDefault => true;

  /// Whether [page] should show breadcrumbs,
  /// which it does unless its `showBreadcrumbs` metadata is `false`.
  bool _showBreadcrumbs(Page page) =>
      page.data.page['showBreadcrumbs'] as bool? ?? true;

  /// Whether [page] only redirects to another page.
  bool _isRedirect(Page page) => switch (page.data.page['redirectTo']) {
    final String redirectTo => redirectTo.isNotEmpty,
    _ => false,
  };

  @override
  ({Set<String> prerender, Set<String> prefetch}) speculationUrls(Page page) {
    final pageData = page.data.page;
    return (
      prerender: {?PageNavigationEntry.urlFromData(pageData['next'])},
      prefetch: {?PageNavigationEntry.urlFromData(pageData['prev'])},
    );
  }

  @override
  Iterable<Component> buildHead(Page page) => [
    ...super.buildHead(page),
    // Redirect stubs aren't real pages, so don't describe them.
    if (!_isRedirect(page))
      Builder(
        builder: (context) {
          final siteData = page.data.site;
          final pageData = page.data.page;
          final structuredData = buildPageStructuredData(
            siteUrl: siteData['url'] as String,
            siteName: siteData['title'] as String,
            siteDescription: siteData['description'] as String,
            pageUrl: page.url,
            title: pageData['title'] as String,
            pageDescription: pageData['description'] as String?,
            breadcrumbs: _showBreadcrumbs(page)
                ? breadcrumbsForPage(context.pages, page)
                : null,
          );
          return script(
            attributes: const {'type': 'application/ld+json'},
            content: encodeJsonLdForHtml(structuredData),
          );
        },
      ),
  ];

  @override
  Component buildBody(Page page, Component child) {
    final pageData = page.data.page;

    final pageTitle = pageData['title'] as String;
    final pageDescription = (pageData['description'] as String?)?.trim();
    final tocData = showTocDefault ? OnThisPageData.fromPage(page) : null;
    final shouldIndex =
        !isNoIndexFlag(pageData['noindex']) && pageData['sitemap'] != false;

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
            article(
              attributes: {
                if (shouldIndex) ...{
                  'data-pagefind-body': '',
                  'data-pagefind-weight': ?_pagefindWeight(page),
                  'data-pagefind-filter':
                      'section:${_pagefindSection(page.url)}',
                } else
                  'data-pagefind-ignore': 'all',
              },
              [
                div(classes: 'content', [
                  if (shouldIndex) ...[
                    span(
                      classes: 'site-search-sr-only',
                      attributes: const {'data-pagefind-meta': 'title'},
                      [.text(pageTitle)],
                    ),
                    span(
                      classes: 'site-search-sr-only',
                      attributes: {
                        'data-pagefind-filter':
                            'site:${_pagefindSiteCategory(page.url)}',
                      },
                      const [],
                    ),
                  ],
                  PageHeader(
                    title: pageTitle,
                    description: pageDescription,
                    showBreadcrumbs: _showBreadcrumbs(page),
                    splitTitleByUnderscores:
                        pageData['underscore_breaker_titles'] as bool? ?? false,
                    markdownUrl: canonicalMarkdownOutput.routeForPage(page),
                  ),
                  child,
                  div(
                    attributes: const {'data-pagefind-ignore': 'all'},
                    [
                      PrevNext(
                        previousPage: PageNavigationEntry.fromData(
                          pageData['prev'],
                        ),
                        nextPage: PageNavigationEntry.fromData(
                          pageData['next'],
                        ),
                      ),
                      const TrailingContent(
                        productName: 'Dart',
                        versionKey: 'documentedDartVersion',
                        versionConfigPath: 'src/data/site.yaml',
                        versionExample: '3.14',
                      ),
                    ],
                  ),
                ]),
              ],
            ),
          ]),
        ],
      ),
    );
  }
}

String _pagefindSection(String pageUrl) => switch (activeNavEntry(pageUrl)) {
  ActiveNavEntry.learn => 'Learn',
  ActiveNavEntry.blog => 'Blog',
  ActiveNavEntry.overview ||
  ActiveNavEntry.community ||
  ActiveNavEntry.getDart ||
  ActiveNavEntry.docs ||
  null => 'Docs',
};

String _pagefindSiteCategory(String pageUrl) =>
    activeNavEntry(pageUrl) == ActiveNavEntry.blog ? 'Dart Blog' : 'Dart Docs';

/// Returns a custom `data-pagefind-weight` value for pages that should rank
/// lower than core documentation.
String? _pagefindWeight(Page page) {
  if (page.data.page['obsolete'] == true) return '0.1';
  final url = page.url;
  if (url == '/tools/linter-rules/all' || url == '/tools/linter-rules/all/') {
    return '0.15';
  }
  if (url.startsWith('/tools/diagnostics/') ||
      url.startsWith('/tools/linter-rules/')) {
    return '0.2';
  }
  if (url.startsWith('/release/breaking-changes') ||
      url == '/changelog' ||
      url.startsWith('/changelog/')) {
    return '0.25';
  }
  if (url == '/resources/glossary' || url == '/resources/glossary/') {
    return '0.35';
  }
  if (activeNavEntry(url) == ActiveNavEntry.learn) return '0.8';
  return null;
}
