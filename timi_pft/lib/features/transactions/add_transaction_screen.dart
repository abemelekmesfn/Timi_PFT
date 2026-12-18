import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/melo_icons.dart';
import '../../core/widgets/melo_motion.dart';
import '../../providers/finance_provider.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _amount = TextEditingController();

  String _type = 'expense';
  String? _walletId;
  String? _categoryId;

  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    final success = await context.read<FinanceProvider>().addTransaction(
      walletId: _walletId!,
      type: _type,
      amount: double.parse(_amount.text),
      description: _title.text.trim(),
      categoryId: _categoryId,
    );

    if (!mounted) return;

    setState(() => _saving = false);

    if (success) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaction saved successfully.')),
      );
    } else {
      final error = context.read<FinanceProvider>().errorMessage;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error ?? 'Transaction failed.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<FinanceProvider>();

    final activeWallets = data.wallets.where((w) => w.isActive).toList();

    final categories = data.categories.where((category) {
      return category['category_type'] == _type;
    }).toList();

    if (_categoryId != null &&
        !categories.any((c) => c['id'].toString() == _categoryId)) {
      _categoryId = null;
    }

    final isIncome = _type == 'income';

    return Scaffold(
      appBar: AppBar(title: const Text('Add transaction')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            MeloReveal(
              delayMs: 0,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isIncome
                        ? [AppColors.primaryLight, AppColors.forestDeep]
                        : [AppColors.charcoal, AppColors.black],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: AppColors.emeraldAccent.withAlpha(65),
                  ),
                ),
                child: Row(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      transitionBuilder: (child, anim) => ScaleTransition(
                        scale: anim,
                        child: FadeTransition(opacity: anim, child: child),
                      ),
                      child: Container(
                        key: ValueKey(_type),
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(20),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          isIncome
                              ? Icons.south_west_rounded
                              : Icons.north_east_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isIncome ? 'Recording Income' : 'Recording Expense',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isIncome
                                ? 'Adds funds to your selected wallet.'
                                : 'Deducts from your selected wallet.',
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

            const SizedBox(height: 16),

            MeloReveal(
              delayMs: 30,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'expense',
                    icon: Icon(Icons.north_east_rounded, size: 17),
                    label: Text('Expense'),
                  ),
                  ButtonSegment(
                    value: 'income',
                    icon: Icon(Icons.south_west_rounded, size: 17),
                    label: Text('Income'),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (value) {
                  setState(() {
                    _type = value.first;
                    _categoryId = null;
                  });
                },
              ),
            ),

            const SizedBox(height: 18),

            MeloReveal(
              delayMs: 55,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    TextFormField(
                      controller: _title,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        hintText: 'What was this transaction for?',
                        prefixIcon: Icon(Icons.edit_note_rounded),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Enter a description'
                          : null,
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

                        return amount == null || !amount.isFinite || amount <= 0
                            ? 'Enter a valid amount'
                            : null;
                      },
                    ),

                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      value: _walletId,
                      decoration: const InputDecoration(
                        labelText: 'Wallet',
                        prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                      ),
                      items: activeWallets.map((wallet) {
                        return DropdownMenuItem(
                          value: wallet.id,
                          child: Text(
                            '${wallet.name} (${CurrencyFormatter.format(wallet.balance)})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) => setState(() => _walletId = value),
                      validator: (v) => v == null ? 'Select a wallet' : null,
                    ),

                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      value: _categoryId,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: categories.map((category) {
                        final name = category['name']?.toString() ?? '';
                        return DropdownMenuItem<String>(
                          value: category['id'].toString(),
                          child: Row(
                            children: [
                              Icon(
                                MeloIcons.forCategory(
                                  name,
                                  iconKey: category['icon']?.toString(),
                                  isCredit: isIncome,
                                ),
                                size: 18,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 10),
                              Text(name),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (value) => setState(() => _categoryId = value),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            MeloReveal(
              delayMs: 85,
              child: MeloPressable(
                onTap: _saving || activeWallets.isEmpty ? null : _save,
                child: SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isIncome
                          ? AppColors.primary
                          : AppColors.black,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _saving || activeWallets.isEmpty ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Save transaction'),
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
