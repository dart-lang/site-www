// Copyright (c) 2026, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:convert';

import 'package:dart_dev_site/src/archive/dart_downloads.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  DartDownloads downloadsWithMetadata(Map<String, String> metadata) {
    final client = MockClient((request) async {
      expect(
        request.url.pathSegments.last,
        'channels/stable/release/latest/VERSION',
      );
      if (request.url.queryParameters['alt'] == 'media') {
        return http.Response(
          jsonEncode({
            'date': '2026-12-01',
            'version': '3.14.2',
            'revision': '0123456789abcdef0123456789abcdef01234567',
          }),
          200,
        );
      }
      return http.Response(jsonEncode(metadata), 200);
    });
    final downloads = DartDownloads(client: client);
    addTearDown(downloads.close);
    return downloads;
  }

  test('fetchVersion converts the storage creation time to UTC', () async {
    final downloads = downloadsWithMetadata({
      'timeCreated': '2026-12-02T04:05:06.789Z',
    });

    final release = await downloads.fetchVersion('stable', 'latest');

    expect(release.version.toString(), '3.14.2');
    expect(release.creationTime, DateTime.utc(2026, 12, 2, 4, 5, 6, 789));
  });

  test('fetchVersion leaves a missing creation time unset', () async {
    final downloads = downloadsWithMetadata({});

    final release = await downloads.fetchVersion('stable', 'latest');

    expect(release.creationTime, isNull);
  });
}
