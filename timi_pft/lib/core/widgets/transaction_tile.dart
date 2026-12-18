import 'package:flutter/material.dart';
import '../../app/theme/app_theme.dart';
import '../../data/models/transaction_model.dart';
import '../constants/app_colors.dart';
import '../utils/currency_formatter.dart';
import '../utils/melo_icons.dart';
import 'melo_motion.dart';

class TransactionTile extends StatelessWidget {
  final TransactionModel transaction;
  final String? subtitle;
  final EdgeInsetsGeometry? contentPadding;
  final bool showCard;

  const TransactionTile({
    super.key,
    required this.transaction,
    this.subtitle,
    this.contentPadding,
    this.showCard = true,
  });

  bool get _isOpening => transaction.transactionType == 'opening';

  bool get _isCredit =>
      transaction.transactionType == 'income' || _isOpening;

  @override
  Widget build(BuildContext context) {
    final accentColor = _isCredit ? AppColors.income : AppColors.expense;
    final badgeBg = _isCredit ? AppColors.emeraldSoft : AppColors.surfaceMuted;
    final prefix = _isCredit ? '+' : '-';

    final title = transaction.description.isEmpty
        ? (transaction.categoryName ??
              (_isOpening ? 'Opening Balance' : transaction.transactionType))
        : transaction.description;

    final subtitleText =
        subtitle ??
        (transaction.categoryName?.isNotEmpty == true
            ? '${transaction.walletName} • ${transaction.categoryName}'
            : transaction.walletName);

    final icon = MeloIcons.forCategory(
      transaction.categoryName,
      isCredit: _isCredit,
      isOpening: _isOpening,
    );

    final row = Padding(
      padding:
          contentPadding ??
          const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _isCredit ? AppColors.emeraldBorder : AppColors.border,
              ),
            ),
            child: Icon(icon, color: accentColor, size: 20),
          ),
          const SizedBox(width: 14),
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
                  subtitleText,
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
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$prefix${CurrencyFormatter.format(transaction.amount)}',
                style: AppTheme.monoStyle(
                  fontSize: 13.5,
                  color: accentColor,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _isOpening
                      ? 'OPENING'
                      : (_isCredit ? 'IN' : 'OUT'),
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                    color: accentColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (!showCard) return row;

    return MeloPressable(
      pressedScale: 0.985,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: row,
      ),
    );
  }
}
