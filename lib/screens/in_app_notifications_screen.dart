import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/booking_service.dart';
import '../services/in_app_notification_service.dart';

/// In-app notification feed (Profile → Notifications). No OS notifications.
class InAppNotificationsScreen extends StatefulWidget {
  const InAppNotificationsScreen({super.key});

  @override
  State<InAppNotificationsScreen> createState() =>
      _InAppNotificationsScreenState();
}

class _InAppNotificationsScreenState extends State<InAppNotificationsScreen> {
  static const Color _accent = Color(0xFF6C63FF);

  List<TomorrowReminderView> _tomorrow = [];
  List<StoredInAppNotification> _history = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  Future<void> _load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      if (mounted) {
        setState(() {
          _tomorrow = [];
          _history = [];
          _loading = false;
        });
      }
      return;
    }

    setState(() => _loading = true);

    final bookings = await BookingService.getBookings(uid);
    final history = await InAppNotificationService.loadHistory(uid);

    final tomorrowDay =
        _dateOnly(DateTime.now()).add(const Duration(days: 1));

    final tomorrowRows = <TomorrowReminderView>[];
    for (final booking in bookings) {
      try {
        final eventDay = _dateOnly(DateTime.parse(booking.event.date));
        if (eventDay == tomorrowDay) {
          tomorrowRows.add(
            TomorrowReminderView(
              eventTitle: booking.event.title,
              eventId: booking.event.id,
            ),
          );
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _tomorrow = tomorrowRows;
      _history = history;
      _loading = false;
    });
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final empty = !_loading && _tomorrow.isEmpty && _history.isEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A2E),
        elevation: 0,
      ),
      body: RefreshIndicator(
        color: _accent,
        onRefresh: _load,
        child: _loading && _tomorrow.isEmpty && _history.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 120),
                  Center(
                    child: CircularProgressIndicator(color: _accent),
                  ),
                ],
              )
            : empty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(32),
                    children: [
                      SizedBox(
                          height: MediaQuery.of(context).size.height * 0.15),
                      Icon(Icons.notifications_none_rounded,
                          size: 72, color: Colors.grey.shade400),
                      const SizedBox(height: 20),
                      Text(
                        'Nothing here yet',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        "Tomorrow's reminders appear when you have bookings "
                        'on that day. Booking confirmations and cancellations '
                        'show below under Booking activity.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      if (_tomorrow.isNotEmpty) ...[
                        _sectionTitle('Tomorrow'),
                        ..._tomorrow.map((r) {
                          return _card(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Your event is tomorrow',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  r.eventTitle,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Event ID · ${r.eventId}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                      if (_history.isNotEmpty) ...[
                        _sectionTitle('Booking activity'),
                        ..._history.map((n) {
                          final title =
                              n.kind == InAppNotificationKind.booked
                                  ? 'Booking confirmed'
                                  : 'Booking cancelled';
                          final dateFmt =
                              DateFormat('MMM d, yyyy · h:mm a');
                          return _card(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (n.eventTitle.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    n.eventTitle,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                                if (n.eventId != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'Event ID · ${n.eventId}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 8),
                                Text(
                                  dateFmt.format(n.at),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
      ),
    );
  }
}
