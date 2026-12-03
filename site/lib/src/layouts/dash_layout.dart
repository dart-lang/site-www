// Copyright (c) 2025, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:convert';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/components/layout/banner.dart';
import 'package:site_shared/material_symbols.dart';
import 'package:site_shared/navigation.dart';
import 'package:site_shared/server_util.dart';

import '../components/layout/footer.dart';
import '../components/layout/header.dart';
import '../pages/markdown.dart';
import '../util.dart';
import '../utils/active_nav.dart';

/// The base Jaspr Content layout for wrapping site content.
abstract class DashLayout extends PageLayoutBase {
  const DashLayout();

  @override
  String get name;

  List<String> get defaultBodyClasses => [];

  String get defaultSidenav => 'default';

  /// Font stylesheets this layout needs in addition to the shared site fonts.
  List<String> get additionalFontStylesheetUrls => const [];

  /// Returns page-specific URLs to eagerly speculate on, in addition to
  /// the document-level rules that match all internal links.
  ///
  /// Override in subclasses to provide page-specific URLs for
  /// eager prerendering and prefetching.
  ({Set<String> prerender, Set<String> prefetch}) speculationUrls(Page page) =>
      const (prerender: {}, prefetch: {});

  @override
  @mustCallSuper
  // ignore: must_call_super
  Iterable<Component> buildHead(Page page) {
    final pageData = page.data.page;
    final siteData = page.data.site;
    final siteUrl = siteData['url'];
    if (siteUrl is! String) {
      throw Exception('Site URL not configured in site data.');
    }
    final siteBaseUrl = Uri.parse(siteUrl);

    final pageTitle = (pageData['title'] ?? siteData['title']) as String;
    final pageDescription = pageData['description'] as String?;
    final pageImage = pageData['image'] as String?;
    final socialImage = pageData['socialImage'] as String? ?? pageImage;

    final titleBase = pageData['titleBase'] ?? siteData['titleBase'];
    final windowTitle = titleBase != null
        ? '$pageTitle | $titleBase'
        : pageTitle;

    final noIndexValue = pageData['noindex'];
    final noIndex = noIndexValue == true || noIndexValue == 'true';
    final pageUrl = _absoluteUrl(siteBaseUrl, page.url);
    final canonicalUrl = switch (pageData['canonical']) {
      false || 'false' => null,
      final String url when url.trim().isNotEmpty => _absoluteUrl(
        siteBaseUrl,
        url.trim(),
      ),
      _ => noIndex ? null : pageUrl,
    };
    final socialPageUrl = canonicalUrl ?? pageUrl;
    final socialImageUrl = _absoluteUrl(
      siteBaseUrl,
      socialImage ?? '/assets/img/logo/dart-logo-for-shares.png',
    );

    return [
      Component.element(tag: 'title', children: [Component.text(windowTitle)]),
      meta(name: 'description', content: pageDescription),

      if (noIndex) const meta(name: 'robots', content: 'noindex'),
      if (canonicalUrl case final canonicalUrl?)
        link(rel: 'canonical', href: canonicalUrl),
      if (canonicalMarkdownOutput.routeForPage(page) case final markdownRoute?)
        link(
          rel: 'alternate',
          type: 'text/markdown',
          href: markdownRoute,
          attributes: const {'title': 'Markdown'},
        ),
      if (pageData['alternateJson'] case final String alternateJson
          when alternateJson.trim().isNotEmpty)
        link(
          rel: 'alternate',
          type: 'application/json',
          href: alternateJson.trim(),
          attributes: const {'title': 'JSON'},
        ),
      if (pageData['redirectTo'] case final String redirectTo
          when redirectTo.isNotEmpty)
        RawText('<script>window.location.replace("$redirectTo");</script>'),
      const link(
        rel: 'icon',
        href: '/assets/img/logo/dart-64.png',
        attributes: {'sizes': '64x64'},
      ),
      const link(
        rel: 'apple-touch-icon',
        href: '/assets/img/touch-icon-iphone.png',
      ),
      const link(
        rel: 'apple-touch-icon',
        href: '/assets/img/touch-icon-ipad.png',
        attributes: {'sizes': '152x152'},
      ),
      const link(
        rel: 'apple-touch-icon',
        href: '/assets/img/touch-icon-iphone-retina.png',
        attributes: {'sizes': '180x180'},
      ),
      const link(
        rel: 'apple-touch-icon',
        href: '/assets/img/touch-icon-ipad-retina.png',
        attributes: {'sizes': '167x167'},
      ),
      const link(
        rel: 'describedby',
        type: 'text/plain',
        href: '/llms.txt',
      ),

      meta(
        name: 'twitter:card',
        content: socialImage != null ? 'summary_large_image' : 'summary',
      ),
      const meta(name: 'twitter:site', content: '@dart_lang'),
      meta(name: 'twitter:title', content: pageTitle),
      if (pageDescription case final String desc)
        meta(name: 'twitter:description', content: desc),
      if (socialImage != null)
        meta(name: 'twitter:image', content: socialImageUrl),

      meta(attributes: {'property': 'og:title', 'content': pageTitle}),
      if (pageDescription case final String desc)
        meta(attributes: {'property': 'og:description', 'content': desc}),
      meta(
        attributes: {
          'property': 'og:url',
          'content': socialPageUrl,
        },
      ),
      meta(
        attributes: {
          'property': 'og:image',
          'content': socialImageUrl,
        },
      ),

      // Preload font and other script sources.
      const link(rel: 'preconnect', href: 'https://fonts.googleapis.com'),
      const link(
        rel: 'preconnect',
        href: 'https://fonts.gstatic.com',
        attributes: {'crossorigin': ''},
      ),
      const link(rel: 'preconnect', href: 'https://www.gstatic.com'),

      // Set up site fonts and icons.
      const link(
        rel: 'stylesheet',
        href:
            'https://fonts.googleapis.com/css2?'
            'family=Google+Sans+Flex:opsz,wght@6..72,400..700'
            '&family=Google+Sans+Code:ital,wght@0,400..700;1,400..700'
            '&display=swap',
      ),
      for (final url in additionalFontStylesheetUrls)
        link(rel: 'stylesheet', href: url),

      // Load the managed cookie banner styles before our theme overrides.
      const link(
        rel: 'stylesheet',
        href:
            'https://www.gstatic.com/glue/cookienotificationbar/'
            'cookienotificationbar.min.css',
      ),
      link(
        rel: 'stylesheet',
        href: cacheBustedBuildAssetUrl('/assets/css/main.css'),
      ),
      // The upstream cookie script manages
      // regional visibility and dismissal persistence.
      const script(
        src:
            'https://www.gstatic.com/glue/cookienotificationbar/'
            'cookienotificationbar.min.js',
        attributes: {
          'defer': '',
          'data-glue-cookie-notification-bar-category': '2B',
          'data-glue-cookie-notification-bar-site-id': 'dart.dev',
        },
      ),

      if (pageData['js'] case final List<Object?> jsList)
        for (final js in jsList)
          if (js case {'url': final String jsUrl, 'defer': final Object? defer})
            script(
              src: jsUrl,
              attributes: {if (defer == 'true' || defer == true) 'defer': ''},
            ),
      const script(
        src: 'https://cdn.jsdelivr.net/npm/@justinribeiro/lite-youtube@1.8.2/lite-youtube.js',
        attributes: {
          'type': 'module',
          'integrity': 'sha256-Jy0j0fUMJ2T3WxSEs2WjHLrS+3DlO7S9DItQtP55FII=',
          'crossorigin': 'anonymous',
          'referrerpolicy': 'no-referrer',
        },
      ),

      // Set up tag manager and analytics.
      const RawText('''
<script>
  window.dataLayer = window.dataLayer || [];
</script>
<script>(function(w,d,s,l,i){w[l]=w[l]||[];w[l].push({'gtm.start':
new Date().getTime(),event:'gtm.js'});var f=d.getElementsByTagName(s)[0],
j=d.createElement(s),dl=l!='dataLayer'?'&l='+l:'';j.async=true;j.src=
'https://www.googletagmanager.com/gtm.js?id='+i+dl;f.parentNode.insertBefore(j,f);
})(window,document,'script','dataLayer','GTM-5VSZM5J');</script>
'''),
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
      // Add speculation rules and prefetch fallback links for
      // URLs provided by subclass overrides of speculationUrls.
      ..._buildSpeculationRulesHead(page),
    ];
  }

