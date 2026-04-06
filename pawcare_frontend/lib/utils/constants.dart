import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class AppConstants {
  /// Automatically resolves the correct backend base URL based on platform.
  ///
  /// - Web (Chrome):        http://localhost:5000
  /// - Windows Desktop:     http://localhost:5000
  /// - Android Emulator:    http://10.0.2.2:5000
  /// - iOS Simulator:       http://localhost:5000
  /// - Physical Device:     http://localhost:5000 (change to your PC's IP)
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:5000';
    }

    if (Platform.isAndroid) {
      // Android emulator uses 10.0.2.2 to reach host machine's localhost
      return 'http://10.0.2.2:5000';
    }

    // iOS simulator, Windows, macOS, Linux all use localhost
    return 'http://localhost:5000';
  }

  // App metadata
  static const String appName = 'PawCare AI';
  static const String appVersion = '1.0.0';
  static const String appTagline = 'Pet Daycare Management System';
}
