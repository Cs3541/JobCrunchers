import 'package:flutter/services.dart';

class InterviewAlarms {
  static const channel = MethodChannel('job_crunchers/alarms');

  static Future<Map<String, int>> read(String id) async =>
      await channel.invokeMapMethod<String, int>(
        'read',
        {'id': id},
      ) ??
      {};

  static Future<void> save({
    required String id,
    required String label,
    DateTime? interview,
    DateTime? practice,
  }) => channel.invokeMethod<void>('save', {
    'id': id,
    'label': label,
    'interview': interview?.millisecondsSinceEpoch,
    'practice': practice?.millisecondsSinceEpoch,
  });

  static Future<void> settings(String type) =>
      channel.invokeMethod<void>('settings', {'type': type});

  static Future<void> cancel({String? id}) async {
    try {
      if (id == null) {
        await channel.invokeMethod<void>('clearAll');
      } else {
        await channel.invokeMethod<void>('clear', {'id': id});
      }
    } on MissingPluginException {
      // Other platforms don't schedule Android reminders.
    }
  }
}