import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:excel/excel.dart' as xl;
import 'package:universal_html/html.dart' as html;
import '../../models/document_category.dart';

class ExportService {
  /// Export daftar dokumen ke PDF dan langsung print/download
  static Future<void> exportToPdf({
    required String title,
    required String subTitle,
    required List<DocumentItem> documents,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        header: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'PT TEJACIPTA REKASARANA',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.Text(
              'CV KARYA CIPTA GEMILANG',
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey700,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Divider(thickness: 2, color: PdfColors.blue800),
            pw.SizedBox(height: 12),
            pw.Text(
              title,
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            if (subTitle.isNotEmpty)
              pw.Text(
                subTitle,
                style: const pw.TextStyle(
                  fontSize: 11,
                  color: PdfColors.grey600,
                ),
              ),
            pw.SizedBox(height: 12),
          ],
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 10),
          child: pw.Text(
            'Halaman ${context.pageNumber} / ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey),
          ),
        ),
        build: (context) => [
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
              fontSize: 11,
            ),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.blue800,
            ),
            headerHeight: 30,
            cellHeight: 28,
            cellStyle: const pw.TextStyle(fontSize: 10),
            cellAlignments: {
              0: pw.Alignment.center,
              1: pw.Alignment.centerLeft,
              2: pw.Alignment.center,
              3: pw.Alignment.center,
            },
            headers: ['No', 'Nama Dokumen', 'Tipe', 'Status'],
            data: List<List<String>>.generate(
              documents.length,
              (i) => [
                '${i + 1}',
                documents[i].name,
                documents[i].type.toUpperCase(),
                documents[i].status,
              ],
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'Total: ${documents.length} dokumen',
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: '${title.replaceAll(' ', '_')}.pdf',
    );
  }

  /// Export daftar dokumen ke Excel dan download
  static Future<void> exportToExcel({
    required String title,
    required String subTitle,
    required List<DocumentItem> documents,
  }) async {
    final excel = xl.Excel.createExcel();
    final sheetName = title.length > 31 ? title.substring(0, 31) : title;
    final sheet = excel[sheetName];

    // Remove default sheet
    if (excel.sheets.containsKey('Sheet1')) {
      excel.delete('Sheet1');
    }

    // Header row styling
    final headerStyle = xl.CellStyle(
      bold: true,
      backgroundColorHex: xl.ExcelColor.fromHexString('#2F5FD0'),
      fontColorHex: xl.ExcelColor.fromHexString('#FFFFFF'),
      fontSize: 12,
      horizontalAlign: xl.HorizontalAlign.Center,
    );

    // Title rows
    sheet.cell(xl.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0)).value =
        xl.TextCellValue('PT TEJACIPTA REKASARANA / CV KARYA CIPTA GEMILANG');
    sheet.cell(xl.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 1)).value =
        xl.TextCellValue(title);
    if (subTitle.isNotEmpty) {
      sheet.cell(xl.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 2)).value =
          xl.TextCellValue(subTitle);
    }

    // Table headers
    final headerRow = 4;
    final headers = ['No', 'Nama Dokumen', 'Tipe', 'Status'];
    for (var i = 0; i < headers.length; i++) {
      final cell = sheet.cell(
          xl.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: headerRow));
      cell.value = xl.TextCellValue(headers[i]);
      cell.cellStyle = headerStyle;
    }

    // Data rows
    for (var i = 0; i < documents.length; i++) {
      final row = headerRow + 1 + i;
      sheet
          .cell(xl.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
          .value = xl.TextCellValue('${i + 1}');
      sheet
          .cell(xl.CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row))
          .value = xl.TextCellValue(documents[i].name);
      sheet
          .cell(xl.CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row))
          .value = xl.TextCellValue(documents[i].type.toUpperCase());
      sheet
          .cell(xl.CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row))
          .value = xl.TextCellValue(documents[i].status);
    }

    // Set column widths
    sheet.setColumnWidth(0, 8);
    sheet.setColumnWidth(1, 40);
    sheet.setColumnWidth(2, 12);
    sheet.setColumnWidth(3, 12);

    // Save and download
    final bytes = excel.save();
    if (bytes != null) {
      _downloadFile(
        Uint8List.fromList(bytes),
        '${title.replaceAll(' ', '_')}.xlsx',
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
    }
  }

  /// Helper untuk download file di web
  static void _downloadFile(Uint8List bytes, String fileName, String mimeType) {
    final blob = html.Blob([bytes], mimeType);
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)
      ..setAttribute('download', fileName)
      ..click();
    html.Url.revokeObjectUrl(url);
  }
}
