import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/widgets/melo_motion.dart';
import '../../core/widgets/transaction_tile.dart';
import '../../data/models/transfer_model.dart';
import '../../providers/finance_provider.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _filter = 'all';

  static const _filters = [
    (key: 'all', label: 'All'),
    (key: 'expense', label: 'Expenses'),
    (key: 'income', label: 'Income'),
    (key: 'opening', label: 'Opening'),
    (key: 'transfer', label: 'Transfers'),
  ];

  @override
  Widget build(BuildContext context) {
    final data = context.watch<FinanceProvider>();
    final isTransferTab = _filter == 'transfer';

    final filtered = isTransferTab
        ? const []
        : (_filter == 'all'
              ? data.transactions
              : data.transactions
                    .where((t) => t.transactionType == _filter)
                    .toList());

    final transfers = isTransferTab ? data.transfers : const <TransferModel>[];

    final filteredTotal = isTransferTab
        ? transfers.fold<double>(0, (sum, item) => sum + item.totalDeducted)
        : filtered.fold<double>(0, (sum, item) => sum + item.amount);
    final entryCount = isTransferTab ? transfers.length : filtered.length;
    final hasEntries = entryCount > 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity'),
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
                child: AnimatedSyncIcon(
                  spinning: data.isLoading,
                  size: 19,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final item = _filters[index];
                final selected = _filter == item.key;

                return MeloPressable(
                  onTap: () => setState(() => _filter = item.key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.black : AppColors.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: selected ? AppColors.black : AppColors.border,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        item.label,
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
              },
            ),
          ),
          if (hasEntries)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.emeraldBorder),
                ),
                child: Row(
                  children: [
                    Text(
                      '$entryCount ${entryCount == 1 ? 'entry' : 'entries'}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      CurrencyFormatter.format(filteredTotal),
                      style: AppTheme.monoStyle(
                        fontSize: 13,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: data.isLoading &&
                    data.transactions.isEmpty &&
                    data.transfers.isEmpty
                ? ListView.separated(
                    padding: const EdgeInsets.all(18),
                    itemCount: 5,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, __) =>
                        const MeloShimmerBox(height: 76, borderRadius: 18),
                  )
                : data.errorMessage != null &&
                      data.transactions.isEmpty &&
                      data.transfers.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        data.errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                : !hasEntries
                ? RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: data.loadAll,
                    child: ListView(
                      padding: const EdgeInsets.all(32),
                      children: [
                        const SizedBox(height: 60),
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppColors.emeraldSoft,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(
                            Icons.receipt_long_rounded,
                            size: 30,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _filter == 'all'
                              ? 'No transactions yet'
                              : isTransferTab
                              ? 'No transfers yet'
                              : 'No $_filter entries',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Pull down to refresh or tap New to log an entry.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: data.loadAll,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: ListView.builder(
                        key: ValueKey(_filter),
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 100),
                        itemCount: entryCount,
                        itemBuilder: (context, index) {
                          if (isTransferTab) {
                            final transfer = transfers[index];
                            return MeloReveal(
                              delayMs: index < 8 ? index * 30 : 0,
                              child: _TransferTile(transfer: transfer),
                            );
                          }
                          final item = filtered[index];
                          return MeloReveal(
                            delayMs: index < 8 ? index * 30 : 0,
                            child: TransactionTile(
                              transaction: item,
                              subtitle:
                                  '${item.walletName} • ${item.transactionDate.toLocal().toString().substring(0, 16)}',
                            ),
                          );
                        },
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _TransferTile extends StatelessWidget {
  final TransferModel transfer;

  const _TransferTile({required this.transfer});

  @override
  Widget build(BuildContext context) {
    final title = transfer.description.isNotEmpty
        ? transfer.description
        : '${transfer.fromWalletName} → ${transfer.toWalletName}';
    final dateText = transfer.transferDate.toLocal().toString().substring(
      0,
      16,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.emeraldSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.swap_horiz_rounded,
              color: AppColors.primary,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${transfer.fromWalletName} → ${transfer.toWalletName} • $dateText',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                CurrencyFormatter.format(transfer.amount),
                style: AppTheme.monoStyle(fontSize: 14, color: AppColors.black),
              ),
              if (transfer.fee > 0) ...[
                const SizedBox(height: 2),
                Text(
                  'Fee ${CurrencyFormatter.format(transfer.fee)}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.expense,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
