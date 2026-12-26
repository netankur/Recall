import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../../data/models/note_model.dart';
import '../constants/app_constants.dart';
import '../utils/date_utils_helper.dart';

class PdfExportService {
  static Future<void> exportAndShare(NoteModel note) async {
    final pdf = pw.Document();
    final title =
        note.title.trim().isEmpty ? 'Untitled Note' : note.title.trim();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => [
          // Header
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                AppConstants.appName,
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.indigo,
                ),
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: pw.BoxDecoration(
                  color: PdfColors.indigo50,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  note.category,
                  style: const pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.indigo,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 16),

          // Title
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 22,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey900,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Updated ${DateUtilsHelper.formatFull(note.updatedAt)}',
            style: const pw.TextStyle(
              fontSize: 10,
              color: PdfColors.grey600,
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Divider(color: PdfColors.grey300),
          pw.SizedBox(height: 16),

          // Body by note type
          if (note.type == NoteType.url && (note.url?.isNotEmpty ?? false)) ...[
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.blue50,
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Text(
                note.url!,
                style: const pw.TextStyle(
                  fontSize: 11,
                  color: PdfColors.blue800,
                ),
              ),
            ),
            pw.SizedBox(height: 14),
          ],

          if (note.type == NoteType.checklist) ...[
            pw.Text(
              '${note.completedChecklistCount}/${note.checklist.length} completed',
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.teal700,
              ),
            ),
            pw.SizedBox(height: 10),
            ...note.checklist.map(
              (item) => pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      item.isCompleted ? '[x] ' : '[ ] ',
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: item.isCompleted
                            ? PdfColors.teal700
                            : PdfColors.grey700,
                      ),
                    ),
                    pw.Expanded(
                      child: pw.Text(
                        item.text,
                        style: pw.TextStyle(
                          fontSize: 12,
                          color: item.isCompleted
                              ? PdfColors.grey600
                              : PdfColors.grey900,
                          decoration: item.isCompleted
                              ? pw.TextDecoration.lineThrough
                              : pw.TextDecoration.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else if (note.content.trim().isNotEmpty) ...[
            pw.Text(
              note.content.trim(),
              style: const pw.TextStyle(
                fontSize: 12,
                lineSpacing: 4,
                color: PdfColors.grey900,
              ),
            ),
          ] else ...[
            pw.Text(
              'No content.',
              style: const pw.TextStyle(
                fontSize: 12,
                color: PdfColors.grey500,
              ),
            ),
          ],

          if (note.tags.isNotEmpty) ...[
            pw.SizedBox(height: 22),
            pw.Divider(color: PdfColors.grey300),
            pw.SizedBox(height: 8),
            pw.Text(
              'Tags: ${note.tags.map((t) => '#$t').join('  ')}',
              style: const pw.TextStyle(
                fontSize: 10,
                color: PdfColors.grey700,
              ),
            ),
          ],
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final safeName = title
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '_');
    final fileName = '${safeName.isEmpty ? 'recall_note' : safeName}.pdf';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(await pdf.save());

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/pdf')],
      subject: title,
    );
  }
}
