import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/melo_icons.dart';
import '../../core/widgets/melo_motion.dart';
import '../../data/models/wallet_model.dart';
import '../../providers/finance_provider.dart';
import 'add_wallet_screen.dart';

class WalletsScreen extends StatelessWidget {
  const WalletsScreen({super.key});

  void _openAddWallet(BuildContext context) {
    Navigator.push(
      context,
      MeloPageRoute(builder: (_) => const AddWalletScreen()),
    );
  }

  void _openEditWallet(BuildContext context, WalletModel wallet) {
    Navigator.push(
      context,
      MeloPageRoute(builder: (_) => AddWalletScreen(wallet: wallet)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<FinanceProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My wallets'),
        actions: [
          MeloPressable(
            onTap: () => _openAddWallet(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.add_rounded, color: Colors.white, size: 18),
                  SizedBox(width: 4),
                  Text(
                    'Add',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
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
      body: data.isLoading && data.wallets.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(18),
              children: const [
                MeloShimmerBox(height: 112, borderRadius: 22),
                SizedBox(height: 16),
                MeloShimmerBox(height: 120, borderRadius: 22),
                SizedBox(height: 12),
                MeloShimmerBox(height: 120, borderRadius: 22),
              ],
            )
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: data.loadAll,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 100),
                children: [
                  MeloReveal(
                    delayMs: 0,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.black, AppColors.forestDeep],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: AppColors.emeraldAccent.withAlpha(70),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'TOTAL WALLET LIQUIDITY',
                                  style: TextStyle(
                                    color: Colors.white.withAlpha(165),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: AnimatedCurrencyText(
                                    amount: data.totalBalance,
                                    style: AppTheme.monoStyle(
                                      fontSize: 25,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withAlpha(18),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Colors.white.withAlpha(28),
                              ),
                            ),
                            child: Text(
                              '${data.wallets.length} total',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (data.wallets.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(22),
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
                              Icons.account_balance_wallet_outlined,
                              color: AppColors.primary,
                              size: 28,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Create your first wallet',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Organize Cash, Bank accounts, and Mobile Money in ETB.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 18),
                          ElevatedButton.icon(
                            onPressed: () => _openAddWallet(context),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Add wallet'),
                          ),
                        ],
                      ),
                    )
                  else
                    ...data.wallets.asMap().entries.map(
                      (entry) => MeloReveal(
                        delayMs: 60 + (entry.key * 50),
                        child: _WalletCard(
                          wallet: entry.value,
                          index: entry.key,
                          onEdit: () => _openEditWallet(context, entry.value),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _WalletCard extends StatelessWidget {
  final WalletModel wallet;
  final int index;
  final VoidCallback onEdit;

  const _WalletCard({
    required this.wallet,
    required this.index,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDarkGreen = wallet.walletType == 'mobile_money';
    final bool isBlack =
        wallet.walletType == 'bank' ||
        (wallet.walletType == 'other' && index.isOdd);
    final bool isDark = isDarkGreen || isBlack;

    final List<Color> gradientColors = isDarkGreen
        ? [AppColors.primaryLight, AppColors.forestDeep]
        : [AppColors.charcoal, AppColors.black];

    final textColor = isDark ? Colors.white : AppColors.textPrimary;
    final mutedColor = isDark ? Colors.white70 : AppColors.textSecondary;

    return MeloPressable(
      onTap: onEdit,
      pressedScale: 0.985,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: isDark
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: gradientColors,
                )
              : null,
          color: isDark ? null : AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isDark
                ? AppColors.emeraldAccent.withAlpha(65)
                : AppColors.border,
          ),
          boxShadow: isDark
              ? [
                  BoxShadow(
                    color: AppColors.black.withAlpha(24),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withAlpha(20)
                        : AppColors.emeraldSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withAlpha(28)
                          : AppColors.emeraldBorder,
                    ),
                  ),
                  child: Icon(
                    MeloIcons.forWalletType(wallet.walletType),
                    color: isDark ? Colors.white : AppColors.primary,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wallet.name,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        wallet.provider.isNotEmpty
                            ? '${MeloIcons.walletTypeLabel(wallet.walletType)} • ${wallet.provider}'
                            : MeloIcons.walletTypeLabel(wallet.walletType),
                        style: TextStyle(fontSize: 12.5, color: mutedColor),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withAlpha(18)
                        : AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    wallet.isActive ? wallet.currency : 'INACTIVE',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.7,
                      color: isDark ? Colors.white : AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onEdit,
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withAlpha(18)
                          : AppColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.edit_outlined,
                      size: 16,
                      color: isDark ? Colors.white : AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Available balance',
                  style: TextStyle(fontSize: 12, color: mutedColor),
                ),
                AnimatedCurrencyText(
                  amount: wallet.balance,
                  style: AppTheme.monoStyle(
                    fontSize: 20,
                    color: isDark ? Colors.white : AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
