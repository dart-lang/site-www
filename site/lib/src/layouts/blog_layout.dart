// Copyright (c) 2026, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'package:collection/collection.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart' hide BlogLayout;
import 'package:site_shared/blog.dart';
import 'package:site_shared/components/blog/blog_next_posts.dart';
import 'package:site_shared/components/blog/post_info.dart';
import 'package:site_shared/components/common/breadcrumbs.dart';
import 'package:site_shared/seo.dart';

import '../util.dart';
import 'dash_layout.dart';

/// The Jaspr Content layout to use for blog pages,
/// adding elements such as breadcrumbs.
class BlogLayout extends DashLayout {
  static const String _blogTitle = 'The Dart Blog';

  const BlogLayout();

  @override
  String get name => 'blog';

  @override
  String get defaultSidenav => 'blog';

  @override
  List<String> get additionalFontStylesheetUrls => const [
    'https://fonts.googleapis.com/css2?'
        'family=Roboto+Serif:ital,opsz,wght@'
        '0,8..72,400..700;1,8..72,400..700'
        '&display=swap',
  ];

  @override
  Iterable<Component> buildHead(Page page) {
    final isPost = page.url.startsWith('/blog/');
    if (isPost && page.data.page['titleBase'] == null) {
      page.apply(
        data: {
          'page': {'titleBase': _blogTitle},
        },
      );
    }
    return [
      ...super.buildHead(page),
      const link(
        rel: 'alternate',
        href: blogAtomFeedPath,
        attributes: {
          'type': blogAtomMimeType,
          'title': _blogTitle,
        },
      ),
    ];
  }

  @override
  Component buildBody(Page page, Component child) {
    final pageData = page.data.page;
    final pageTitle = pageData['title'] as String? ?? 'Untitled';
    final categories = page.blogCategories;
    final categorySlug = pageData['category'] as String?;
    final pageCategory =
        categories.firstWhereOrNull((c) => c.slug == categorySlug) ??
        categories.firstWhereOrNull((c) => c.slug == 'other') ??
        categories.last;

    final isPost = page.url.startsWith('/blog/');
    final shouldIndex =
        !isNoIndexFlag(pageData['noindex']) && pageData['sitemap'] != false;

    return super.buildBody(
      page,
      .fragment([
        const Document.body(attributes: {'data-toc': 'false'}),
        div(classes: 'after-leading-content', [
          article(
            attributes: {
              if (shouldIndex) ...{
                'data-pagefind-body': '',
                'data-pagefind-filter': 'section:Blog',
                'data-pagefind-weight': isPost ? '0.7' : '0.25',
              } else
                'data-pagefind-ignore': 'all',
            },
            [
              div(classes: 'content ${isPost ? 'post-content' : ''}', [
                if (shouldIndex) ...[
                  span(
                    classes: 'site-search-sr-only',
                    attributes: const {'data-pagefind-meta': 'title'},
                    [.text(pageTitle)],
                  ),
                  const span(
                    classes: 'site-search-sr-only',
                    attributes: {'data-pagefind-filter': 'site:Dart Blog'},
                    [],
                  ),
                ],
                div(id: 'site-content-title', [
                  if (isPost)
                    PageBreadcrumbs(
                      crumbs: [
                        const BreadcrumbItem(
                          title: _blogTitle,
                          url: '/blog',
                        ),
                        if (pageCategory.slug != 'other')
                          BreadcrumbItem(
                            title: pageCategory.label,
                            url: '/blog?category=${pageCategory.slug}',
                          ),
                        BreadcrumbItem(
                          title: pageTitle.split(':').first,
                          url: page.url,
                        ),
                      ],
                    ),
                  h1(id: 'document-title', [
                    if (pageData['underscore_breaker_titles'] == true)
                      ...splitByUnderscore(pageTitle)
                    else
                      .text(pageTitle),
                  ]),
                  if (pageData['description'] != null)
                    p(classes: 'blog-subtitle', [
                      .text(pageData['description'] as String),
                    ]),
                ]),
                if (isPost)
                  div(
                    attributes: const {'data-pagefind-ignore': 'all'},
                    [
                      PostInfo(
                        post: Post(pageData),
                        url: page.url,
                      ),
                    ],
                  ),
                child,
                if (isPost)
                  div(
                    attributes: const {'data-pagefind-ignore': 'all'},
                    [
                      BlogNextPosts(
                        currentPage: page,
                        category: pageCategory,
                      ),
                    ],
                  ),
              ]),
            ],
          ),
        ]),
      ]),
    );
  }
}
