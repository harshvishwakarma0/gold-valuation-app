import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart' show BuildContext;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../models/valuation.dart';
import '../models/shop_settings.dart';

// ── PDF colour palette ──────────────────────────────────────────────────────
final _kGold = PdfColor.fromHex('#D4AF37');
final _kBgDark = PdfColor.fromHex('#1C1C1E');
final _kBgCard = PdfColor.fromHex('#2C2C2E');
final _kTextPrimary = PdfColor.fromHex('#F5F5F0');
final _kTextSecondary = PdfColor.fromHex('#8E8E93');
final _kBorder = PdfColor.fromHex('#3A3A3C');

class PdfService {
  static final _currFmt = NumberFormat('#,##0.00', 'en_IN');
  static final _dateFmt = DateFormat('dd MMMM yyyy, hh:mm a');

  // ── Public: PDF ──────────────────────────────────────────────────────────

  static Future<void> previewPdf(
    BuildContext context,
    Valuation valuation,
    ShopSettings? settings,
  ) async {
    await Printing.layoutPdf(
      name: 'valuation_${valuation.id.substring(0, 8)}.pdf',
      onLayout: (_) => _buildPdf(valuation, settings),
    );
  }

  static Future<void> sharePdf(
    BuildContext context,
    Valuation valuation,
    ShopSettings? settings,
  ) async {
    final bytes = await _buildPdf(valuation, settings);
    if (kIsWeb) {
      await Printing.layoutPdf(onLayout: (_) async => bytes);
      return;
    }
    final xFile = XFile.fromData(
      bytes,
      name: 'valuation_${valuation.id.substring(0, 8)}.pdf',
      mimeType: 'application/pdf',
    );
    await Share.shareXFiles(
      [xFile],
      subject:
          'Gold Valuation – ${valuation.customerName.isEmpty ? 'Customer' : valuation.customerName}',
    );
  }

  // ── Public: Excel ─────────────────────────────────────────────────────────

  static Future<void> shareExcel(
    BuildContext context,
    Valuation valuation,
    ShopSettings? settings,
  ) async {
    final bytes = _buildExcel(valuation, settings);
    final xFile = XFile.fromData(
      bytes,
      name: 'valuation_${valuation.id.substring(0, 8)}.xlsx',
      mimeType:
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );
    await Share.shareXFiles(
      [xFile],
      subject:
          'Gold Valuation – ${valuation.customerName.isEmpty ? 'Customer' : valuation.customerName}',
    );
  }

  // ── Excel Builder ─────────────────────────────────────────────────────────

  static Uint8List _buildExcel(Valuation valuation, ShopSettings? shop) {
    final excel = Excel.createExcel();
    final sheetName = 'Valuation';
    excel.rename('Sheet1', sheetName);
    final sheet = excel[sheetName];

    // ── Helper styles ─────────────────────────────────────────────────────
    CellStyle headerStyle() => CellStyle(
          bold: true,
          backgroundColorHex: ExcelColor.fromHexString('#D4AF37'),
          fontColorHex: ExcelColor.fromHexString('#1C1C1E'),
          horizontalAlign: HorizontalAlign.Center,
        );

    CellStyle subHeaderStyle() => CellStyle(
          bold: true,
          backgroundColorHex: ExcelColor.fromHexString('#2C2C2E'),
          fontColorHex: ExcelColor.fromHexString('#F5F5F0'),
        );

    CellStyle totalStyle() => CellStyle(
          bold: true,
          fontColorHex: ExcelColor.fromHexString('#D4AF37'),
        );

    void writeRow(int row, List<dynamic> values, {CellStyle? style}) {
      for (int col = 0; col < values.length; col++) {
        final cell = sheet.cell(
            CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row));
        cell.value = values[col] is String
            ? TextCellValue(values[col] as String)
            : values[col] is int
                ? IntCellValue(values[col] as int)
                : DoubleCellValue((values[col] as num).toDouble());
        if (style != null) cell.cellStyle = style;
      }
    }

    int row = 0;

    // ── Shop info ─────────────────────────────────────────────────────────
    final shopCellStyle =
        CellStyle(bold: true, fontColorHex: ExcelColor.fromHexString('#D4AF37'));
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
      ..value = TextCellValue(shop?.shopName ?? 'Gold Shop')
      ..cellStyle = shopCellStyle;
    row++;
    if (shop?.shopAddress.isNotEmpty == true) {
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
          .value = TextCellValue(shop!.shopAddress);
      row++;
    }
    if (shop?.shopPhone.isNotEmpty == true) {
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
          .value = TextCellValue('Ph: ${shop!.shopPhone}');
      row++;
    }
    row++;

