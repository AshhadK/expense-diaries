import 'package:intl/intl.dart';

/// Hanafi zakat maths over the app's stored rows. No Flutter imports here so it
/// stays unit-testable.

const double goldNisabGrams = 87.48; // 7.5 tola
const double silverNisabTola = 52.5;
const int lunarYearDays = 354;
const double zakatRate = 0.025;

enum ZakatBucket {
  cash,
  investment,
  gold,
  currency,
  savings,
  bc,
  receivable,
  payable,
}

const Map<ZakatBucket, String> zakatBucketLabels = {
  ZakatBucket.cash: 'Cash & bank',
  ZakatBucket.investment: 'Investments',
  ZakatBucket.gold: 'Gold',
  ZakatBucket.currency: 'Foreign currency',
  ZakatBucket.savings: 'Other savings',
  ZakatBucket.bc: 'BC committees',
  ZakatBucket.receivable: 'Receivables',
  ZakatBucket.payable: 'Payables',
};

/// Buckets whose combined value starts the hawl against the silver nisab.
const Set<ZakatBucket> hawlBuckets = {
  ZakatBucket.cash,
  ZakatBucket.gold,
  ZakatBucket.currency,
  ZakatBucket.savings,
};

class ZakatRow {
  final DateTime date;
  final int amount;
  final ZakatBucket bucket;
  const ZakatRow({
    required this.date,
    required this.amount,
    required this.bucket,
  });
}

class ZakatEvent {
  final DateTime date;
  final int amount;
  const ZakatEvent({required this.date, required this.amount});
}

/// Cumulative balance over time, queried at any date.
class BalanceSeries {
  final List<DateTime> dates;
  final List<int> balances;

  const BalanceSeries(this.dates, this.balances);

  int get latest => balances.isEmpty ? 0 : balances.last;

