import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../config/app_config.dart';
import 'firebase_service.dart';

/// Writes one feedback document to the Firestore `feedback` collection:
/// email, message, timestamp, appVersion, platform, language.
class FeedbackService {
  FeedbackService._();

  static Future<bool> send({
    required String message,
    required String email,
    required String language,
  }) async {
    final text = message.trim();
    if (text.isEmpty || !FirebaseService.ready) return false;
    try {
      final info = await PackageInfo.fromPlatform();
      await FirebaseFirestore.instance
          .collection(AppConfig.feedbackCollection)
          .add({
            'email': email.trim(),
            'message': text,
            'timestamp': FieldValue.serverTimestamp(),
            'appVersion': info.version,
            'package': AppConfig.packageName,
            'platform': Platform.isIOS ? 'ios' : 'android',
            'language': language,
          })
          .timeout(const Duration(seconds: 15));
      return true;
    } catch (e) {
      debugPrint('Feedback: $e');
      return false;
    }
  }
}
