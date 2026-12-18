import 'package:intl/intl.dart';

import '../../data/models/transaction_model.dart';

enum ReportPeriod { day, week, month, year }

class ReportBucket {
  final String label;
  final String fullLabel;
  final double income;
  final double expense;
  final int count;

  const ReportBucket({
    required this.label,
    required this.fullLabel,
    required this.income,
    required this.expense,
    required this.count,
  });

  double get maxAmount => income > expense ? income : expense;
}

class ReportCategorySlice {
  final String name;
  final double amount;
  final int count;
  final double percentage;

  const ReportCategorySlice({
    required this.name,
    required this.amount,
    required this.count,
    required this.percentage,
  });
}

class ReportWalletFlow {
  final String walletName;
  final double spent;
  final double received;
  final int count;

  const ReportWalletFlow({
    required this.walletName,
    required this.spent,
    required this.received,
    required this.count,
  });
}

class ReportSnapshot {
  final ReportPeriod period;
  final int offset;
  final DateTime start;
  final DateTime end;
  final String label;
  final String subtitle;
  final double totalExpense;
  final double totalIncome;
  final int expenseCount;
  final int incomeCount;
  final List<ReportBucket> buckets;
  final List<ReportCategorySlice> expenseCategories;
  final List<ReportCategorySlice> incomeCategories;
  final List<ReportWalletFlow> walletFlows;
  final List<TransactionModel> periodTransactions;

  const ReportSnapshot({
    required this.period,
    required this.offset,
    required this.start,
    required this.end,
    required this.label,
    required this.subtitle,
    required this.totalExpense,
    required this.totalIncome,
    required this.expenseCount,
    required this.incomeCount,
    required this.buckets,
    required this.expenseCategories,
    required this.incomeCategories,
    required this.walletFlows,
    required this.periodTransactions,
  });

  double get netCashflow => totalIncome - totalExpense;
  int get entryCount => expenseCount + incomeCount;
}

class ReportTimelineBuilder {
  ReportTimelineBuilder._();

  static const _monthLetters = [
    'J',
    'F',
    'M',
    'A',
    'M',
    'J',
    'J',
    'A',
    'S',
    'O',
    'N',
    'D',
  ];

  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const _dayPartLabels = ['Night', 'Morn', 'Aft', 'Eve'];
  static const _dayPartFullLabels = [
    'Night (00–06)',
    'Morning (06–12)',
    'Afternoon (12–18)',
    'Evening (18–24)',
  ];

