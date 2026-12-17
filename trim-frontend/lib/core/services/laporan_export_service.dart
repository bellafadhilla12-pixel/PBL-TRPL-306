import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:file_saver/file_saver.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Satu blok tabel di dalam laporan PDF/Excel.
class LaporanTabel {
  const LaporanTabel({
    required this.judul,
    required this.kolom,
    required this.baris,
  });

  final String judul;
  final List<String> kolom;
  final List<List<String>> baris;
}

/// Generator laporan PDF dan Excel yang dipakai ulang oleh layar rekap.
class LaporanExportService {
  LaporanExportService._();

  static Future<void> cetakPdf({
    required String judul,
    required String periode,
    required List<LaporanTabel> tabel,
    List<String> ringkasan = const [],
    String namaFile = 'laporan-trim',
  }) async {
    final dokumen = pw.Document();
    final dicetak = _formatTanggal(DateTime.now());

    dokumen.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'TRIM - Bank Sampah',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.green800,
                  ),
                ),
                pw.Text(
                  'Dicetak: $dicetak',
                  style: const pw.TextStyle(
                    fontSize: 8,
                    color: PdfColors.grey600,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              judul,
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              'Periode: $periode',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
            pw.Divider(color: PdfColors.green800, thickness: 1),
          ],
        ),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Halaman ${context.pageNumber} dari ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ),
        build: (context) => [
          if (ringkasan.isNotEmpty) ...[
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.green50,
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: ringkasan
                    .map(
                      (baris) => pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 2),
                        child: pw.Text(
                          baris,
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            pw.SizedBox(height: 12),
          ],
          for (final blok in tabel) ...[
            pw.Text(
              blok.judul,
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.green900,
              ),
            ),
            pw.SizedBox(height: 5),
            if (blok.baris.isEmpty)
              pw.Text(
                'Tidak ada data.',
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey600,
                ),
              )
            else
              pw.TableHelper.fromTextArray(
                headers: blok.kolom,
                data: blok.baris,
                border: pw.TableBorder.all(
                  color: PdfColors.grey300,
                  width: 0.5,
                ),
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.green100,
                ),
                headerStyle: pw.TextStyle(
                  fontSize: 8,
                  fontWeight: pw.FontWeight.bold,
                ),
                cellStyle: const pw.TextStyle(fontSize: 8),
                cellPadding: const pw.EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 3,
                ),
                headerPadding: const pw.EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 4,
                ),
              ),
            pw.SizedBox(height: 14),
          ],
          pw.SizedBox(height: 8),
          pw.Text(
            'Laporan dihasilkan otomatis oleh aplikasi TRIM.',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      name: namaFile,
      onLayout: (format) async => dokumen.save(),
    );
  }

  static Future<void> simpanExcel({
    required String judul,
    required String periode,
    required List<LaporanTabel> tabel,
    List<String> ringkasan = const [],
    String namaFile = 'laporan-trim',
  }) async {
    final excel = Excel.createExcel();
    final sheet = excel['Sheet1'];

    sheet.appendRow([TextCellValue('TRIM - Bank Sampah')]);
    sheet.appendRow([TextCellValue(judul)]);
    sheet.appendRow([TextCellValue('Periode: $periode')]);
    sheet.appendRow([
      TextCellValue('Dicetak: ${_formatTanggal(DateTime.now())}'),
    ]);

    if (ringkasan.isNotEmpty) {
      sheet.appendRow([]);
      for (final baris in ringkasan) {
        sheet.appendRow([TextCellValue(baris)]);
      }
    }

    for (final blok in tabel) {
      sheet.appendRow([]);
      sheet.appendRow([TextCellValue(blok.judul)]);
      sheet.appendRow(blok.kolom.map(TextCellValue.new).toList());

      if (blok.baris.isEmpty) {
        sheet.appendRow([TextCellValue('Tidak ada data.')]);
      } else {
        for (final baris in blok.baris) {
          sheet.appendRow(baris.map(TextCellValue.new).toList());
        }
      }
    }

    final bytes = excel.encode();
    if (bytes == null) {
      throw StateError('Gagal membuat file Excel.');
    }

    await FileSaver.instance.saveFile(
      name: namaFile,
      bytes: Uint8List.fromList(bytes),
      fileExtension: 'xlsx',
      mimeType: MimeType.microsoftExcel,
    );
  }

  static String _formatTanggal(DateTime tanggal) {
    final hari = tanggal.day.toString().padLeft(2, '0');
    final bulan = tanggal.month.toString().padLeft(2, '0');
    return '$hari-$bulan-${tanggal.year}';
  }
}
