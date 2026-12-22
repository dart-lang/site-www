// Copyright (c) 2025, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr/server.dart';

import 'package:site_shared/components/common/button.dart';
import 'package:site_shared/components/common/card.dart';
import 'package:site_shared/components/common/icon.dart';
import 'package:site_shared/components/common/static_copy_button.dart';
import 'package:site_shared/markdown.dart';
import 'package:site_shared/material_symbols.dart';

import '../components/pages/lint_filter_search_section.dart';
import '../models/lints.dart';
import '../util.dart';

class LintRuleIndex extends StatelessComponent {
  const LintRuleIndex([this.linterRules]);

  /// The list of linter rules to display. If `null`, the rules will be
  /// loaded from the `src/data/linter_rules.json` file.
  final List<LintDetails>? linterRules;

  @override
  Component build(BuildContext context) {
    final linterRules = this.linterRules ?? readAndLoadLints();
    return Component.fragment(
      [
        const LintFilterSearchSection(),
        section(
          classes: 'content-search-results',
          [
            div(
              id: 'lint-cards',
              classes: 'card-grid',
              [
                for (final lint in linterRules)
                  if (lint.state != 'internal') _LintRuleCard(lint: lint),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _LintRuleCard extends StatelessComponent {
  const _LintRuleCard({
    required this.lint,
  });

  final LintDetails lint;

  @override
  Component build(BuildContext context) {
    final lintId = lint.id.toLowerCase();

    final attributes = <String, String>{
      if (lint.state == 'stable' && !lint.sinceDartSdk.contains('wip'))
        'data-stable': 'true',
      if (lint.fixStatus == 'hasFix') 'data-has-fix': 'true',
      if (lint.lintSets.contains('core')) 'data-in-core': 'true',
      if (lint.lintSets.contains('recommended')) 'data-in-recommended': 'true',
      if (lint.lintSets.contains('flutter')) 'data-in-flutter': 'true',
    };

    return Card(
      id: lintId,
      outlined: true,
      attributes: attributes,
      header: [
        header(
          classes: 'card-title',
          [
            a(
              href: lintRuleUrl(lint.id),
              splitByUnderscore(lint.name),
            ),
          ],
        ),
      ],
      content: [
        // DashMarkdown can only render on the server, but this page is
        // built on the client in tests, so fall back to the raw text there.
        if (lint.description.isNotEmpty)
          if (kIsWeb)
            .text(lint.description)
          else
            DashMarkdown(content: lint.description),
      ],
      actions: CardActions(
        leading: _statusIcons,
        trailing: [
          Button(
            href: lintRuleUrl(lint.id),
            style: ButtonStyle.outlined,
            title: 'Learn more about this lint and when to enable it.',
            content: 'Learn more',
          ),
          StaticCopyButton(toCopy: lint.name, buttonText: 'Copy name'),
        ],
      ),
    );
  }

  List<Component> get _statusIcons => [
    ?switch (lint.state) {
      'removed' => const Icon(
        MaterialSymbols.error_filled,
        title: 'Lint has been removed.',
        classes: ['removed-lints'],
      ),
      'deprecated' => const Icon(
        MaterialSymbols.report_filled,
        title: 'Lint is deprecated.',
        classes: ['deprecated-lints'],
      ),
      'experimental' => const Icon(
        MaterialSymbols.science_filled,
        title: 'Lint is experimental.',
        classes: ['experimental-lints'],
      ),
      _ when lint.sinceDartSdk.contains('wip') => const Icon(
        MaterialSymbols.pending_filled,
        title: 'Lint is unreleased.',
        classes: ['wip-lints'],
      ),
      _ => null,
    },

    if (lint.fixStatus == 'hasFix')
      const Icon(
        MaterialSymbols.build_filled,
        title: 'Lint has a quick fix.',
        classes: ['has-fix'],
      ),

    if (lint.lintSets.contains('core'))
      const Icon(
        MaterialSymbols.circles_filled,
        title: 'Lint is included in the core lint set.',
      ),

    if (lint.lintSets.contains('recommended'))
      const Icon(
        MaterialSymbols.thumb_up_filled,
        title: 'Lint is included in the recommended lint set.',
      ),

    if (lint.lintSets.contains('flutter'))
      const Icon(
        MaterialSymbols.flutter,
        title: 'Lint is included in the Flutter lint set.',
      ),
  ];
}