  static const _weekdayShort = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static ReportSnapshot build({
    required List<TransactionModel> transactions,
    required ReportPeriod period,
    int offset = 0,
    DateTime? now,
  }) {
    final safeOffset = offset > 0 ? 0 : offset;
    final ref = (now ?? DateTime.now()).toLocal();

    late final DateTime start;
    late final DateTime end;
    late final String label;
    late final String subtitle;

    switch (period) {
      case ReportPeriod.day:
        start = DateTime(ref.year, ref.month, ref.day + safeOffset);
        end = DateTime(start.year, start.month, start.day + 1);
        if (safeOffset == 0) {
          label = 'Today';
        } else if (safeOffset == -1) {
          label = 'Yesterday';
        } else {
          label = DateFormat('EEE, MMM d').format(start);
        }
        subtitle = DateFormat('EEEE, MMM d, y').format(start);
      case ReportPeriod.week:
        final currentMonday = DateTime(
          ref.year,
          ref.month,
          ref.day - (ref.weekday - 1),
        );
        start = DateTime(
          currentMonday.year,
          currentMonday.month,
          currentMonday.day + (safeOffset * 7),
        );
        end = DateTime(start.year, start.month, start.day + 7);
        final lastDay = DateTime(end.year, end.month, end.day - 1);
        if (safeOffset == 0) {
          label = 'This Week';
        } else if (safeOffset == -1) {
          label = 'Last Week';
        } else {
          label =
              '${DateFormat('MMM d').format(start)} – ${DateFormat('MMM d').format(lastDay)}';
        }
        subtitle =
            '${DateFormat('MMM d').format(start)} – ${DateFormat('MMM d, y').format(lastDay)}';
      case ReportPeriod.month:
        start = DateTime(ref.year, ref.month + safeOffset, 1);
        end = DateTime(start.year, start.month + 1, 1);
        if (safeOffset == 0) {
          label = 'This Month';
        } else if (safeOffset == -1) {
          label = 'Last Month';
        } else {
          label = DateFormat('MMM y').format(start);
        }
        subtitle = DateFormat('MMMM y').format(start);
      case ReportPeriod.year:
        start = DateTime(ref.year + safeOffset, 1, 1);
        end = DateTime(start.year + 1, 1, 1);
        if (safeOffset == 0) {
          label = 'This Year';
        } else if (safeOffset == -1) {
          label = 'Last Year';
        } else {
          label = '${start.year}';
        }
        subtitle = 'Jan – Dec ${start.year}';
    }

    final bucketDefs = _buildBucketDefinitions(period, start, end);
    final bucketIncome = List<double>.filled(bucketDefs.length, 0);
    final bucketExpense = List<double>.filled(bucketDefs.length, 0);
    final bucketCount = List<int>.filled(bucketDefs.length, 0);

    final expenseCatAmounts = <String, double>{};
    final expenseCatCounts = <String, int>{};
    final incomeCatAmounts = <String, double>{};
    final incomeCatCounts = <String, int>{};

    final walletSpent = <String, double>{};
    final walletReceived = <String, double>{};
    final walletCounts = <String, int>{};

    final periodTransactions = <TransactionModel>[];

    double totalExpense = 0;
    double totalIncome = 0;
    int expenseCount = 0;
    int incomeCount = 0;

    for (final tx in transactions) {
      if (tx.transactionType != 'expense' && tx.transactionType != 'income') {
        continue;
      }

      final localDate = tx.transactionDate.toLocal();
      if (localDate.isBefore(start) || !localDate.isBefore(end)) {
        continue;
      }

      periodTransactions.add(tx);
      final isExpense = tx.transactionType == 'expense';
      final category = (tx.categoryName != null && tx.categoryName!.isNotEmpty)
          ? tx.categoryName!
          : 'Other';
      final wallet = tx.walletName.isNotEmpty ? tx.walletName : 'Wallet';
      final bucketIdx = _bucketIndex(period, localDate, bucketDefs.length);

      if (isExpense) {
        totalExpense += tx.amount;
        expenseCount++;
        bucketExpense[bucketIdx] += tx.amount;
        expenseCatAmounts.update(
          category,
          (v) => v + tx.amount,
          ifAbsent: () => tx.amount,
        );
        expenseCatCounts.update(category, (v) => v + 1, ifAbsent: () => 1);
        walletSpent.update(
          wallet,
          (v) => v + tx.amount,
          ifAbsent: () => tx.amount,
        );
      } else {
        totalIncome += tx.amount;
        incomeCount++;
        bucketIncome[bucketIdx] += tx.amount;
        incomeCatAmounts.update(
          category,
          (v) => v + tx.amount,
          ifAbsent: () => tx.amount,
        );
        incomeCatCounts.update(category, (v) => v + 1, ifAbsent: () => 1);
        walletReceived.update(
          wallet,
          (v) => v + tx.amount,
          ifAbsent: () => tx.amount,
        );
      }

      bucketCount[bucketIdx]++;
      walletCounts.update(wallet, (v) => v + 1, ifAbsent: () => 1);
    }

    periodTransactions.sort(
      (a, b) => b.transactionDate.compareTo(a.transactionDate),
    );

    final buckets = List<ReportBucket>.generate(bucketDefs.length, (i) {
      return ReportBucket(
        label: bucketDefs[i].shortLabel,
        fullLabel: bucketDefs[i].fullLabel,
        income: bucketIncome[i],
        expense: bucketExpense[i],
        count: bucketCount[i],
      );
    });

    final expenseCategories = _toCategorySlices(
      expenseCatAmounts,
      expenseCatCounts,
      totalExpense,
    );
    final incomeCategories = _toCategorySlices(
      incomeCatAmounts,
      incomeCatCounts,
      totalIncome,
    );

    final allWallets = <String>{...walletSpent.keys, ...walletReceived.keys};
    final walletFlows = allWallets.map((name) {
      return ReportWalletFlow(
        walletName: name,
        spent: walletSpent[name] ?? 0,
        received: walletReceived[name] ?? 0,
        count: walletCounts[name] ?? 0,
      );
    }).toList()
      ..sort(
        (a, b) => (b.spent + b.received).compareTo(a.spent + a.received),
      );

    return ReportSnapshot(
      period: period,
      offset: safeOffset,
      start: start,
      end: end,
      label: label,
      subtitle: subtitle,
      totalExpense: totalExpense,
      totalIncome: totalIncome,
      expenseCount: expenseCount,
      incomeCount: incomeCount,
      buckets: buckets,
      expenseCategories: expenseCategories,
      incomeCategories: incomeCategories,
      walletFlows: walletFlows,
      periodTransactions: periodTransactions,
    );
  }

