import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../constants.dart';
import 'download_helper.dart';

// Shared PDF/CSV export helpers for Performance Reports — handles PDF preview/save
// via Printing package and CSV file saving with robust app-storage fallback.

class PdfTableSection {
  final String heading;
  final List<String> columns;
  final List<List<String>> rows;
  const PdfTableSection({required this.heading, required this.columns, required this.rows});
}

Future<void> _saveCsvAndNotify(BuildContext context, {required Uint8List bytes, required String filename}) async {
  await DownloadHelper.saveFileLocally(
    context: context,
    bytes: bytes,
    fileName: filename,
    mimeType: 'text/csv',
  );
}


Future<void> exportReportPdf({
  required BuildContext context,
  required String title,
  required String subtitle,
  required Map<String, String> summary,
  required List<PdfTableSection> tables,
  required String filename,
}) async {
  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      build: (ctx) => [
        pw.Text(title, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text(subtitle, style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
        pw.SizedBox(height: 16),
        pw.Wrap(
          spacing: 14,
          runSpacing: 8,
          children: summary.entries
              .map((e) => pw.Container(
                    width: 130,
                    padding: const pw.EdgeInsets.all(8),
                    decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey300), borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6))),
                    child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                      pw.Text(e.key, style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey600)),
                      pw.SizedBox(height: 2),
                      pw.Text(e.value, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                    ]),
                  ))
              .toList(),
        ),
        for (final t in tables) ...[
          pw.SizedBox(height: 20),
          pw.Text(t.heading, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          if (t.rows.isEmpty)
            pw.Text('No data available.', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600))
          else
            pw.TableHelper.fromTextArray(
              headers: t.columns,
              data: t.rows,
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
              cellStyle: const pw.TextStyle(fontSize: 9),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              cellHeight: 22,
              cellAlignment: pw.Alignment.centerLeft,
            ),
        ],
      ],
    ),
  );
  final bytes = await doc.save();
  try {
    await Printing.layoutPdf(onLayout: (_) async => bytes, name: filename);
  } catch (e) {
    print('Printing.layoutPdf error: $e');
    if (context.mounted) {
      await Printing.sharePdf(bytes: bytes, filename: filename);
    }
  }
}

Future<void> exportReportCsv(BuildContext context, {required String filename, required String csvContent}) async {
  final bytes = Uint8List.fromList(utf8.encode(csvContent));
  await _saveCsvAndNotify(context, bytes: bytes, filename: filename);
}