  int balanceOn(DateTime day) {
    if (dates.isEmpty || day.isBefore(dates.first)) return 0;
    int low = 0;
    int high = dates.length - 1;
    int found = -1;
    while (low <= high) {
      final mid = (low + high) >> 1;
      if (!dates[mid].isAfter(day)) {
        found = mid;
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    return found == -1 ? 0 : balances[found];
  }
}

class ZakatResult {
  final double silverNisabPkr;
  final double goldNisabPkr;
  final Map<ZakatBucket, int> buckets;
  final BalanceSeries series;

  /// Gold + cash savings only; this series decides the hawl.
  final BalanceSeries hawlSeries;
  final int goldCashNow;

  /// First date gold + cash savings reached the silver nisab (hawl start).
  final DateTime? nisabReachedOn;

  /// Anniversary of that start: the day zakat becomes due.
  final DateTime? dueDate;

  /// Latest anniversary that has already passed with nisab intact.
  final DateTime? lastDueDate;
  final int completedYears;
  final int balanceOnDueDate;
  final int zakatDue;
  final int netNow;
  final int zakatOnCurrentWealth;
  final DateTime today;

  const ZakatResult({
    required this.silverNisabPkr,
    required this.goldNisabPkr,
    required this.buckets,
    required this.series,
    required this.hawlSeries,
    required this.goldCashNow,
    required this.nisabReachedOn,
    required this.dueDate,
    required this.lastDueDate,
    required this.completedYears,
    required this.balanceOnDueDate,
    required this.zakatDue,
    required this.netNow,
    required this.zakatOnCurrentWealth,
    required this.today,
  });

  /// A completed hawl that still clears nisab at the due date.
  bool get isObligatory => lastDueDate != null && zakatDue > 0;

  /// Nisab was reached but the lunar year has not completed yet.
  bool get isPendingYear =>
      lastDueDate == null && dueDate != null && silverNisabPkr > 0;

  int get daysToDue =>
      dueDate == null ? 0 : dueDate!.difference(today).inDays.clamp(0, 100000);
}

bool _isThirdPartyRow(Map<String, dynamic> row) {
  final category = (row['category']?.toString() ?? '').toLowerCase();
  if (category == 'third party' ||
      category == 'thirdparty' ||
      category == 'third_party') {
    return true;
  }
  final title = (row['title']?.toString() ?? '').toLowerCase();
  return title.contains('third party') ||
      title.contains('thirdparty') ||
      title.contains('3rd party');
}

bool _isInvestmentRow(Map<String, dynamic> row) {
  final name = row['name']?.toString() ?? '';
  return name == 'Al Meezan' || name == 'Pak Qatar';
}

int _toInt(dynamic raw) => raw is int
    ? raw
    : raw is num
    ? raw.toInt()
    : int.tryParse(raw?.toString() ?? '') ?? 0;

double _toDouble(dynamic raw) => raw is double
    ? raw
    : raw is num
    ? raw.toDouble()
    : double.tryParse(raw?.toString() ?? '') ?? 0;

/// Gold valued at the given 24K rate; falls back to the row's last conversion.
int _goldValuePkr(Map<String, dynamic> row, double rate24kPerGram) {
  final grams = _toDouble(row['grams']);
  final karat = _toInt(row['karat']);
  if (grams > 0 && karat > 0 && rate24kPerGram > 0) {
    return (grams * (karat / 24.0) * rate24kPerGram).round();
  }
  return _toInt(row['amount']);
}

int _fxValuePkr(Map<String, dynamic> row) {
  final stored = _toInt(row['amount']);
  if (stored != 0) return stored;
  final units = _toDouble(row['units']);
  final rate = _toDouble(row['pkrRate']);
  return (units * rate).round();
}

/// Flattens the stored lists into dated, PKR-valued zakatable movements.
/// Holdings are valued at today's rate across the whole history, which is the
/// only rate the app keeps.
List<ZakatRow> readZakatRows({
  required List<Map<String, dynamic>> accountRows,
  required List<Map<String, dynamic>> investmentRows,
  required List<Map<String, dynamic>> savingsRows,
  required List<Map<String, dynamic>> receivableRows,
  required List<Map<String, dynamic>> payableRows,
  required double goldRate24kPerGramPkr,
}) {
  final dateFormat = DateFormat('dd-MMMM-yyyy');
  final rows = <ZakatRow>[];

  void addAll(
    List<Map<String, dynamic>> source,
    ZakatBucket bucket, {
    int Function(Map<String, dynamic> row)? valueOf,
    bool skipInvestment = false,
    bool skipThirdParty = false,
    bool negate = false,
    bool absolute = false,
  }) {
    for (final row in source) {
      if (skipInvestment && _isInvestmentRow(row)) continue;
      if (skipThirdParty && _isThirdPartyRow(row)) continue;
      final dateString = row['date']?.toString() ?? '';
      if (dateString.isEmpty) continue;
      final date = _parseDate(dateFormat, dateString);
      if (date == null) continue;
      var amount = valueOf != null ? valueOf(row) : _toInt(row['amount']);
      if (absolute) amount = amount.abs();
      if (negate) amount = -amount;
      if (amount == 0) continue;
      rows.add(ZakatRow(date: date, amount: amount, bucket: bucket));
    }
  }

  addAll(
    accountRows,
    ZakatBucket.cash,
    skipInvestment: true,
    skipThirdParty: true,
  );
  addAll(investmentRows, ZakatBucket.investment);
  addAll(
    savingsRows.where((row) {
      final holdingType = row['holdingType']?.toString() ?? '';
      return holdingType == 'gold';
    }).toList(),
    ZakatBucket.gold,
    valueOf: (row) => _goldValuePkr(row, goldRate24kPerGramPkr),
  );
  addAll(
    savingsRows.where((row) {
      final holdingType = row['holdingType']?.toString() ?? '';
      return holdingType == 'fx';
    }).toList(),
    ZakatBucket.currency,
    valueOf: _fxValuePkr,
  );
  addAll(
    savingsRows.where((row) {
      final holdingType = row['holdingType']?.toString() ?? '';
      return holdingType.isEmpty && !_isInvestmentRow(row);
    }).toList(),
    ZakatBucket.savings,
  );

  // A committee contribution is money owed back to you and a payout is money
  // already taken out, so each movement counts from its own date.
  for (final row in savingsRows) {
    if ((row['holdingType']?.toString() ?? '') != 'bc') continue;
    final entries = row['entries'];
    if (entries is List && entries.isNotEmpty) {
      for (final raw in entries) {
        if (raw is! Map) continue;
        final date = _parseDate(
          dateFormat,
          raw['date']?.toString() ?? '',
        );
        if (date == null) continue;
        final magnitude = _toInt(raw['amount']).abs();
        if (magnitude == 0) continue;
        final isPayout = (raw['type']?.toString() ?? '') == 'payout';
        rows.add(
          ZakatRow(
            date: date,
            amount: isPayout ? -magnitude : magnitude,
            bucket: ZakatBucket.bc,
          ),
        );
      }
      continue;
    }
    final date = _parseDate(dateFormat, row['date']?.toString() ?? '');
    final amount = _toInt(row['amount']);
    if (date == null || amount == 0) continue;
    rows.add(ZakatRow(date: date, amount: amount, bucket: ZakatBucket.bc));
  }

  addAll(receivableRows, ZakatBucket.receivable, absolute: true);
  addAll(payableRows, ZakatBucket.payable, absolute: true, negate: true);

  rows.sort((a, b) => a.date.compareTo(b.date));
  return rows;
}

DateTime? _parseDate(DateFormat format, String value) {
  try {
    return format.parse(value.split(' ').first);
  } catch (_) {
    return null;
  }
}

List<ZakatEvent> eventsFromRows(List<ZakatRow> rows) =>
    rows.map((row) => ZakatEvent(date: row.date, amount: row.amount)).toList();

Map<ZakatBucket, int> totalsByBucket(List<ZakatRow> rows) {
  final totals = <ZakatBucket, int>{};
  for (final bucket in ZakatBucket.values) {
    totals[bucket] = 0;
  }
  for (final row in rows) {
    totals[row.bucket] = (totals[row.bucket] ?? 0) + row.amount;
  }
  return totals;
}

BalanceSeries buildSeries(List<ZakatEvent> events) {
  final dates = <DateTime>[];
  final balances = <int>[];
  var running = 0;
  for (final event in events) {
    running += event.amount;
    dates.add(event.date);
    balances.add(running);
  }
  return BalanceSeries(dates, balances);
}

ZakatResult computeZakat({
  required List<ZakatRow> rows,
  required double goldRate24kPerGramPkr,
  required double silverRatePerTolaPkr,
  required DateTime today,
}) {
  // The silver standard is the lower of the two nisabs, so it is the one used
  // when gold and cash savings are held together.
  final silverNisab = silverNisabTola * silverRatePerTolaPkr;
  final goldNisab = goldNisabGrams * goldRate24kPerGramPkr;

  final events = eventsFromRows(rows);
  final series = buildSeries(events);
  final buckets = totalsByBucket(rows);
  final netNow = series.latest;

  final hawlEvents = eventsFromRows(
    rows.where((row) => hawlBuckets.contains(row.bucket)).toList(),
  );
  final hawlSeries = buildSeries(hawlEvents);
  final goldCashNow = hawlSeries.latest;

  DateTime? nisabReachedOn;
  DateTime? dueDate;
  if (silverNisab > 0) {
    for (var i = 0; i < hawlEvents.length; i++) {
      final before = i == 0 ? 0 : hawlSeries.balances[i - 1];
      final at = hawlSeries.balances[i];
      if (at < silverNisab || before >= silverNisab) continue;
      final candidateDue = hawlEvents[i].date.add(
        const Duration(days: lunarYearDays),
      );
      if (candidateDue.isAfter(today)) {
        // Year still running: hawl started, nothing due yet.
        nisabReachedOn = hawlEvents[i].date;
        dueDate = candidateDue;
        break;
      }
      // Hanafi needs nisab at both ends of the year, not in between.
      if (hawlSeries.balanceOn(candidateDue) >= silverNisab) {
        nisabReachedOn = hawlEvents[i].date;
        dueDate = candidateDue;
        break;
      }
    }
  }

  DateTime? lastDueDate;
  var completedYears = 0;
  var balanceOnDueDate = 0;
  var zakatDue = 0;
  if (dueDate != null && !dueDate.isAfter(today) && silverNisab > 0) {
    var anniversary = dueDate;
    while (true) {
      final next = anniversary.add(const Duration(days: lunarYearDays));
      if (next.isAfter(today) || hawlSeries.balanceOn(next) < silverNisab) {
        break;
      }
      anniversary = next;
      completedYears++;
    }
    lastDueDate = anniversary;
    completedYears++;
    balanceOnDueDate = series.balanceOn(anniversary);
    if (balanceOnDueDate >= silverNisab) {
      zakatDue = (balanceOnDueDate * zakatRate).round();
    }
  }

  return ZakatResult(
    silverNisabPkr: silverNisab,
    goldNisabPkr: goldNisab,
    buckets: buckets,
    series: series,
    hawlSeries: hawlSeries,
    goldCashNow: goldCashNow,
    nisabReachedOn: nisabReachedOn,
    dueDate: dueDate,
    lastDueDate: lastDueDate,
    completedYears: completedYears,
    balanceOnDueDate: balanceOnDueDate,
    zakatDue: zakatDue,
    netNow: netNow,
    zakatOnCurrentWealth: netNow > 0 ? (netNow * zakatRate).round() : 0,
    today: today,
  );
}