  @override
  Component buildBody(Page page, Component child) {
    final pageData = page.data.page;
    final bodyClass = pageData['bodyClass'] as String?;
    final pageUrl = page.url.startsWith('/') ? page.url : '/${page.url}';

    final sidenav = page.data['sidenav'] as Map<String, Object?>?;
    final pageSidenavKey = pageData['sidenav'] as String? ?? defaultSidenav;
    final sideNavEntries = navEntriesFromData(
      sidenav?[pageSidenavKey] as List<Object?>?,
    );

    final obsolete = pageData['obsolete'] == true;
    final activeEntry = activeNavEntry(page.url);

    return Component.fragment(
      [
        const Document.html(
          attributes: {
            'lang': 'en',
            'dir': 'ltr',
          },
        ),
        Document.body(
          attributes: {
            'class': [?bodyClass, ...defaultBodyClasses].toClasses,
          },
        ),
        // The theme setting logic should remain before other scripts to
        // avoid a flash of the initial theme on load.
        const RawText('''
<script>
const prefersDarkMode = window.matchMedia('(prefers-color-scheme: dark)');

const storedTheme = window.localStorage.getItem('theme') ?? 'light-mode';
if (storedTheme === 'auto-mode') {
  document.body.classList.add(
      'auto-mode',
      prefersDarkMode.matches ? 'dark-mode' : 'light-mode',
  );
} else {
  document.body.classList.add(storedTheme);
}
</script>
      '''),
        const RawText('''
<noscript><iframe src="https://www.googletagmanager.com/ns.html?id=GTM-5VSZM5J" height="0" width="0" style="display:none;visibility:hidden"></iframe></noscript>
'''),
        const a(
          id: 'skip-to-main',
          classes: 'filled-button',
          href: '#site-content-title',
          attributes: {'tabindex': '1'},
          [.text('Skip to main content')],
        ),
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
              rootParentId: 'docs',
              wrapInNav: false,
              navListClasses: 'nav',
              emptyClass: true,
              showTopDivider: true,
              expanderIcon: MaterialSymbols.expand_more,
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
      ],
    );
  }

