import 'package:flutter/foundation.dart';
import 'package:logarte/logarte.dart';

final Logarte logarte = Logarte(
  // Protect with password
  password: '65340389',

  // Skip password in debug mode
  ignorePassword: kDebugMode,

  // Share network request
  onShare: (String content) {},

  // Export all logs
  onExport: (String allLogs) {
    // Share.share(allLogs);
  },

  // To have logs in IDE's debug console (default is false)
  disableDebugConsoleLogs: true,

  // Add shortcut actions (optional)
  onRocketLongPressed: (context) {
    // e.g: toggle theme mode
  },
  onRocketDoubleTapped: (context) {
    // e.g: change language
  },
);
