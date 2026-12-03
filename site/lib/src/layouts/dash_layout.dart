// Copyright (c) 2025, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/layouts.dart' as shared;
import 'package:site_shared/material_symbols.dart';
import 'package:site_shared/navigation.dart';

import '../components/layout/footer.dart';
import '../components/layout/header.dart';
import '../pages/markdown.dart';
import '../util.dart';
import '../utils/active_nav.dart';

/// The base Jaspr Content layout for wrapping `dart.dev` site content.
abstract class DashLayout extends shared.DashLayout {
  const DashLayout();

  String get defaultSidenav => 'default';

  /// Font stylesheets this layout needs in addition to the shared site fonts.
  List<String> get additionalFontStylesheetUrls => const [];

  @override
  String get siteHost => 'dart.dev';

  @override
  bool get includeGtmNoscript => true;

  @override
  String get iconUrl => '/assets/img/logo/dart-64.png';

  @override
  String get iconUrlApple => '/assets/img/touch-icon-iphone.png';

  @override
  String get iconUrlApple152 => '/assets/img/touch-icon-ipad.png';

  @override
  String get iconUrlApple180 => '/assets/img/touch-icon-iphone-retina.png';

  @override
  String get iconUrlApple167 => '/assets/img/touch-icon-ipad-retina.png';

  @override
  String get twitterSiteTag => '@dart_lang';

  @override
  String get twitterDefaultImageUrl =>
      '/assets/img/logo/dart-logo-for-shares.png';

  @override
  String get tagManagerId => 'GTM-5VSZM5J';

  @override
  String get cookieNotificationCategory => '2B';

  @override
  bool get omitDefaultTwitterImage => true;

  @override
  List<String> get fontUrls => [
    ...super.fontUrls,
    ...additionalFontStylesheetUrls,
  ];

  @override
  Iterable<Component> buildExtraHead(Page page) => [
    const link(rel: 'describedby', type: 'text/plain', href: '/llms.txt'),
    if (canonicalMarkdownOutput.routeForPage(page) case final markdownRoute?)
      link(
        rel: 'alternate',
        type: 'text/markdown',
        href: markdownRoute,
        attributes: const {'title': 'Markdown'},
      ),
    const RawText('''
<script>
(function(i,s,o,g,r,a,m){i['GoogleAnalyticsObject']=r;i[r]=i[r]||function(){
(i[r].q=i[r].q||[]).push(arguments)},i[r].l=1*new Date();a=s.createElement(o),
m=s.getElementsByTagName(o)[0];a.async=1;a.src=g;m.parentNode.insertBefore(a,m)
})(window,document,'script','//www.google-analytics.com/analytics.js','ga');

ga('create', 'UA-26406144-4', 'auto');
ga('send', 'pageview');
</script>
'''),
  ];

  @override
  Component buildBody(Page page, Component child) {
    final pageData = page.data.page;
    final pageUrl = page.url.startsWith('/') ? page.url : '/${page.url}';

    final sidenav = page.data['sidenav'] as Map<String, Object?>?;
    final pageSidenavKey = pageData['sidenav'] as String? ?? defaultSidenav;
    final sideNavEntries = navEntriesFromData(
      sidenav?[pageSidenavKey] as List<Object?>?,
    );

    final obsolete = pageData['obsolete'] == true;
    final activeEntry = activeNavEntry(page.url);

    return .fragment([
      const DashHeader(),
      div(id: 'site-below-header', [
        div(id: 'site-main-row', [
          DashSideNav(
            navEntries: sideNavEntries,
            currentPageUrl: pageUrl,
            leading: _mobileSearchForm,
            topNavItems: [
              SideNavTopItem(
                href: '/overview',
                label: 'Overview',
                icon: MaterialSymbols.asterisk,
                active: activeEntry == ActiveNavEntry.overview,
              ),
              SideNavTopItem(
                href: '/docs',
                label: 'Docs',
                icon: MaterialSymbols.docs,
                active: activeEntry == ActiveNavEntry.docs,
              ),
              SideNavTopItem(
                href: '/blog',
                label: 'Blog',
                icon: MaterialSymbols.newsmode,
                active: activeEntry == ActiveNavEntry.blog,
              ),
              SideNavTopItem(
                href: '/community',
                label: 'Community',
                icon: MaterialSymbols.public,
                active: activeEntry == ActiveNavEntry.community,
              ),
              SideNavTopItem(
                href: '/learn',
                label: 'Learn Dart',
                icon: MaterialSymbols.play_lesson,
                active: activeEntry == ActiveNavEntry.learn,
              ),
              SideNavTopItem(
                href: '/get-dart',
                label: 'Get Dart',
                icon: MaterialSymbols.download,
                active: activeEntry == ActiveNavEntry.getDart,
              ),
            ],
          ),
          main_(
            id: 'page-content',
            classes: [
              if (pageData['focusedLayout'] == true) 'focused',
            ].toClasses,
            [child],
          ),
          if (obsolete)
            const div(id: 'obsolete-banner', [
              div(classes: 'text-center', [
                .text('Some content on this page might be out of date.'),
              ]),
            ]),
        ]),
        const DashFooter(),
      ]),
    ]);
  }
}

const Component _mobileSearchForm = form(
  action: '/search/',
  classes: 'site-header-search form-inline',
  [
    input(
      classes: 'site-header-searchfield search-field',
      type: InputType.search,
      name: 'q',
      id: 'search-side',
      attributes: {
        'autocomplete': 'off',
        'placeholder': 'Search',
        'aria-label': 'Search',
      },
    ),
  ],
);
