import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/melo_icons.dart';
import '../../core/widgets/melo_motion.dart';
import '../../core/widgets/transaction_tile.dart';
import '../../providers/finance_provider.dart';
import 'report_timeline.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  ReportPeriod _period = ReportPeriod.month;
  int _offset = 0;
  String _donutMode = 'expense';
  int? _touchedSliceIndex;
  int? _touchedBucketIndex;
  bool _showAllEntries = false;

  static const _periodOptions = [
    (period: ReportPeriod.day, label: 'Day'),
    (period: ReportPeriod.week, label: 'Week'),
    (period: ReportPeriod.month, label: 'Month'),
    (period: ReportPeriod.year, label: 'Year'),
  ];

  void _selectPeriod(ReportPeriod period) {
    if (_period == period && _offset == 0) return;
    HapticFeedback.selectionClick();
    setState(() {
      _period = period;
      _offset = 0;
      _touchedSliceIndex = null;
      _touchedBucketIndex = null;
      _showAllEntries = false;
    });
  }

  void _stepOffset(int delta) {
    final next = _offset + delta;
    if (next > 0) return;
    HapticFeedback.selectionClick();
    setState(() {
      _offset = next;
      _touchedSliceIndex = null;
      _touchedBucketIndex = null;
      _showAllEntries = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<FinanceProvider>();
    final snapshot = ReportTimelineBuilder.build(
      transactions: data.transactions,
      period: _period,
      offset: _offset,
    );

    final donutSlices = _donutMode == 'expense'
        ? snapshot.expenseCategories
        : snapshot.incomeCategories;
    final donutTotal = _donutMode == 'expense'
        ? snapshot.totalExpense
        : snapshot.totalIncome;
    final activeSliceIndex =
        _touchedSliceIndex != null && _touchedSliceIndex! < donutSlices.length
        ? _touchedSliceIndex
        : null;
    final selectedSlice = activeSliceIndex != null
        ? donutSlices[activeSliceIndex]
        : null;

    final activeBucketIndex =
        _touchedBucketIndex != null &&
            _touchedBucketIndex! < snapshot.buckets.length
        ? _touchedBucketIndex
        : null;
    final selectedBucket = activeBucketIndex != null
        ? snapshot.buckets[activeBucketIndex]
        : null;

    final savingsRate = snapshot.totalIncome > 0
        ? ((snapshot.netCashflow / snapshot.totalIncome) * 100).clamp(
            -999.0,
            100.0,
          )
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: MeloPressable(
              onTap: data.isLoading ? null : data.loadAll,
              child: Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: AnimatedSyncIcon(spinning: data.isLoading, size: 19),
              ),
            ),
          ),
        ],
      ),
      body: data.isLoading && data.transactions.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(18),
              children: const [
                MeloShimmerBox(height: 48, borderRadius: 16),
                SizedBox(height: 12),
                MeloShimmerBox(height: 164, borderRadius: 24),
                SizedBox(height: 16),
                MeloShimmerBox(height: 220, borderRadius: 24),
                SizedBox(height: 16),
                MeloShimmerBox(height: 180, borderRadius: 24),
              ],
            )
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: data.loadAll,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 108),
                children: [
                  // 1. Period Granularity Selector (Day / Week / Month / Year)
                  MeloReveal(
                    delayMs: 0,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: _periodOptions.map((option) {
                          final selected = _period == option.period;
                          return Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _selectPeriod(option.period),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.black
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  option.label,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: selected
                                        ? Colors.white
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 2. Period Stepper Bar (< Today / This Week / This Month / This Year >)
                  MeloReveal(
                    delayMs: 35,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          _PeriodArrowButton(
                            icon: Icons.chevron_left_rounded,
                            enabled: true,
                            onTap: () => _stepOffset(-1),
                          ),
                          Expanded(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              child: Column(
                                key: ValueKey('${_period.name}-$_offset'),
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        snapshot.label,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: -0.2,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      if (_offset < 0) ...[
                                        const SizedBox(width: 8),
                                        GestureDetector(
                                          onTap: () => _selectPeriod(_period),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.emeraldSoft,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: AppColors.emeraldBorder,
                                              ),
                                            ),
                                            child: const Text(
                                              'Current',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    snapshot.subtitle,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          _PeriodArrowButton(
                            icon: Icons.chevron_right_rounded,
                            enabled: _offset < 0,
                            onTap: () => _stepOffset(1),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 3. Hero Period Cashflow Card
                  MeloReveal(
                    delayMs: 65,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.forestDeep,
                            AppColors.primary,
                            AppColors.black,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: AppColors.emeraldAccent.withAlpha(70),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withAlpha(18),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${snapshot.label.toUpperCase()} CASHFLOW',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withAlpha(20),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  snapshot.totalIncome > 0
                                      ? 'Saved ${savingsRate.toStringAsFixed(0)}%'
                                      : '${snapshot.entryCount} ${snapshot.entryCount == 1 ? 'entry' : 'entries'}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Net balance change',
                            style: TextStyle(
                              color: Colors.white.withAlpha(165),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: AnimatedCurrencyText(
                              amount: snapshot.netCashflow,
                              prefix: snapshot.netCashflow > 0 ? '+' : '',
                              style: AppTheme.monoStyle(
                                fontSize: 26,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              _ReportMiniMetric(
                                label: 'Spent (${snapshot.expenseCount})',
                                amount: snapshot.totalExpense,
                                icon: Icons.north_east_rounded,
                              ),
                              const SizedBox(width: 12),
                              _ReportMiniMetric(
                                label: 'Received (${snapshot.incomeCount})',
                                amount: snapshot.totalIncome,
                                icon: Icons.south_west_rounded,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 4. Period Rhythm Bar Chart (Income vs Expense across sub-periods)
                  MeloReveal(
                    delayMs: 95,
                    child: _TimelineBarChartCard(
                      snapshot: snapshot,
                      selectedIndex: activeBucketIndex,
                      selectedBucket: selectedBucket,
                      onSelectBucket: (idx) {
                        setState(() {
                          _touchedBucketIndex =
                              _touchedBucketIndex == idx ? null : idx;
                        });
                      },
                    ),
                  ),

                  const SizedBox(height: 16),

                  if (snapshot.entryCount == 0)
                    MeloReveal(
                      delayMs: 120,
                      child: Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                color: AppColors.emeraldSoft,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Icon(
                                Icons.calendar_today_rounded,
                                size: 26,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'No activity for ${snapshot.label.toLowerCase()}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Use the arrows above to browse earlier periods or log new transactions.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    // 5. Interactive Category Donut Card (Switch between Spent on & Got from)
                    MeloReveal(
                      delayMs: 120,
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _donutMode == 'expense'
                                        ? 'Where money went'
                                        : 'Where money came from',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceMuted,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _MiniToggleChip(
                                        label: 'Spent',
                                        selected: _donutMode == 'expense',
                                        onTap: () => setState(() {
                                          _donutMode = 'expense';
                                          _touchedSliceIndex = null;
                                        }),
                                      ),
                                      _MiniToggleChip(
                                        label: 'Income',
                                        selected: _donutMode == 'income',
                                        onTap: () => setState(() {
                                          _donutMode = 'income';
                                          _touchedSliceIndex = null;
                                        }),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            if (donutSlices.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 28,
                                ),
                                child: Text(
                                  _donutMode == 'expense'
                                      ? 'No expenses recorded in ${snapshot.label.toLowerCase()}.'
                                      : 'No income recorded in ${snapshot.label.toLowerCase()}.',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              )
                            else ...[
                              SizedBox(
                                height: 228,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    PieChart(
                                      duration: const Duration(
                                        milliseconds: 380,
                                      ),
                                      curve: Curves.easeOutCubic,
                                      PieChartData(
                                        pieTouchData: PieTouchData(
                                          touchCallback:
                                              (event, pieTouchResponse) {
                                                if (!event
                                                    .isInterestedForInteractions) {
                                                  return;
                                                }
                                                final touched =
                                                    pieTouchResponse
                                                        ?.touchedSection
                                                        ?.touchedSectionIndex;
                                                if (touched != null &&
                                                    touched >= 0 &&
                                                    touched <
                                                        donutSlices.length) {
                                                  setState(() {
                                                    _touchedSliceIndex =
                                                        _touchedSliceIndex ==
                                                            touched
                                                        ? null
                                                        : touched;
                                                  });
                                                }
                                              },
                                        ),
                                        sectionsSpace: 3,
                                        centerSpaceRadius: 58,
                                        sections: donutSlices
                                            .asMap()
                                            .entries
                                            .map((entry) {
                                              final isSelected =
                                                  activeSliceIndex == entry.key;
                                              final color = AppColors
                                                  .chartPalette[entry.key %
                                                  AppColors
                                                      .chartPalette
                                                      .length];
                                              final pct =
                                                  entry.value.percentage * 100;

                                              return PieChartSectionData(
                                                value: entry.value.amount,
                                                color: color,
                                                radius: isSelected ? 56 : 45,
                                                title: pct >= 9
                                                    ? '${pct.toStringAsFixed(0)}%'
                                                    : '',
                                                titleStyle: const TextStyle(
                                                  fontFamily: 'JetBrainsMono',
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.white,
                                                ),
                                              );
                                            })
                                            .toList(),
                                      ),
                                    ),
                                    AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 220,
                                      ),
                                      child: SizedBox(
                                        width: 108,
                                        key: ValueKey(
                                          selectedSlice?.name ??
                                              'total-$_donutMode-${_period.name}-$_offset',
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              selectedSlice?.name ??
                                                  (_donutMode == 'expense'
                                                      ? 'Total spent'
                                                      : 'Total received'),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                CurrencyFormatter.format(
                                                  selectedSlice?.amount ??
                                                      donutTotal,
                                                ),
                                                style: AppTheme.monoStyle(
                                                  fontSize: 14,
                                                  color: AppColors.black,
                                                ),
                                              ),
                                            ),
                                            if (selectedSlice != null) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                '${(selectedSlice.percentage * 100).toStringAsFixed(1)}%',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.primary,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Tap any slice to inspect exact share',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // 6. Always show BOTH "What I spent on" AND "What I got money from"
                    _CategoryBreakdownSection(
                      title: 'What I spent on',
                      emptyText:
                          'No expenses recorded for ${snapshot.label.toLowerCase()}.',
                      totalAmount: snapshot.totalExpense,
                      slices: snapshot.expenseCategories,
                      isIncome: false,
                      selectedIndex: _donutMode == 'expense'
                          ? activeSliceIndex
                          : null,
                      onTapSlice: (idx) {
                        setState(() {
                          _donutMode = 'expense';
                          _touchedSliceIndex =
                              _touchedSliceIndex == idx ? null : idx;
                        });
                      },
                    ),

                    const SizedBox(height: 18),

                    _CategoryBreakdownSection(
                      title: 'What I got money from',
                      emptyText:
                          'No income recorded for ${snapshot.label.toLowerCase()}.',
                      totalAmount: snapshot.totalIncome,
                      slices: snapshot.incomeCategories,
                      isIncome: true,
                      selectedIndex: _donutMode == 'income'
                          ? activeSliceIndex
                          : null,
                      onTapSlice: (idx) {
                        setState(() {
                          _donutMode = 'income';
                          _touchedSliceIndex =
                              _touchedSliceIndex == idx ? null : idx;
                        });
                      },
                    ),

                    if (snapshot.walletFlows.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _WalletFlowSection(flows: snapshot.walletFlows),
                    ],

                    const SizedBox(height: 18),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${snapshot.label} entries (${snapshot.periodTransactions.length})',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.3,
                          ),
                        ),
                        if (snapshot.periodTransactions.length > 6)
                          TextButton(
                            onPressed: () => setState(
                              () => _showAllEntries = !_showAllEntries,
                            ),
                            child: Text(
                              _showAllEntries ? 'Show less' : 'Show all',
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...(_showAllEntries
                            ? snapshot.periodTransactions
                            : snapshot.periodTransactions.take(6))
                        .map(
                          (item) => TransactionTile(
                            transaction: item,
                            subtitle:
                                '${item.walletName}${item.categoryName != null ? ' • ${item.categoryName}' : ''} • ${item.transactionDate.toLocal().toString().substring(0, 16)}',
                          ),
                        ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _PeriodArrowButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _PeriodArrowButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MeloPressable(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: enabled ? AppColors.surfaceMuted : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          size: 22,
          color: enabled ? AppColors.textPrimary : AppColors.border,
        ),
      ),
    );
  }
}

class _MiniToggleChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MiniToggleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!selected) HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.black : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _TimelineBarChartCard extends StatelessWidget {
  final ReportSnapshot snapshot;
  final int? selectedIndex;
  final ReportBucket? selectedBucket;
  final ValueChanged<int> onSelectBucket;

  const _TimelineBarChartCard({
    required this.snapshot,
    required this.selectedIndex,
    required this.selectedBucket,
    required this.onSelectBucket,
  });

  @override
  Widget build(BuildContext context) {
    double maxY = 0;
    for (final bucket in snapshot.buckets) {
      if (bucket.maxAmount > maxY) maxY = bucket.maxAmount;
    }
    final chartMaxY = maxY > 0 ? maxY * 1.2 : 100.0;
    final rodWidth = snapshot.buckets.length >= 10 ? 5.5 : 8.5;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Cashflow timeline',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              const _LegendDot(color: AppColors.primaryLight, label: 'In'),
              const SizedBox(width: 10),
              const _LegendDot(color: AppColors.black, label: 'Out'),
            ],
          ),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: selectedBucket == null
                ? const Align(
                    key: ValueKey('hint'),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Tap a bar to inspect that interval',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                : Container(
                    key: ValueKey(selectedBucket!.fullLabel),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.emeraldBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            selectedBucket!.fullLabel,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        Text(
                          '+${CurrencyFormatter.format(selectedBucket!.income)}',
                          style: AppTheme.monoStyle(
                            fontSize: 11.5,
                            color: AppColors.income,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '-${CurrencyFormatter.format(selectedBucket!.expense)}',
                          style: AppTheme.monoStyle(
                            fontSize: 11.5,
                            color: AppColors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 170,
            child: BarChart(
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeOutCubic,
              BarChartData(
                maxY: chartMaxY,
                minY: 0,
                alignment: BarChartAlignment.spaceAround,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: chartMaxY / 4,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: AppColors.border,
                    strokeWidth: 1,
                    dashArray: [4, 4],
                  ),
                ),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => Colors.transparent,
                    tooltipPadding: EdgeInsets.zero,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) => null,
                  ),
                  touchCallback: (event, response) {
                    if (!event.isInterestedForInteractions) return;
                    final idx = response?.spot?.touchedBarGroupIndex;
                    if (idx != null &&
                        idx >= 0 &&
                        idx < snapshot.buckets.length) {
                      onSelectBucket(idx);
                    }
                  },
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= snapshot.buckets.length) {
                          return const SizedBox.shrink();
                        }
                        final isSelected = selectedIndex == idx;
                        return SideTitleWidget(
                          meta: meta,
                          space: 6,
                          child: Text(
                            snapshot.buckets[idx].label,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: snapshot.buckets.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final bucket = entry.value;
                  final isDimmed =
                      selectedIndex != null && selectedIndex != idx;

                  return BarChartGroupData(
                    x: idx,
                    barsSpace: 3,
                    barRods: [
                      BarChartRodData(
                        toY: bucket.income,
                        width: rodWidth,
                        color: isDimmed
                            ? AppColors.primaryLight.withAlpha(80)
                            : AppColors.primaryLight,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(5),
                        ),
                      ),
                      BarChartRodData(
                        toY: bucket.expense,
                        width: rodWidth,
                        color: isDimmed
                            ? AppColors.black.withAlpha(70)
                            : AppColors.black,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(5),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _CategoryBreakdownSection extends StatelessWidget {
  final String title;
  final String emptyText;
  final double totalAmount;
  final List<ReportCategorySlice> slices;
  final bool isIncome;
  final int? selectedIndex;
  final ValueChanged<int> onTapSlice;

  const _CategoryBreakdownSection({
    required this.title,
    required this.emptyText,
    required this.totalAmount,
    required this.slices,
    required this.isIncome,
    required this.selectedIndex,
    required this.onTapSlice,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            Text(
              CurrencyFormatter.format(totalAmount),
              style: AppTheme.monoStyle(
                fontSize: 14,
                color: isIncome ? AppColors.income : AppColors.black,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (slices.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              emptyText,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          )
        else
          ...slices.asMap().entries.map((item) {
            final idx = item.key;
            final slice = item.value;
            final swatch = isIncome
                ? (idx.isEven ? AppColors.primary : AppColors.primaryLight)
                : AppColors.chartPalette[idx % AppColors.chartPalette.length];
            final isSelected = selectedIndex == idx;

            return MeloPressable(
              onTap: () => onTapSlice(idx),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.emeraldSoft
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.border,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: swatch,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            MeloIcons.forCategory(
                              slice.name,
                              isCredit: isIncome,
                            ),
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                slice.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14.5,
                                ),
                              ),
                              Text(
                                '${slice.count} ${slice.count == 1 ? 'entry' : 'entries'}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${isIncome ? '+' : '-'}${CurrencyFormatter.format(slice.amount)}',
                              style: AppTheme.monoStyle(
                                fontSize: 13.5,
                                color: isIncome
                                    ? AppColors.income
                                    : AppColors.black,
                              ),
                            ),
                            Text(
                              '${(slice.percentage * 100).toStringAsFixed(1)}%',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: slice.percentage),
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutCubic,
                        builder: (context, val, _) {
                          return LinearProgressIndicator(
                            value: val,
                            minHeight: 6,
                            backgroundColor: AppColors.surfaceMuted,
                            color: swatch,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _WalletFlowSection extends StatelessWidget {
  final List<ReportWalletFlow> flows;

  const _WalletFlowSection({required this.flows});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Wallets used',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: flows.asMap().entries.map((entry) {
              final idx = entry.key;
              final flow = entry.value;
              return Column(
                children: [
                  if (idx > 0) const Divider(indent: 62),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.emeraldSoft,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 18,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                flow.walletName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                '${flow.count} ${flow.count == 1 ? 'entry' : 'entries'}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (flow.received > 0)
                              Text(
                                '+${CurrencyFormatter.format(flow.received)}',
                                style: AppTheme.monoStyle(
                                  fontSize: 12.5,
                                  color: AppColors.income,
                                ),
                              ),
                            if (flow.spent > 0)
                              Text(
                                '-${CurrencyFormatter.format(flow.spent)}',
                                style: AppTheme.monoStyle(
                                  fontSize: 12.5,
                                  color: AppColors.black,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _ReportMiniMetric extends StatelessWidget {
  final String label;
  final double amount;
  final IconData icon;

  const _ReportMiniMetric({
    required this.label,
    required this.amount,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(16),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withAlpha(24)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 13, color: Colors.white70),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withAlpha(175),
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: AnimatedCurrencyText(
                amount: amount,
                style: AppTheme.monoStyle(
                  fontSize: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
