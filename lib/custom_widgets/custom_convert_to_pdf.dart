import 'dart:typed_data';

import 'package:flutter/material.dart' show Color;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../constants/constants.dart';

PdfColor _pdfColor(Color color) => PdfColor.fromInt(color.toARGB32());

final PdfColor _primary = _pdfColor(primaryColor);
final PdfColor _green = _pdfColor(successGreen);
final PdfColor _red = _pdfColor(errorRed);
final PdfColor _line = _pdfColor(lightGrey);

final NumberFormat _money = NumberFormat('#,##0');

/// Builds and shares the entrusted-funds statement of one person so the
/// hisaab can be sent whole instead of screen-shotting every month.
///
/// [entries] is every ledger row of that person in any order. [fullHistory]
/// picks between the complete ledger and the current month only.
Future<void> shareThirdPartyStatement({
  required String person,
  required List<Map<String, dynamic>> entries,
  required int overallBalance,
  required bool fullHistory,
}) async {
  final bytes = await buildThirdPartyStatementPdf(
    person: person,
    entries: entries,
    overallBalance: overallBalance,
    fullHistory: fullHistory,
  );
  final safeName = person.trim().replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-');
  final name = safeName.isEmpty ? 'statement' : safeName;
  final stamp = DateFormat('yyyy-MM-dd').format(DateTime.now());
  await Printing.sharePdf(bytes: bytes, filename: 'Entrusted-$name-$stamp.pdf');
}

Future<Uint8List> buildThirdPartyStatementPdf({
  required String person,
  required List<Map<String, dynamic>> entries,
  required int overallBalance,
  required bool fullHistory,
}) async {
  final scoped = _scopeEntries(entries, fullHistory);
  final sections = _monthSections(scoped);
  final balance = sections.isEmpty
      ? overallBalance
      : _int(scoped.last['balance']);
  final totals = _totals(scoped);
  final scopeLabel = fullHistory
      ? 'Full statement'
      : DateFormat('MMMM yyyy').format(DateTime.now());

  final doc = pw.Document(
    title: 'Entrusted Funds - $person',
    author: 'Expense Diaries',
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(28, 26, 28, 34),
      header: (context) => context.pageNumber == 1
          ? _titleBlock(person, scopeLabel)
          : pw.Container(
              alignment: pw.Alignment.centerRight,
              margin: const pw.EdgeInsets.only(bottom: 10),
              child: pw.Text(
                '$person - $scopeLabel',
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey600,
                ),
              ),
            ),
      footer: (context) => pw.Container(
        margin: const pw.EdgeInsets.only(top: 10),
        padding: const pw.EdgeInsets.only(top: 6),
        decoration: pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: _line, width: .5)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Expense Diaries',
              style: const pw.TextStyle(
                fontSize: 7.5,
                color: PdfColors.grey600,
              ),
            ),
            pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(
                fontSize: 7.5,
                color: PdfColors.grey600,
              ),
            ),
          ],
        ),
      ),
      build: (context) => [
        _summaryStrip(totals, balance),
        if (sections.isEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 40),
            child: pw.Center(
              child: pw.Text(
                'No records for this period',
                style: pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
              ),
            ),
          )
        else
          ...sections.map(_monthBlock),
        _balanceRow(balance),
      ],
    ),
  );

  return doc.save();
}

List<Map<String, dynamic>> _scopeEntries(
  List<Map<String, dynamic>> entries,
  bool fullHistory,
) {
  final personEntries = entries.where((e) => _dateTime(e) != null).toList()
    ..sort((a, b) => _dateTime(a)!.compareTo(_dateTime(b)!));
  if (fullHistory) return personEntries;
  final thisMonth = DateFormat('yyyy-MM').format(DateTime.now());
  return personEntries
      .where((e) => DateFormat('yyyy-MM').format(_dateTime(e)!) == thisMonth)
      .toList();
}

List<_Month> _monthSections(List<Map<String, dynamic>> entries) {
  final Map<String, List<Map<String, dynamic>>> grouped = {};
  for (final entry in entries) {
    final key = DateFormat('yyyy-MM').format(_dateTime(entry)!);
    (grouped[key] ??= []).add(entry);
  }
  final keys = grouped.keys.toList()..sort();
  return keys
      .map(
        (key) => _Month(
          label: DateFormat(
            'MMMM yyyy',
          ).format(DateFormat('yyyy-MM').parse(key)),
          entries: grouped[key]!,
          totals: _totals(grouped[key]!),
        ),
      )
      .toList();
}

Map<String, int> _totals(List<Map<String, dynamic>> entries) {
  int received = 0;
  int spent = 0;
  int returned = 0;
  for (final entry in entries) {
    final amount = _int(entry['amount']);
    switch (_string(entry['type'])) {
      case 'fund_in':
        received += amount;
      case 'expense':
        spent += amount;
      case 'fund_out':
        returned += amount;
    }
  }
  return {'received': received, 'spent': spent, 'returned': returned};
}

DateTime? _dateTime(Map<String, dynamic> entry) {
  final date = _string(entry['date']);
  if (date.isEmpty) return null;
  try {
    final parsed = DateFormat('dd-MMMM-yyyy').parse(date);
    final time = DateFormat('hh:mm a').parse(_string(entry['time']));
    return DateTime(
      parsed.year,
      parsed.month,
      parsed.day,
      time.hour,
      time.minute,
    );
  } catch (_) {
    return null;
  }
}

