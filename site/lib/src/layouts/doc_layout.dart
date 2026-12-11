// Copyright (c) 2025, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';

import '../components/common/page_header.dart';
import '../components/common/prev_next.dart';
import '../components/layout/toc.dart';
import '../components/layout/trailing_content.dart';
import '../models/on_this_page_model.dart';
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
      prerender: {?_urlFromPageInfo(pageData['next'])},
      prefetch: {?_urlFromPageInfo(pageData['prev'])},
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
                ),
                child,
                PrevNext(
                  previousPage: _pageInfoFromObject(pageData['prev']),
                  nextPage: _pageInfoFromObject(pageData['next']),
                ),
                const TrailingContent(),
              ]),
            ]),
          ]),
        ],
      ),
    );
  }
}

({String url, String title})? _pageInfoFromObject(Object? data) {
  if (data case {
    'path': final String pageUrl,
    'title': final String pageTitle,
  }) {
    return (url: pageUrl, title: pageTitle);
  }

  return null;
}

/// Extracts and returns the `path` value from a page info map,
/// or `null` if [data] is not a map or has no `path` entry.
String? _urlFromPageInfo(Object? data) {
  if (data case {'path': final String url}) {
    return url;
  }
  return null;
}
