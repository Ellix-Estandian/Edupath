import 'dart:io';

import 'package:flutter/services.dart';

/// Enables Android's FLAG_SECURE only while an assessment is open.
/// iOS and web do not expose a reliable app-level screenshot block.
class SecureAssessmentService {
  static const _channel = MethodChannel('modsty/secure_screen');

  static Future<void> enable() async {
    if (Platform.isAndroid) await _channel.invokeMethod<void>('enable');
  }

  static Future<void> disable() async {
    if (Platform.isAndroid) await _channel.invokeMethod<void>('disable');
  }
}