  Component? buildBanner(Page page) {
    final showBanner =
        (page.data.page['showBanner'] as bool?) ??
        (page.data.site['showBanner'] as bool?) ??
        false;
    if (showBanner) {
      if (page.data['banner'] case final Map<String, Object?> bannerData) {
        return DashBanner(BannerContent.fromMap(bannerData));
      }
    }

    return null;
  }

  /// Builds the speculation rules `<script>` and `<link rel="prefetch">`
  /// fallback tags for the given [page].
  ///
  /// Includes page-specific list rules from [speculationUrls] and
  /// document rules that prefetch internal links on hover (`moderate`)
  /// and prerender them on click (`conservative`).
  ///
  /// Add the `no-prerender` class to a link to
  /// exclude it from document-level prerendering.
  List<Component> _buildSpeculationRulesHead(Page page) {
    final (:prerender, :prefetch) = speculationUrls(page);

    // Exclude prerendered URLs from the prefetch list since
    // prerendering is a superset of prefetching.
    final prefetchOnly = prefetch.difference(prerender);

    // Document rules to match same-origin links across the page.
    const internalLink = {'href_matches': '/*'};
    const notNoPrerender = {
      'not': {'selector_matches': '.no-prerender'},
    };

    final rules = jsonEncode({
      'prefetch': [
        // Prefetch internal links on hover.
        {
          'where': internalLink,
          'eagerness': 'moderate',
        },
        // Prefetch specific URLs from the page eagerly.
        if (prefetchOnly.isNotEmpty)
          {
            'urls': [...prefetchOnly],
          },
      ],
      'prerender': [
        // Prerender internal links on click,
        // unless the link has the 'no-prerender' class.
        {
          'where': {
            'and': [internalLink, notNoPrerender],
          },
          'eagerness': 'conservative',
        },
        // Prerender specific URLs from the page eagerly.
        if (prerender.isNotEmpty)
          {
            'urls': [...prerender],
            'eagerness': 'eager',
          },
      ],
    });

    return [
      RawText('<script type="speculationrules">$rules</script>'),
      // Fall back to prefetch link tags for browsers without
      // Speculation Rules API support.
      for (final url in {...prerender, ...prefetch})
        link(rel: 'prefetch', href: url),
    ];
  }
}

/// Resolves [url] against [siteBaseUrl] to produce an absolute URL.
///
/// If [url] already has a scheme, it's returned unchanged.
String _absoluteUrl(Uri siteBaseUrl, String url) =>
    Uri.parse(url).hasScheme ? url : siteBaseUrl.resolve(url).toString();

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
