import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/widgets/melo_motion.dart';
import '../../providers/finance_provider.dart';

class TransferScreen extends StatefulWidget {
  const TransferScreen({super.key});

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _fee = TextEditingController();
  final _description = TextEditingController();

  String? _fromWallet;
  String? _toWallet;
  double? _previousPairFee;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _fee.dispose();
    _description.dispose();
    super.dispose();
  }

  void _syncPairFee() {
    if (_fromWallet == null ||
        _toWallet == null ||
        _fromWallet == _toWallet) {
      _previousPairFee = null;
      _fee.text = '';
      return;
    }

    final priorFee = context.read<FinanceProvider>().lastTransferFee(
      fromWalletId: _fromWallet!,
      toWalletId: _toWallet!,
    );
    _previousPairFee = priorFee;
    _fee.text = priorFee != null
        ? CurrencyFormatter.formatEditable(priorFee)
        : '';
  }

  double _parseFeeOrZero() {
    final text = _fee.text.trim();
    if (text.isEmpty) return 0;
    return double.tryParse(text) ?? 0;
  }

  Future<void> _transfer() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.parse(_amount.text.trim());
    final fee = _parseFeeOrZero();

    final finance = context.read<FinanceProvider>();
    final sourceWallet = finance.wallets
        .where((w) => w.id == _fromWallet)
        .firstOrNull;
    if (sourceWallet != null && (amount + fee) > sourceWallet.balance) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Total (${CurrencyFormatter.format(amount + fee)}) exceeds balance in ${sourceWallet.name}.',
          ),
        ),
      );
      return;
    }

    setState(() => _saving = true);

    final success = await finance.transferMoney(
      fromWalletId: _fromWallet!,
      toWalletId: _toWallet!,
      amount: amount,
      fee: fee,
      description: _description.text.trim(),
    );

    if (!mounted) return;

    setState(() => _saving = false);

    if (success) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transfer completed successfully.')),
      );
    } else {
      final error = finance.errorMessage;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error ?? 'Transfer failed.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<FinanceProvider>();
    final wallets = data.wallets.where((w) => w.isActive).toList();

    final sourceWallet = _fromWallet == null
        ? null
        : wallets.where((w) => w.id == _fromWallet).firstOrNull;

    final parsedAmount = double.tryParse(_amount.text.trim()) ?? 0;
    final parsedFee = _parseFeeOrZero();
    final totalDeducted = parsedAmount + parsedFee;
    final exceedsBalance =
        sourceWallet != null && totalDeducted > sourceWallet.balance;

    return Scaffold(
      appBar: AppBar(title: const Text('Transfer money')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            MeloReveal(
              delayMs: 0,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.black, AppColors.primary],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: AppColors.emeraldAccent.withAlpha(65),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(20),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.swap_horiz_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Internal Wallet Transfer',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            sourceWallet == null
                                ? 'Move ETB funds securely between wallets.'
                                : 'Available in ${sourceWallet.name}: ${CurrencyFormatter.format(sourceWallet.balance)}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            MeloReveal(
              delayMs: 40,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    DropdownButtonFormField<String>(
                      value: _fromWallet,
                      decoration: const InputDecoration(
                        labelText: 'From wallet',
                        prefixIcon: Icon(Icons.north_east_rounded),
                      ),
                      items: wallets.map((wallet) {
                        return DropdownMenuItem(
                          value: wallet.id,
                          child: Text(
                            '${wallet.name} (${CurrencyFormatter.format(wallet.balance)})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) => setState(() {
                        _fromWallet = value;
                        _syncPairFee();
                      }),
                      validator: (v) =>
                          v == null ? 'Select source wallet' : null,
                    ),

                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      value: _toWallet,
                      decoration: const InputDecoration(
                        labelText: 'To wallet',
                        prefixIcon: Icon(Icons.south_west_rounded),
                      ),
                      items: wallets.map((wallet) {
                        return DropdownMenuItem(
                          value: wallet.id,
                          child: Text(
                            '${wallet.name} (${CurrencyFormatter.format(wallet.balance)})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) => setState(() {
                        _toWallet = value;
                        _syncPairFee();
                      }),
                      validator: (v) {
                        if (v == null) return 'Select destination wallet';
                        if (v == _fromWallet) {
                          return 'Destination wallet must be different';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _amount,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: AppTheme.monoStyle(fontSize: 17),
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Amount',
                        prefixText: 'ETB ',
                        prefixIcon: Icon(Icons.payments_outlined),
                      ),
                      validator: (v) {
                        final amount = double.tryParse((v ?? '').trim());

                        if (amount == null || !amount.isFinite || amount <= 0) {
                          return 'Enter a valid amount';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _fee,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: AppTheme.monoStyle(fontSize: 16),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Transfer fee (deducted from source)',
                        hintText: _previousPairFee != null
                            ? CurrencyFormatter.formatEditable(
                                _previousPairFee!,
                              )
                            : '0.00',
                        helperText: _previousPairFee != null
                            ? 'Pre-filled from last transfer between these wallets — edit anytime.'
                            : 'Leave blank or enter 0 if there is no fee.',
                        helperMaxLines: 2,
                        prefixText: 'ETB ',
                        prefixIcon: const Icon(Icons.receipt_long_outlined),
                      ),
                      validator: (v) {
                        final text = (v ?? '').trim();
                        if (text.isEmpty) return null;
                        final fee = double.tryParse(text);
                        if (fee == null || !fee.isFinite || fee < 0) {
                          return 'Enter a valid fee (0 or more)';
                        }
                        return null;
                      },
                    ),

                    if (sourceWallet != null &&
                        (parsedAmount > 0 || parsedFee > 0)) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: exceedsBalance
                              ? const Color(0xFFFFF1F2)
                              : AppColors.emeraldSoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: exceedsBalance
                                ? const Color(0xFFFCA5A5)
                                : AppColors.emeraldBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Total deducted from ${sourceWallet.name}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: exceedsBalance
                                      ? AppColors.expense
                                      : AppColors.primary,
                                ),
                              ),
                            ),
                            Text(
                              CurrencyFormatter.format(totalDeducted),
                              style: AppTheme.monoStyle(
                                fontSize: 13.5,
                                color: exceedsBalance
                                    ? AppColors.expense
                                    : AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _description,
                      decoration: const InputDecoration(
                        labelText: 'Description (optional)',
                        prefixIcon: Icon(Icons.edit_note_rounded),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            MeloReveal(
              delayMs: 75,
              child: MeloPressable(
                onTap: _saving || wallets.length < 2 ? null : _transfer,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.black,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(54),
                  ),
                  onPressed: _saving || wallets.length < 2 ? null : _transfer,
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          wallets.length < 2
                              ? 'Create at least 2 wallets'
                              : 'Confirm transfer',
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
