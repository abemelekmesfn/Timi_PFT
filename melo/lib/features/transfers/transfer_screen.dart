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
  final _description = TextEditingController();

  String? _fromWallet;
  String? _toWallet;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _transfer() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    final success = await context.read<FinanceProvider>().transferMoney(
      fromWalletId: _fromWallet!,
      toWalletId: _toWallet!,
      amount: double.parse(_amount.text),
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
      final error = context.read<FinanceProvider>().errorMessage;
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
                      decoration: const InputDecoration(
                        labelText: 'Amount',
                        prefixText: 'ETB ',
                        prefixIcon: Icon(Icons.payments_outlined),
                      ),
                      validator: (v) {
                        final amount = double.tryParse(v ?? '');

                        if (amount == null || !amount.isFinite || amount <= 0) {
                          return 'Enter a valid amount';
                        }

                        return null;
                      },
                    ),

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
