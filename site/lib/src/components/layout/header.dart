// Copyright (c) 2025, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:site_shared/components/common/icon.dart';
import 'package:site_shared/components/layout/menu_toggle.dart';
import 'package:site_shared/components/layout/site_switcher.dart';
import 'package:site_shared/components/layout/theme_switcher.dart';
import 'package:site_shared/material_symbols.dart';

import '../../util.dart';
import '../../utils/active_nav.dart';

/// The site-wide top navigation bar.
class DashHeader extends StatelessComponent {
  const DashHeader({super.key});

  @override
  Component build(BuildContext context) {
    final pageUrlPath = context.page.url;
    final layout = context.page.data.page['layout'];
    final activeEntry = activeNavEntry(pageUrlPath);

    final isBlog = activeEntry == ActiveNavEntry.blog;
    final classes = [
      if (!isBlog) 'always-dark-mode',
      if (isBlog) 'variant-gray',
    ].toClasses;

    return header(id: 'site-header', classes: classes, [
      nav(classes: 'navbar', [
        span(id: 'site-primary-logo', classes: 'site-wordmark', [
          const a(
            href: '/',
            attributes: {
              'aria-label': 'Go to the Dart homepage',
              'title': 'Go to the Dart homepage',
            },
            [
              img(
                src: '/assets/img/logo/dart-192.svg',
                alt: 'Dart logo',
                width: 192,
                height: 192,
              ),
              span(
                classes: 'name',
                attributes: {'translate': 'no'},
                [.text('Dart')],
              ),
            ],
          ),
          ?switch (activeEntry) {
            ActiveNavEntry.docs => const a(
              href: '/docs',
              classes: 'subtype',
              attributes: {'translate': 'no'},
              [.text('Docs')],
            ),
            ActiveNavEntry.blog => const a(
              href: '/blog',
              classes: 'subtype',
              attributes: {'translate': 'no'},
              [.text('Blog')],
            ),
            ActiveNavEntry.learn => const a(
              href: '/learn',
              classes: 'subtype',
              attributes: {'translate': 'no'},
              [.text('Learn')],
            ),
            _ => null,
          },
        ]),
        ul(classes: 'nav-items', [
          li([
            a(
              href: '/overview',
              classes: [
                'nav-link',
                if (activeEntry == ActiveNavEntry.overview) 'active',
              ].toClasses,
              [const .text('Overview')],
            ),
          ]),
          li([
            a(
              href: '/docs',
              classes: [
                'nav-link',
                if (activeEntry == ActiveNavEntry.docs) 'active',
              ].toClasses,
              [
                const span([.text('Docs')]),
              ],
            ),
          ]),
          li([
            a(
              href: '/blog',
              classes: [
                'nav-link',
                if (activeEntry == ActiveNavEntry.blog) 'active',
              ].toClasses,
              [
                const span([.text('Blog')]),
              ],
            ),
          ]),
          li([
            a(
              href: '/community',
              classes: [
                'nav-link',
                if (activeEntry == ActiveNavEntry.community) 'active',
              ].toClasses,
              [const .text('Community')],
            ),
          ]),
          li([
            a(
              href: '/learn',
              classes: [
                'nav-link',
                if (activeEntry == ActiveNavEntry.learn) 'active',
              ].toClasses,
              [const .text('Learn')],
            ),
          ]),
          const li([
            a(
              href: '/#try-dart',
              classes: 'nav-link',
              [
                .text('Try Dart'),
              ],
            ),
          ]),
          li([
            a(
              href: '/get-dart',
              classes: [
                'nav-link',
                if (activeEntry == ActiveNavEntry.getDart) 'active',
              ].toClasses,
              [const .text('Get Dart')],
            ),
          ]),
        ]),

        div(
          classes: 'navbar-contents',
          [
            const form(
              action: '/search/',
              id: 'header-search',
              [
                Icon(MaterialSymbols.search),
                input(
                  classes: 'search-field',
                  type: InputType.search,
                  name: 'q',
                  id: 'q',
                  attributes: {
                    'autocomplete': 'off',
                    'placeholder': 'Search',
                    'aria-label': 'Search',
                  },
                ),
              ],
            ),
            const a(
              id: 'fallback-search-button',
              classes: 'icon-button',
              href: '/search',
              attributes: {
                'aria-label': 'Navigate to the dart.dev search page.',
                'title': 'Navigate to the dart.dev search page.',
              },
              [
                Icon(MaterialSymbols.search),
              ],
            ),

            if (layout != 'homepage') const ThemeSwitcher(),
            const SiteSwitcher(isFlutter: false),
            const MenuToggle(),
          ],
        ),
      ]),
    ]);
  }
}