int _int(dynamic value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

String _string(dynamic value) => value?.toString() ?? '';

pw.Widget _titleBlock(String person, String scopeLabel) {
  return pw.Container(
    margin: const pw.EdgeInsets.only(bottom: 12),
    padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: pw.BoxDecoration(
      color: _primary,
      borderRadius: pw.BorderRadius.circular(8),
    ),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Expense Diaries',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
            ),
            pw.Text(
              'Entrusted Funds Statement',
              style: pw.TextStyle(fontSize: 8.5, color: PdfColors.grey200),
            ),
          ],
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              person,
              style: pw.TextStyle(
                fontSize: 15,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
            ),
            pw.Text(
              scopeLabel,
              style: pw.TextStyle(fontSize: 8.5, color: PdfColors.grey200),
            ),
            pw.Text(
              DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
              style: pw.TextStyle(fontSize: 7.5, color: PdfColors.grey300),
            ),
          ],
        ),
      ],
    ),
  );
}

pw.Widget _summaryStrip(Map<String, int> totals, int balance) {
  return pw.Container(
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: _line, width: .7),
      borderRadius: pw.BorderRadius.circular(8),
    ),
    child: pw.Row(
      children: [
        _summaryCell('Received', totals['received']!, _green),
        _summaryCell('Spent', totals['spent']!, _red),
        _summaryCell('Returned', totals['returned']!, _red),
        _summaryCell('Balance', balance, balance >= 0 ? _green : _red),
      ],
    ),
  );
}

pw.Widget _summaryCell(String label, int amount, PdfColor color) {
  return pw.Expanded(
    child: pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 8),
      decoration: pw.BoxDecoration(
        border: pw.Border(right: pw.BorderSide(color: _line, width: .5)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            'Rs. ${_money.format(amount)}',
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    ),
  );
}

pw.Widget _monthBlock(_Month month) {
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Container(
        margin: const pw.EdgeInsets.only(top: 14, bottom: 5),
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: pw.BoxDecoration(color: _primary),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              month.label,
              style: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
            ),
            pw.Text(
              'In Rs. ${_money.format(month.totals['received'])}   '
              'Out Rs. ${_money.format(month.totals['spent']! + month.totals['returned']!)}',
              style: pw.TextStyle(fontSize: 8, color: PdfColors.grey200),
            ),
          ],
        ),
      ),
      pw.Table(
        border: pw.TableBorder.all(color: _line, width: .5),
        columnWidths: const {
          0: pw.FlexColumnWidth(1.7),
          1: pw.FlexColumnWidth(3.4),
          2: pw.FlexColumnWidth(1.5),
          3: pw.FlexColumnWidth(1.5),
          4: pw.FlexColumnWidth(1.6),
        },
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.grey100),
            children: [
              _cell('Date', bold: true),
              _cell('Details', bold: true),
              _cell('In', bold: true, align: pw.TextAlign.right),
              _cell('Out', bold: true, align: pw.TextAlign.right),
              _cell('Balance', bold: true, align: pw.TextAlign.right),
            ],
          ),
          ...month.entries.map(_entryRow),
        ],
      ),
    ],
  );
}

pw.TableRow _entryRow(Map<String, dynamic> entry) {
  final type = _string(entry['type']);
  final amount = _int(entry['amount']);
  final date = _dateTime(entry)!;
  final isMemo = type == 'invest' || type == 'redeem';
  final fallback = switch (type) {
    'fund_in' => 'Received',
    'fund_out' => 'Returned',
    'invest' => 'Invested',
    'redeem' => 'Redeemed',
    _ => 'Expense',
  };
  final title = _string(entry['title']).isEmpty
      ? fallback
      : _string(entry['title']);
  final detail = [
    if (_string(entry['category']).isNotEmpty) _string(entry['category']),
    if (_string(entry['fund']).isNotEmpty) _string(entry['fund']),
    if (_string(entry['account']).isNotEmpty) _string(entry['account']),
    if (isMemo) 'Rs. ${_money.format(amount)}',
    DateFormat('hh:mm a').format(date),
  ].join('  ·  ');

  return pw.TableRow(
    children: [
      _cell(DateFormat('dd MMM yyyy').format(date), size: 8),
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(title, style: const pw.TextStyle(fontSize: 8.5)),
            pw.Text(
              detail,
              style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
            ),
          ],
        ),
      ),
      _cell(
        type == 'fund_in' ? _money.format(amount) : '',
        size: 8.5,
        color: _green,
        align: pw.TextAlign.right,
      ),
      _cell(
        type == 'fund_in' || isMemo ? '' : _money.format(amount),
        size: 8.5,
        color: _red,
        align: pw.TextAlign.right,
      ),
      _cell(
        _money.format(_int(entry['balance'])),
        size: 8.5,
        bold: true,
        align: pw.TextAlign.right,
      ),
    ],
  );
}

pw.Widget _cell(
  String text, {
  double size = 8,
  bool bold = false,
  PdfColor? color,
  pw.TextAlign align = pw.TextAlign.left,
}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    child: pw.Text(
      text,
      textAlign: align,
      style: pw.TextStyle(
        fontSize: size,
        color: color,
        fontWeight: bold ? pw.FontWeight.bold : null,
      ),
    ),
  );
}

pw.Widget _balanceRow(int balance) {
  return pw.Container(
    margin: const pw.EdgeInsets.only(top: 14),
    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: _primary, width: 1),
      borderRadius: pw.BorderRadius.circular(8),
    ),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          'Amount held',
          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
        ),
        pw.Text(
          'Rs. ${_money.format(balance)}',
          style: pw.TextStyle(
            fontSize: 11,
            fontWeight: pw.FontWeight.bold,
            color: balance >= 0 ? _green : _red,
          ),
        ),
      ],
    ),
  );
}

class _Month {
  final String label;
  final List<Map<String, dynamic>> entries;
  final Map<String, int> totals;

  const _Month({
    required this.label,
    required this.entries,
    required this.totals,
  });
}
