import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum InAppNotificationKind { booked, cancelled }

/// Lightweight row for “tomorrow” reminders (optional helper for UI).
class TomorrowReminderView {
  final String eventTitle;
  final int eventId;

  const TomorrowReminderView({
    required this.eventTitle,
    required this.eventId,
  });
}

class StoredInAppNotification {
  final InAppNotificationKind kind;
  final String eventTitle;
  final DateTime at;
  final int? eventId;

  const StoredInAppNotification({
    required this.kind,
    required this.eventTitle,
    required this.at,
    this.eventId,
  });
}

class InAppNotificationService {
  static String _key(String uid) => 'in_app_notifications_$uid';

  static Future<void> recordBooked(
    String uid,
    String eventTitle,
    int eventId,
  ) async {
    await _append(uid, {
      'kind': 'booked',
      'eventTitle': eventTitle,
      'eventId': eventId,
      'at': DateTime.now().toIso8601String(),
    });
  }

  static Future<void> recordCancelled(
    String uid,
    String eventTitle,
    int eventId,
  ) async {
    await _append(uid, {
      'kind': 'cancelled',
      'eventTitle': eventTitle,
      'eventId': eventId,
      'at': DateTime.now().toIso8601String(),
    });
  }

  static Future<void> _append(String uid, Map<String, dynamic> row) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _key(uid);
    final list = prefs.getStringList(key) ?? [];
    list.add(jsonEncode(row));
    while (list.length > 200) {
      list.removeAt(0);
    }
    await prefs.setStringList(key, list);
  }

  static Future<List<StoredInAppNotification>> loadHistory(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key(uid)) ?? [];
    final out = <StoredInAppNotification>[];
    for (final s in raw) {
      try {
        final m = jsonDecode(s) as Map<String, dynamic>;
        final kindStr = m['kind'] as String?;
        final kind = kindStr == 'cancelled'
            ? InAppNotificationKind.cancelled
            : InAppNotificationKind.booked;
        final eventTitle = m['eventTitle'] as String? ?? '';
        final at = DateTime.parse(m['at'] as String);
        final eventId = (m['eventId'] as num?)?.toInt();
        out.add(
          StoredInAppNotification(
            kind: kind,
            eventTitle: eventTitle,
            at: at,
            eventId: eventId,
          ),
        );
      } catch (_) {}
    }
    out.sort((a, b) => b.at.compareTo(a.at));
    return out;
  }

  static Future<void> clearForUser(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(uid));
  }
}
