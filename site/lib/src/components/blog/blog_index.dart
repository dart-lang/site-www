// Copyright (c) 2026, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'package:collection/collection.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';

import 'package:site_shared/components/common/icon.dart';
import 'package:site_shared/material_symbols.dart';

import '../../models/blog.dart';
import '../../pages/atom_feed.dart';
import 'blog_card.dart';
import 'client/blog_categories.dart';

extension PostIndex on BuildContext {
  List<({String url, Post post})> get blogPosts {
    final posts = <({String url, Post post})>[
      for (final page in pages)
        if (page.url.startsWith('/blog/'))
          if (Post.tryParse(page.data.page) case final post?)
            (url: page.url, post: post),
    ];

    return posts
        .sortedBy((entry) => entry.post.dateObject)
        .reversed
        .toList(growable: false);
  }
}

class BlogIndex extends StatelessComponent {
  const BlogIndex({super.key});

  @override
  Component build(BuildContext context) {
    final posts = context.blogPosts;

    return div(classes: 'blog-index', [
      const div(classes: 'blog-index-toolbar', [
        BlogCategories(),
        a(
          href: blogAtomFeedPath,
          classes: 'blog-feed-link',
          attributes: {
            'type': blogAtomMimeType,
            'title': blogAtomSubscribeTitle,
          },
          [
            Icon(MaterialSymbols.rss_feed),
            span(classes: 'blog-feed-link-label', [.text('Subscribe')]),
          ],
        ),
      ]),
      div(
        id: 'blog-container',
        classes: 'blog-posts-grid',
        attributes: {'data-selected': 'all'},
        [
          for (var i = 0; i < posts.length; i++)
            BlogCard(
              post: posts[i].post,
              url: posts[i].url,
              priority: switch (i) {
                0 => BlogCardPriority.featured,
                < 5 => BlogCardPriority.high,
                _ => BlogCardPriority.normal,
              },
              className: i == 0
                  ? 'layout-featured'
                  : (i < 5 ? 'layout-grid' : 'layout-list'),
            ),
        ],
      ),
    ]);
  }
}
