import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme/app_theme.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/melo_icons.dart';
import '../../core/widgets/melo_motion.dart';
import '../../data/models/wallet_model.dart';
import '../../providers/finance_provider.dart';

class AddWalletScreen extends StatefulWidget {
  final WalletModel? wallet;

  const AddWalletScreen({super.key, this.wallet});

  @override
  State<AddWalletScreen> createState() => _AddWalletScreenState();
}

class _AddWalletScreenState extends State<AddWalletScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _provider;
  late final TextEditingController _balance;

  late String _type;
  late bool _isActive;
  bool _saving = false;
  bool _deleting = false;

  static const _walletTypes = ['cash', 'bank', 'mobile_money', 'other'];

  bool get _isEditing => widget.wallet != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.wallet;
    _name = TextEditingController(text: existing?.name ?? '');
    _provider = TextEditingController(text: existing?.provider ?? '');
    _balance = TextEditingController(
      text: existing != null
          ? CurrencyFormatter.formatEditable(existing.openingBalance)
          : '0',
    );
    _type = existing?.walletType ?? 'cash';
    _isActive = existing?.isActive ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _provider.dispose();
    _balance.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    final finance = context.read<FinanceProvider>();
    final parsedBalance = double.parse(_balance.text.trim());

    final bool success;
    if (_isEditing) {
      success = await finance.updateWallet(
        walletId: widget.wallet!.id,
        name: _name.text.trim(),
        walletType: _type,
        provider: _provider.text.trim(),
        isActive: _isActive,
        openingBalance: parsedBalance,
      );
    } else {
      success = await finance.addWallet(
        name: _name.text.trim(),
        walletType: _type,
        provider: _provider.text.trim(),
        openingBalance: parsedBalance,
      );
    }

    if (!mounted) return;

    setState(() => _saving = false);

    if (success) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Wallet updated successfully.'
                : 'Wallet created successfully.',
          ),
        ),
      );
    } else {
      final error = finance.errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error ??
                (_isEditing
                    ? 'Could not update wallet.'
                    : 'Could not create wallet.'),
          ),
        ),
      );
    }
  }

  Future<void> _deleteWallet() async {
    final existing = widget.wallet;
    if (existing == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete wallet?'),
        content: Text(
          'Delete "${existing.name}"? Wallets with transactions or transfers cannot be deleted — you can mark them inactive instead.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.black,
              foregroundColor: Colors.white,
              minimumSize: const Size(96, 42),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    final finance = context.read<FinanceProvider>();
    final success = await finance.deleteWallet(existing.id);

    if (!mounted) return;
    setState(() => _deleting = false);

    if (success) {
      Navigator.pop(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Wallet deleted.')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(finance.errorMessage ?? 'Could not delete wallet.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _saving || _deleting;

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit wallet' : 'Add wallet')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            MeloReveal(
              delayMs: 0,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, AppColors.black],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: AppColors.emeraldAccent.withAlpha(70),
                  ),
                ),
                child: Row(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: Container(
                        key: ValueKey(_type),
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(20),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          MeloIcons.forWalletType(_type),
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEditing
                                ? 'Edit ${MeloIcons.walletTypeLabel(_type)} Wallet'
                                : 'New ${MeloIcons.walletTypeLabel(_type)} Wallet',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isEditing
                                ? 'Fix wallet name, provider, status, or opening balance.'
                                : 'Set an optional opening balance in ETB.',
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
              delayMs: 30,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _walletTypes.map((type) {
                  final selected = _type == type;
                  return MeloPressable(
                    onTap: () => setState(() => _type = type),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.black : AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected ? AppColors.black : AppColors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            MeloIcons.forWalletType(type),
                            size: 16,
                            color: selected ? Colors.white : AppColors.primary,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            MeloIcons.walletTypeLabel(type),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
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
                      controller: _name,
                      decoration: const InputDecoration(
                        labelText: 'Wallet name',
                        prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Enter a wallet name'
                          : null,
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _provider,
                      decoration: const InputDecoration(
                        labelText: 'Provider / account note (optional)',
                        hintText: 'CBE, Telebirr, Awash...',
                        prefixIcon: Icon(Icons.business_outlined),
                      ),
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _balance,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: AppTheme.monoStyle(fontSize: 17),
                      decoration: const InputDecoration(
                        labelText: 'Opening balance',
                        prefixText: 'ETB ',
                        prefixIcon: Icon(Icons.payments_outlined),
                      ),
                      validator: (value) {
                        final amount = double.tryParse((value ?? '').trim());

                        if (amount == null || !amount.isFinite || amount < 0) {
                          return 'Enter a valid opening balance';
                        }

                        return null;
                      },
                    ),

                    if (_isEditing) ...[
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Active wallet',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        subtitle: const Text(
                          'Inactive wallets stay in history without accepting new activity.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        value: _isActive,
                        activeColor: AppColors.primary,
                        onChanged: (value) => setState(() => _isActive = value),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            MeloReveal(
              delayMs: 85,
              child: MeloPressable(
                onTap: busy ? null : _save,
                child: SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: busy ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : Text(_isEditing ? 'Save changes' : 'Create wallet'),
                  ),
                ),
              ),
            ),

            if (_isEditing) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  foregroundColor: AppColors.expense,
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: busy ? null : _deleteWallet,
                icon: _deleting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.delete_outline_rounded),
                label: const Text('Delete wallet'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
