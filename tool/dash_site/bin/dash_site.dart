// Copyright (c) 2024, the Dart project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:io';

import 'package:dash_site/dash_site.dart';
import 'package:dash_site_core/dash_site_core.dart';

Future<void> main(List<String> args) async {
  exit(
    await runDashSite(
      dartDevDashSiteConfig,
      args,
      extraCommands: dartDevExtraCommands,
    ),
  );
}
