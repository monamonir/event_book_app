import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../models/booking_model.dart';

class PdfExportService {
  static const _accent = PdfColor.fromInt(0xFF6C63FF);

  static String _formatEventDate(String dateStr) {
    try {
      return DateFormat('MMM dd, yyyy').format(DateTime.parse(dateStr));
    } catch (_) {
      return dateStr;
    }
  }

  static String _amountLabel(double price) =>
      price == 0 ? 'FREE' : '\$${price.toStringAsFixed(0)}';

  static Future<void> shareBookingReceipt(Booking booking) async {
    final user = FirebaseAuth.instance.currentUser;
    final doc = pw.Document();
    final event = booking.event;
    final paid = event.price > 0;

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        margin: const pw.EdgeInsets.all(28),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(vertical: 10),
                decoration: pw.BoxDecoration(
                  color: _accent,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Center(
                  child: pw.Text(
                    'EVENTBOOK',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ),
              pw.SizedBox(height: 16),
              pw.Text(
                'Ticket confirmation',
                style: pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              if (paid)
                pw.Text(
                  'Invoice / payment record',
                  style: const pw.TextStyle(
                    fontSize: 11,
                    color: PdfColors.grey700,
                  ),
                ),
              pw.SizedBox(height: 20),
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300, width: 1),
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      event.title,
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                      maxLines: 2,
                    ),
                    pw.SizedBox(height: 12),
                    _row('Date', _formatEventDate(event.date)),
                    pw.SizedBox(height: 6),
                    _row('Time', event.time),
                    pw.SizedBox(height: 6),
                    _row('Location', event.location),
                    pw.SizedBox(height: 6),
                    _row('Category', event.category),
                  ],
                ),
              ),
              pw.SizedBox(height: 14),
              pw.Divider(color: PdfColors.grey400, thickness: 0.5),
              pw.SizedBox(height: 14),
              _row('Booking ref', booking.id),
              pw.SizedBox(height: 6),
              _row('Guest', user?.displayName ?? 'User'),
              pw.SizedBox(height: 6),
              _row('Email', user?.email ?? ''),
              pw.SizedBox(height: 6),
              _row(
                'Booked on',
                DateFormat('MMM dd, yyyy · HH:mm').format(booking.bookedAt),
              ),
              pw.Spacer(),
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromInt(0xFFF0EFFF),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Amount',
                      style: pw.TextStyle(
                        fontSize: 12,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.Text(
                      _amountLabel(event.price),
                      style: pw.TextStyle(
                        fontSize: 22,
                        fontWeight: pw.FontWeight.bold,
                        color: paid ? _accent : PdfColor.fromInt(0xFF2E7D32),
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 12),
              pw.Text(
                'This document is your booking confirmation'
                '${paid ? ' and payment record' : ''}.',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
                textAlign: pw.TextAlign.center,
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'Generated ${DateFormat('MMM dd, yyyy HH:mm').format(DateTime.now())}',
                style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
                textAlign: pw.TextAlign.center,
              ),
            ],
          );
        },
      ),
    );

    await _sharePdf(doc, 'eventbook_ticket_${booking.id}.pdf');
  }

  static Future<void> shareBookingsSummary(List<Booking> bookings) async {
    final user = FirebaseAuth.instance.currentUser;
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'My bookings',
              style: pw.TextStyle(
                fontSize: 22,
                fontWeight: pw.FontWeight.bold,
                color: _accent,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              '${user?.email ?? ''} · ${bookings.length} booking(s)',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Exported ${DateFormat('MMM dd, yyyy').format(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
            ),
            pw.SizedBox(height: 16),
            pw.Divider(color: PdfColors.grey300),
          ],
        ),
        build: (context) {
          if (bookings.isEmpty) {
            return [
              pw.Text('No bookings to export.',
                  style: const pw.TextStyle(fontSize: 12)),
            ];
          }
          return [
            pw.TableHelper.fromTextArray(
              headers: ['Event', 'Date', 'Location', 'Price', 'Booked'],
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
                color: PdfColors.white,
              ),
              headerDecoration:
                  const pw.BoxDecoration(color: _accent),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellHeight: 28,
              data: bookings.map((b) {
                return [
                  b.event.title,
                  _formatEventDate(b.event.date),
                  b.event.location,
                  _amountLabel(b.event.price),
                  DateFormat('MMM dd, yyyy').format(b.bookedAt),
                ];
              }).toList(),
            ),
          ];
        },
      ),
    );

    await _sharePdf(doc, 'eventbook_bookings_summary.pdf');
  }

  static pw.Widget _row(String label, String value) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 72,
          child: pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
          ),
        ),
        pw.Expanded(
          child: pw.Text(
            value,
            style: const pw.TextStyle(fontSize: 10),
          ),
        ),
      ],
    );
  }

  static Future<void> _sharePdf(pw.Document doc, String fileName) async {
    final bytes = await doc.save();
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes);
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'EventBook',
    );
  }
}