  static List<({String shortLabel, String fullLabel})> _buildBucketDefinitions(
    ReportPeriod period,
    DateTime start,
    DateTime end,
  ) {
    switch (period) {
      case ReportPeriod.day:
        return List.generate(4, (i) {
          return (
            shortLabel: _dayPartLabels[i],
            fullLabel: _dayPartFullLabels[i],
          );
        });
      case ReportPeriod.week:
        return List.generate(7, (i) {
          final day = DateTime(start.year, start.month, start.day + i);
          return (
            shortLabel: _weekdayShort[i],
            fullLabel: DateFormat('EEE, MMM d').format(day),
          );
        });
      case ReportPeriod.month:
        final daysInMonth = DateTime(end.year, end.month, end.day - 1).day;
        final weekCount = ((daysInMonth - 1) ~/ 7) + 1;
        return List.generate(weekCount, (i) {
          final fromDay = (i * 7) + 1;
          final toDay = ((i + 1) * 7) > daysInMonth
              ? daysInMonth
              : (i + 1) * 7;
          final monthShort = DateFormat('MMM').format(start);
          return (
            shortLabel: 'W${i + 1}',
            fullLabel: '$monthShort $fromDay–$toDay',
          );
        });
      case ReportPeriod.year:
        return List.generate(12, (i) {
          return (
            shortLabel: _monthLetters[i],
            fullLabel: '${_monthNames[i]} ${start.year}',
          );
        });
    }
  }

  static int _bucketIndex(
    ReportPeriod period,
    DateTime localDate,
    int bucketLength,
  ) {
    switch (period) {
      case ReportPeriod.day:
        return (localDate.hour ~/ 6).clamp(0, bucketLength - 1);
      case ReportPeriod.week:
        return (localDate.weekday - 1).clamp(0, bucketLength - 1);
      case ReportPeriod.month:
        return ((localDate.day - 1) ~/ 7).clamp(0, bucketLength - 1);
      case ReportPeriod.year:
        return (localDate.month - 1).clamp(0, bucketLength - 1);
    }
  }

  static List<ReportCategorySlice> _toCategorySlices(
    Map<String, double> amounts,
    Map<String, int> counts,
    double total,
  ) {
    final entries = amounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return entries.map((entry) {
      return ReportCategorySlice(
        name: entry.key,
        amount: entry.value,
        count: counts[entry.key] ?? 0,
        percentage: total > 0 ? entry.value / total : 0.0,
      );
    }).toList();
  }
}
