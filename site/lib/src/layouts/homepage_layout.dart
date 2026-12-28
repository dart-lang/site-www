// Copyright (c) 2025, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/seo.dart';

import 'dash_layout.dart';

/// The Jaspr Content layout to use on the homepage of the site,
/// with various elements not added, such as a TOC.
class HomepageLayout extends DashLayout {
  const HomepageLayout();

  @override
  String get name => 'homepage';

  @override
  List<String> get defaultBodyClasses => ['sidenav-hidden', 'no-toc'];

  @override
  ({Set<String> prerender, Set<String> prefetch}) speculationUrls(Page page) =>
      (
        prerender: const {},
        // Prefetch pages commonly navigated to from the homepage,
        // mostly entries from the top navigation menu.
        prefetch: const {
          '/overview',
          '/docs',
          '/learn',
          '/get-dart',
        },
      );

  @override
  Component buildBody(Page page, Component child) {
    final pageData = page.data.page;
    final pageTitle = (pageData['title'] as String?)?.trim() ?? 'Dart';
    final shouldIndex =
        !isNoIndexFlag(pageData['noindex']) && pageData['sitemap'] != false;

    return super.buildBody(
      page,
      Component.fragment([
        ?buildBanner(page),
        div(
          styles: const Styles(display: Display.contents),
          attributes: {
            if (shouldIndex) ...{
              'data-pagefind-body': '',
              'data-pagefind-filter': 'section:Docs',
            } else
              'data-pagefind-ignore': 'all',
          },
          [
            if (shouldIndex) ...[
              span(
                classes: 'site-search-sr-only',
                attributes: const {'data-pagefind-meta': 'title'},
                [.text(pageTitle)],
              ),
              const span(
                classes: 'site-search-sr-only',
                attributes: {'data-pagefind-filter': 'site:Dart Docs'},
                [],
              ),
            ],
            child,
          ],
        ),
      ]),
    );
  }
}
