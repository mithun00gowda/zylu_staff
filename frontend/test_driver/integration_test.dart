import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Host-side driver: saves screenshots the on-device test sends back.
Future<void> main() => integrationDriver(
      onScreenshot: (name, bytes, [args]) async {
        final dir = Platform.environment['SHOTS_DIR'] ?? 'build/screenshots';
        final file = File('$dir/$name.png')..parent.createSync(recursive: true);
        file.writeAsBytesSync(bytes);
        return true;
      },
    );
