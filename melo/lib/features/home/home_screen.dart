import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../providers/finance_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/melo_icons.dart';
import '../../core/widgets/balance_card.dart';
import '../../core/widgets/melo_motion.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/transaction_tile.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback? onOpenActivity;
  final VoidCallback? onOpenWallets;
  final VoidCallback? onOpenAddTransaction;
  final VoidCallback? onOpenTransfer;

  const HomeScreen({
    super.key,
    this.onOpenActivity,
    this.onOpenWallets,
    this.onOpenAddTransaction,
    this.onOpenTransfer,
  });

  @override
  Widget build(BuildContext context) {
    final data = context.watch<FinanceProvider>();
    final showSkeleton =
        data.isLoading && data.wallets.isEmpty && data.transactions.isEmpty;

    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        child: RefreshIndicator(
        color: AppColors.primary,
        backgroundColor: AppColors.surface,
        onRefresh: data.loadAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.black,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Melo Overview',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.4,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Your money, your control.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                MeloPressable(
                  onTap: data.isLoading ? null : data.loadAll,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: AnimatedSyncIcon(
                      spinning: data.isLoading,
                      color: AppColors.textPrimary,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            if (showSkeleton) ...[
              const MeloShimmerBox(height: 190, borderRadius: 26),
              const SizedBox(height: 16),
              const Row(
                children: [
                  Expanded(child: MeloShimmerBox(height: 98, borderRadius: 20)),
                  SizedBox(width: 12),
                  Expanded(child: MeloShimmerBox(height: 98, borderRadius: 20)),
                ],
              ),
              const SizedBox(height: 24),
              const MeloShimmerBox(height: 76, borderRadius: 18),
              const SizedBox(height: 10),
              const MeloShimmerBox(height: 76, borderRadius: 18),
            ] else ...[
              MeloReveal(
                delayMs: 0,
                child: BalanceCard(
                  balance: data.totalBalance,
                  walletCount: data.wallets.where((w) => w.isActive).length,
                  onAddTap: onOpenAddTransaction,
                  onTransferTap: onOpenTransfer,
                  onWalletsTap: onOpenWallets,
                ),
              ),

              const SizedBox(height: 16),

              MeloReveal(
                delayMs: 80,
                child: Row(
                  children: [
                    _SummaryStatCard(
                      title: 'Income',
                      amount: data.totalIncome,
                      icon: Icons.south_west_rounded,
                      accentColor: AppColors.income,
                      badgeBg: AppColors.emeraldSoft,
                      borderColor: AppColors.emeraldBorder,
                    ),
                    const SizedBox(width: 12),
                    _SummaryStatCard(
                      title: 'Expenses',
                      amount: data.totalExpenses,
                      icon: Icons.north_east_rounded,
                      accentColor: AppColors.expense,
                      badgeBg: AppColors.surfaceMuted,
                      borderColor: AppColors.border,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 26),

              MeloReveal(
                delayMs: 140,
                child: SectionHeader(
                  title: 'My wallets',
                  action: data.wallets.isNotEmpty ? 'Manage' : null,
                  onActionTap: onOpenWallets,
                ),
              ),

              const SizedBox(height: 12),

              if (data.wallets.isEmpty && !data.isLoading)
                _EmptyHomeCard(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'No wallets yet',
                  subtitle: 'Create your first wallet to start tracking ETB.',
                  actionLabel: 'Open wallets',
                  onTap: onOpenWallets,
                )
              else
                MeloReveal(
                  delayMs: 180,
                  child: SizedBox(
                    height: 122,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: data.wallets.take(6).length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final wallet = data.wallets[index];
                        final isDark = index.isEven;

                        return MeloPressable(
                          onTap: onOpenWallets,
                          child: Container(
                            width: 188,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: isDark
                                  ? LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: index % 4 == 0
                                          ? [AppColors.primary, AppColors.black]
                                          : [
                                              AppColors.black,
                                              AppColors.charcoal,
                                            ],
                                    )
                                  : null,
                              color: isDark ? null : AppColors.surface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isDark
                                    ? AppColors.emeraldAccent.withAlpha(60)
                                    : AppColors.border,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(7),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? Colors.white.withAlpha(20)
                                            : AppColors.emeraldSoft,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        MeloIcons.forWalletType(
                                          wallet.walletType,
                                        ),
                                        size: 16,
                                        color: isDark
                                            ? Colors.white
                                            : AppColors.primary,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      MeloIcons.walletTypeLabel(
                                        wallet.walletType,
                                      ).toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.7,
                                        color: isDark
                                            ? Colors.white60
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      wallet.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                        color: isDark
                                            ? Colors.white
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: AnimatedCurrencyText(
                                        amount: wallet.balance,
                                        style: AppTheme.monoStyle(
                                          fontSize: 15,
                                          color: isDark
                                              ? Colors.white
                                              : AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),

              const SizedBox(height: 26),

              MeloReveal(
                delayMs: 210,
                child: SectionHeader(
                  title: 'Recent activity',
                  action: data.transactions.isNotEmpty ? 'See all' : null,
                  onActionTap: onOpenActivity,
                ),
              ),

              const SizedBox(height: 12),

              if (data.transactions.isEmpty && !data.isLoading)
                _EmptyHomeCard(
                  icon: Icons.receipt_long_outlined,
                  title: 'No transactions yet',
                  subtitle: 'Tap New to record your first income or expense.',
                  actionLabel: 'Add transaction',
                  onTap: onOpenAddTransaction,
                )
              else
                ...data.transactions
                    .take(5)
                    .toList()
                    .asMap()
                    .entries
                    .map(
                      (entry) => MeloReveal(
                        delayMs: 230 + (entry.key * 40),
                        child: TransactionTile(transaction: entry.value),
                      ),
                    ),

              if (data.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.black,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      data.errorMessage!,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
      ),
    );
  }
}

class _SummaryStatCard extends StatelessWidget {
  final String title;
  final double amount;
  final IconData icon;
  final Color accentColor;
  final Color badgeBg;
  final Color borderColor;

  const _SummaryStatCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.accentColor,
    required this.badgeBg,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: borderColor),
                  ),
                  child: Icon(icon, color: accentColor, size: 17),
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: AnimatedCurrencyText(
                amount: amount,
                style: AppTheme.monoStyle(fontSize: 16, color: accentColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyHomeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback? onTap;

  const _EmptyHomeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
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
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (onTap != null)
            TextButton(onPressed: onTap, child: Text(actionLabel)),
        ],
      ),
    );
  }
}
