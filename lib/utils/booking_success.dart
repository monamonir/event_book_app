import 'package:flutter/material.dart';
import '../app_messenger.dart';
import '../models/booking_model.dart';
import '../services/pdf_export_service.dart';

/// Booking confirmation above bottom navigation (works with nested Scaffolds).
void showBookingSuccessSnackBar(BuildContext context, Booking booking) {
  final bottomInset =
      MediaQuery.of(context).padding.bottom + kBottomNavigationBarHeight + 12;

  rootScaffoldMessengerKey.currentState?.showSnackBar(
    SnackBar(
      content: Text('Booked "${booking.event.title}"'),
      backgroundColor: Colors.green,
      behavior: SnackBarBehavior.floating,
      margin: EdgeInsets.fromLTRB(12, 0, 12, bottomInset),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: const Duration(seconds: 12),
      action: SnackBarAction(
        label: 'Receipt',
        textColor: Colors.white,
        onPressed: () => PdfExportService.shareBookingReceipt(booking),
      ),
    ),
  );
}