    // ── Valuation info ────────────────────────────────────────────────────
    writeRow(row, ['Valuation ID', valuation.id.substring(0, 8).toUpperCase()]);
    row++;
    writeRow(row, [
      'Date',
      _dateFmt.format(valuation.createdAt.toLocal()),
    ]);
    row++;
    writeRow(row, [
      'Customer',
      valuation.customerName.isEmpty ? '—' : valuation.customerName,
    ]);
    row++;
    if (valuation.customerPhone.isNotEmpty) {
      writeRow(row, ['Phone', valuation.customerPhone]);
      row++;
    }
    writeRow(row, ['Karat', valuation.goldKarat]);
    row++;
    writeRow(row, ['Gold Rate (₹/g)', valuation.goldRate]);
    row++;
    writeRow(row, ['GST (%)', valuation.taxPercent]);
    row += 2;

    // ── Items table header ────────────────────────────────────────────────
    final headers = [
      'Sr.',
      'Description',
      'Articles',
      'Gross Wt (g)',
      'Stone Wt (g)',
      'Net Wt (g)',
      'Fineness %',
      'Gold Rate ₹/g',
      'Gold Rate/Karat',
      'Gold Value (₹)',
      'Diamond Wt (ct)',
      'Diamond Rate ₹/ct',
      'Diamond Value (₹)',
      'Appraised Value (₹)',
    ];
    for (int col = 0; col < headers.length; col++) {
      final cell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row));
      cell.value = TextCellValue(headers[col]);
      cell.cellStyle = headerStyle();
    }
    row++;

    // ── Item rows ─────────────────────────────────────────────────────────
    for (int i = 0; i < valuation.items.length; i++) {
      final it = valuation.items[i];
      writeRow(row, [
        i + 1,
        it.description.isEmpty ? 'Item ${i + 1}' : it.description,
        it.totalArticles,
        it.grossWeight,
        it.stoneWeight,
        it.netWeight,
        it.finenessPercent,
        it.goldRateValuation,
        it.goldRatePerKarat,
        it.goldValue,
        it.diamondWeightCt,
        it.diamondRate,
        it.diamondValue,
        it.appraisedValue,
      ]);
      row++;
    }
    row++;

    // ── Totals ────────────────────────────────────────────────────────────
    final totalGold =
        valuation.items.fold(0.0, (s, i) => s + i.goldValue);
    final totalDiamond =
        valuation.items.fold(0.0, (s, i) => s + i.diamondValue);
    final totalAppraised =
        valuation.items.fold(0.0, (s, i) => s + i.appraisedValue);

    void totalRow(String label, dynamic value) {
      final lCell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: 12, rowIndex: row));
      lCell.value = TextCellValue(label);
      lCell.cellStyle = subHeaderStyle();
      final vCell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: 13, rowIndex: row));
      vCell.value = DoubleCellValue(value is double ? value : value.toDouble());
      vCell.cellStyle = totalStyle();
      row++;
    }

    totalRow('Total Gold Value (₹)', totalGold);
    totalRow('Total Diamond Value (₹)', totalDiamond);
    totalRow('Total Appraised Value (₹)', totalAppraised);
    totalRow('GST (${valuation.taxPercent}%) (₹)', valuation.taxAmount);
    totalRow('GRAND TOTAL (₹)', valuation.grandTotal);

    if (valuation.notes.isNotEmpty) {
      row++;
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row))
          .value = TextCellValue('Notes: ${valuation.notes}');
    }

    // Set reasonable column widths
    for (int col = 0; col < headers.length; col++) {
      sheet.setColumnWidth(col, col <= 1 ? 20 : 16);
    }

    final encoded = excel.encode();
    return Uint8List.fromList(encoded!);
  }

  // ── PDF Builder ──────────────────────────────────────────────────────────

  static Future<Uint8List> _buildPdf(
      Valuation valuation, ShopSettings? shop) async {
    final doc = pw.Document();

    final ttf = pw.Font.helvetica();
    final ttfBold = pw.Font.helveticaBold();
    final ttfExtraBold = pw.Font.helveticaBold();

    pw.ImageProvider? logoImage;
    if (shop?.logoUrl != null && shop!.logoUrl!.isNotEmpty) {
      try {
        logoImage = await networkImage(shop.logoUrl!);
      } catch (_) {
        logoImage = null;
      }
    }

    final totalGoldValue =
        valuation.items.fold(0.0, (s, i) => s + i.goldValue);
    final totalDiamondValue =
        valuation.items.fold(0.0, (s, i) => s + i.diamondValue);
    final totalAppraisedValue =
        valuation.items.fold(0.0, (s, i) => s + i.appraisedValue);
    final hasDiamond = totalDiamondValue > 0;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        theme: pw.ThemeData.withFont(base: ttf, bold: ttfBold),
        build: (ctx) => [
          // ── Header ────────────────────────────────────────────────────
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: _kBgDark,
              borderRadius:
                  const pw.BorderRadius.all(pw.Radius.circular(10)),
              border: pw.Border.all(color: _kGold, width: 1.5),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (logoImage != null)
                  pw.Container(
                    width: 52,
                    height: 52,
                    margin: const pw.EdgeInsets.only(right: 12),
                    child: pw.Image(logoImage),
                  ),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        shop?.shopName ?? 'Gold Shop',
                        style: pw.TextStyle(
                          font: ttfExtraBold,
                          fontSize: 16,
                          color: _kGold,
                        ),
                      ),
                      if (shop?.shopAddress.isNotEmpty == true)
                        pw.Text(shop!.shopAddress,
                            style: pw.TextStyle(
                                color: _kTextSecondary, fontSize: 9)),
                      if (shop?.shopPhone.isNotEmpty == true)
                        pw.Text('Ph: ${shop!.shopPhone}',
                            style: pw.TextStyle(
                                color: _kTextSecondary, fontSize: 9)),
                      if (shop?.shopGstin.isNotEmpty == true)
                        pw.Text('GSTIN: ${shop!.shopGstin}',
                            style: pw.TextStyle(
                                color: _kTextSecondary, fontSize: 9)),
                    ],
                  ),
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'VALUATION CERTIFICATE',
                      style: pw.TextStyle(
                          font: ttfBold,
                          color: _kTextPrimary,
                          fontSize: 10),
                    ),
                    pw.Text(
                      '#${valuation.id.substring(0, 8).toUpperCase()}',
                      style: pw.TextStyle(
                          color: _kGold, font: ttfBold, fontSize: 9),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      _dateFmt.format(valuation.createdAt.toLocal()),
                      style: pw.TextStyle(
                          color: _kTextSecondary, fontSize: 8),
                    ),
                  ],
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 12),

          // ── Customer strip ───────────────────────────────────────────
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(
                horizontal: 14, vertical: 10),
            decoration: pw.BoxDecoration(
              color: _kBgCard,
              borderRadius:
                  const pw.BorderRadius.all(pw.Radius.circular(6)),
            ),
            child: pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('CUSTOMER',
                          style: pw.TextStyle(
                              color: _kTextSecondary,
                              fontSize: 8,
                              font: ttfBold)),
                      pw.Text(
                        valuation.customerName.isEmpty
                            ? '—'
                            : valuation.customerName,
                        style: pw.TextStyle(
                            color: _kTextPrimary,
                            font: ttfBold,
                            fontSize: 12),
                      ),
                      if (valuation.customerPhone.isNotEmpty)
                        pw.Text(valuation.customerPhone,
                            style: pw.TextStyle(
                                color: _kTextSecondary, fontSize: 9)),
                    ],
                  ),
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    _kv('Karat', valuation.goldKarat, ttfBold,
                        _kTextSecondary, _kGold),
                    _kv(
                      'Gold Rate',
                      'Rs.${_currFmt.format(valuation.goldRate)}/g',
                      ttfBold,
                      _kTextSecondary,
                      _kTextPrimary,
                    ),
                    _kv(
                      'GST',
                      '${valuation.taxPercent}%',
                      ttfBold,
                      _kTextSecondary,
                      _kTextPrimary,
                    ),
                  ],
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 12),

          // ── Items table ──────────────────────────────────────────────
          pw.Text(
            'JEWELLERY ITEMS',
            style: pw.TextStyle(
                font: ttfBold,
                color: _kGold,
                fontSize: 9,
                letterSpacing: 1.5),
          ),
          pw.SizedBox(height: 4),

          // Build table columns dynamically based on whether diamond exists
          pw.Table(
            border: pw.TableBorder.all(color: _kBorder, width: 0.5),
            columnWidths: hasDiamond
                ? {
                    0: const pw.FixedColumnWidth(14), // Sr
                    1: const pw.FlexColumnWidth(3),   // Description
                    2: const pw.FixedColumnWidth(22), // Articles
                    3: const pw.FlexColumnWidth(2),   // Gross
                    4: const pw.FlexColumnWidth(2),   // Stone
                    5: const pw.FlexColumnWidth(2),   // Net
                    6: const pw.FlexColumnWidth(2),   // Fineness
                    7: const pw.FlexColumnWidth(2.5), // Gold Val
                    8: const pw.FlexColumnWidth(2),   // Dia Wt
                    9: const pw.FlexColumnWidth(2.5), // Dia Val
                    10: const pw.FlexColumnWidth(2.5), // Appraised
                  }
                : {
                    0: const pw.FixedColumnWidth(14),
                    1: const pw.FlexColumnWidth(4),
                    2: const pw.FixedColumnWidth(22),
                    3: const pw.FlexColumnWidth(2),
                    4: const pw.FlexColumnWidth(2),
                    5: const pw.FlexColumnWidth(2),
                    6: const pw.FlexColumnWidth(2),
                    7: const pw.FlexColumnWidth(2.5),
                    8: const pw.FlexColumnWidth(2.5),
                  },
            children: [
              // Header
              pw.TableRow(
                decoration: pw.BoxDecoration(color: _kBgDark),
                children: [
                  'Sr',
                  'Description',
                  'Art.',
                  'Gross(g)',
                  'Stone(g)',
                  'Net(g)',
                  'Fine%',
                  'Gold Val(Rs.)',
                  if (hasDiamond) 'Dia(ct)',
                  if (hasDiamond) 'Dia Val(Rs.)',
                  'Appraised(Rs.)',
                ]
                    .map((h) => pw.Padding(
                          padding: const pw.EdgeInsets.all(5),
                          child: pw.Text(
                            h,
                            style: pw.TextStyle(
                                font: ttfBold,
                                color: _kGold,
                                fontSize: 7),
                          ),
                        ))
                    .toList(),
              ),
              // Data rows
              ...valuation.items.asMap().entries.map(
                    (entry) => pw.TableRow(
                      decoration: pw.BoxDecoration(
                        color:
                            entry.key.isEven ? _kBgCard : _kBgDark,
                      ),
                      children: [
                        _cell('${entry.key + 1}', _kTextSecondary,
                            ttf),
                        _cell(
                          entry.value.description.isEmpty
                              ? 'Item ${entry.key + 1}'
                              : entry.value.description,
                          _kTextPrimary,
                          ttf,
                        ),
                        _cell(
                            entry.value.totalArticles.toString(),
                            _kTextPrimary,
                            ttf,
                            align: pw.TextAlign.center),
                        _cell(
                            entry.value.grossWeight
                                .toStringAsFixed(3),
                            _kTextPrimary,
                            ttf,
                            align: pw.TextAlign.right),
                        _cell(
                            entry.value.stoneWeight
                                .toStringAsFixed(3),
                            _kTextPrimary,
                            ttf,
                            align: pw.TextAlign.right),
                        _cell(
                            entry.value.netWeight.toStringAsFixed(3),
                            _kTextPrimary,
                            ttfBold,
                            align: pw.TextAlign.right),
                        _cell(
                            '${entry.value.finenessPercent.toStringAsFixed(1)}%',
                            _kTextSecondary,
                            ttf,
                            align: pw.TextAlign.right),
                        _cell(
                          _currFmt.format(entry.value.goldValue),
                          _kGold,
                          ttfBold,
                          align: pw.TextAlign.right,
                        ),
                        if (hasDiamond)
                          _cell(
                              entry.value.diamondWeightCt > 0
                                  ? entry.value.diamondWeightCt
                                      .toStringAsFixed(3)
                                  : '—',
                              _kTextPrimary,
                              ttf,
                              align: pw.TextAlign.right),
                        if (hasDiamond)
                          _cell(
                            entry.value.diamondValue > 0
                                ? _currFmt
                                    .format(entry.value.diamondValue)
                                : '—',
                            _kGold,
                            ttfBold,
                            align: pw.TextAlign.right,
                          ),
                        _cell(
                          _currFmt.format(entry.value.appraisedValue),
                          _kGold,
                          ttfBold,
                          align: pw.TextAlign.right,
                        ),
                      ],
                    ),
                  ),
            ],
          ),

          pw.SizedBox(height: 12),

          // ── Totals box ───────────────────────────────────────────────
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Container(
              width: 220,
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                color: _kBgDark,
                borderRadius:
                    const pw.BorderRadius.all(pw.Radius.circular(6)),
                border: pw.Border.all(color: _kGold, width: 1),
              ),
              child: pw.Column(
                children: [
                  _totalRow('Net Weight',
                      '${valuation.netTotal.toStringAsFixed(3)} g',
                      ttf, ttfBold),
                  _totalRow('Gold Value',
                      'Rs.${_currFmt.format(totalGoldValue)}',
                      ttf, ttfBold),
                  if (hasDiamond)
                    _totalRow('Diamond Value',
                        'Rs.${_currFmt.format(totalDiamondValue)}',
                        ttf, ttfBold),
                  _totalRow('Appraised Value',
                      'Rs.${_currFmt.format(totalAppraisedValue)}',
                      ttf, ttfBold),
                  _totalRow(
                      'GST (${valuation.taxPercent}%)',
                      'Rs.${_currFmt.format(valuation.taxAmount)}',
                      ttf, ttfBold),
                  pw.Divider(color: _kBorder),
                  pw.Row(
                    mainAxisAlignment:
                        pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'GRAND TOTAL',
                        style: pw.TextStyle(
                            font: ttfExtraBold,
                            color: _kTextPrimary,
                            fontSize: 12),
                      ),
                      pw.Text(
                        'Rs.${_currFmt.format(valuation.grandTotal)}',
                        style: pw.TextStyle(
                            font: ttfExtraBold,
                            color: _kGold,
                            fontSize: 14),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Notes ────────────────────────────────────────────────────
          if (valuation.notes.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: _kBgCard,
                borderRadius:
                    const pw.BorderRadius.all(pw.Radius.circular(6)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'NOTES',
                    style: pw.TextStyle(
                        color: _kTextSecondary,
                        font: ttfBold,
                        fontSize: 8,
                        letterSpacing: 1.2),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    valuation.notes,
                    style:
                        pw.TextStyle(color: _kTextPrimary, fontSize: 10),
                  ),
                ],
              ),
            ),
          ],
        ],
        footer: (ctx) => pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: _kBorder, width: 0.5),
            ),
          ),
          padding: const pw.EdgeInsets.only(top: 6),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                shop?.shopName ?? 'Gold Valuation',
                style: pw.TextStyle(
                    color: _kTextSecondary, fontSize: 8, font: ttfBold),
              ),
              pw.Text(
                'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
                style:
                    pw.TextStyle(color: _kTextSecondary, fontSize: 8),
              ),
              pw.Text(
                'Computer generated document.',
                style:
                    pw.TextStyle(color: _kTextSecondary, fontSize: 8),
              ),
            ],
          ),
        ),
      ),
    );

    return doc.save();
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  static pw.Widget _cell(
    String text,
    PdfColor color,
    pw.Font font, {
    pw.TextAlign align = pw.TextAlign.left,
  }) =>
      pw.Padding(
        padding: const pw.EdgeInsets.all(5),
        child: pw.Text(
          text,
          textAlign: align,
          style: pw.TextStyle(color: color, font: font, fontSize: 7),
        ),
      );

  static pw.Widget _kv(
    String key,
    String value,
    pw.Font bold,
    PdfColor keyColor,
    PdfColor valueColor,
  ) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 1),
        child: pw.Row(
          children: [
            pw.Text('$key: ',
                style: pw.TextStyle(color: keyColor, fontSize: 8)),
            pw.Text(value,
                style: pw.TextStyle(
                    color: valueColor, font: bold, fontSize: 8)),
          ],
        ),
      );

  static pw.Widget _totalRow(
    String label,
    String value,
    pw.Font font,
    pw.Font bold,
  ) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(label,
                style: pw.TextStyle(
                    color: _kTextSecondary, fontSize: 9, font: font)),
            pw.Text(value,
                style: pw.TextStyle(
                    color: _kTextPrimary, fontSize: 9, font: bold)),
          ],
        ),
      );
}
