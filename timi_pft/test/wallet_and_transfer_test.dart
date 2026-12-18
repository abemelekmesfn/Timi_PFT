import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:melo/data/models/transfer_model.dart';
import 'package:melo/data/models/wallet_model.dart';
import 'package:melo/features/transfers/transfer_screen.dart';
import 'package:melo/features/wallets/wallets_screen.dart';
import 'package:melo/providers/finance_provider.dart';

class _RecordingFinanceProvider extends FinanceProvider {
  String? updatedWalletId;
  String? updatedName;
  String? updatedType;
  String? updatedProvider;
  bool? updatedIsActive;
  double? updatedOpeningBalance;

  String? lastFromWallet;
  String? lastToWallet;
  double? lastAmount;
  double? lastFee;

  @override
  Future<void> loadAll() async {}

  @override
  Future<bool> updateWallet({
    required String walletId,
    required String name,
    required String walletType,
    required String provider,
    required bool isActive,
    double? openingBalance,
  }) async {
    updatedWalletId = walletId;
    updatedName = name;
    updatedType = walletType;
    updatedProvider = provider;
    updatedIsActive = isActive;
    updatedOpeningBalance = openingBalance;
    return true;
  }

  @override
  Future<bool> transferMoney({
    required String fromWalletId,
    required String toWalletId,
    required double amount,
    double fee = 0,
    required String description,
  }) async {
    lastFromWallet = fromWalletId;
    lastToWallet = toWalletId;
    lastAmount = amount;
    lastFee = fee;
    transfers = [
      TransferModel(
        id: 'new-transfer',
        fromWalletId: fromWalletId,
        fromWalletName: 'Wallet 1',
        toWalletId: toWalletId,
        toWalletName: 'Wallet 2',
        amount: amount,
        fee: fee,
        description: description,
        transferDate: DateTime.now(),
      ),
      ...transfers,
    ];
    notifyListeners();
    return true;
  }
}

void main() {
  testWidgets('Tapping a wallet opens Edit wallet and submits edited details', (
    WidgetTester tester,
  ) async {
    final finance = _RecordingFinanceProvider()
      ..wallets = [
        WalletModel(
          id: 'w1',
          name: 'Typo Bank',
          walletType: 'bank',
          provider: 'Old Provider',
          currency: 'ETB',
          isActive: true,
          openingBalance: 500,
          balance: 500,
        ),
      ];

    await tester.pumpWidget(
      ChangeNotifierProvider<FinanceProvider>.value(
        value: finance,
        child: const MaterialApp(home: WalletsScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Typo Bank'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Edit wallet'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'CBE Main');
    await tester.enterText(find.byType(TextFormField).at(1), 'Commercial Bank');
    await tester.enterText(find.byType(TextFormField).at(2), '750');

    await tester.scrollUntilVisible(
      find.text('Delete wallet'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Save changes'), findsOneWidget);
    expect(find.text('Delete wallet'), findsOneWidget);

    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(finance.updatedWalletId, 'w1');
    expect(finance.updatedName, 'CBE Main');
    expect(finance.updatedProvider, 'Commercial Bank');
    expect(finance.updatedOpeningBalance, 750);
    expect(finance.updatedIsActive, true);
  });

  testWidgets('TransferScreen remembers fee per wallet pair and validates total', (
    WidgetTester tester,
  ) async {
    final finance = _RecordingFinanceProvider()
      ..wallets = [
        WalletModel(
          id: 'w1',
          name: 'Wallet 1',
          walletType: 'bank',
          provider: 'CBE',
          currency: 'ETB',
          isActive: true,
          openingBalance: 1000,
          balance: 1000,
        ),
        WalletModel(
          id: 'w2',
          name: 'Wallet 2',
          walletType: 'mobile_money',
          provider: 'Telebirr',
          currency: 'ETB',
          isActive: true,
          openingBalance: 0,
          balance: 0,
        ),
        WalletModel(
          id: 'w3',
          name: 'Wallet 3',
          walletType: 'cash',
          provider: '',
          currency: 'ETB',
          isActive: true,
          openingBalance: 0,
          balance: 0,
        ),
      ]
      ..transfers = [
        TransferModel(
          id: 't2',
          fromWalletId: 'w1',
          fromWalletName: 'Wallet 1',
          toWalletId: 'w2',
          toWalletName: 'Wallet 2',
          amount: 100,
          fee: 15,
          description: 'Recent fee',
          transferDate: DateTime(2026, 12, 18, 12),
        ),
        TransferModel(
          id: 't1',
          fromWalletId: 'w1',
          fromWalletName: 'Wallet 1',
          toWalletId: 'w2',
          toWalletName: 'Wallet 2',
          amount: 100,
          fee: 10,
          description: 'Older fee',
          transferDate: DateTime(2026, 12, 18, 10),
        ),
      ];

    await tester.pumpWidget(
      ChangeNotifierProvider<FinanceProvider>.value(
        value: finance,
        child: const MaterialApp(home: TransferScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    // Select From = Wallet 1, To = Wallet 2 -> pre-fills 15
    await tester.tap(find.byType(DropdownButtonFormField<String>).at(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wallet 1 (ETB 1,000.00)').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wallet 2 (ETB 0.00)').last);
    await tester.pumpAndSettle();

    final feeField = find.byType(TextFormField).at(1);
    expect(tester.widget<TextFormField>(feeField).controller!.text, '15');

    // Switch To = Wallet 3 -> clears fee because W1->W3 has no prior fee
    await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wallet 3 (ETB 0.00)').last);
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(feeField).controller!.text, '');

    // Switch back to Wallet 2 -> pre-fills 15 again, then edit to 20
    await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wallet 2 (ETB 0.00)').last);
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(feeField).controller!.text, '15');

    await tester.enterText(find.byType(TextFormField).at(0), '200');
    await tester.enterText(feeField, '20');
    await tester.pump();

    expect(find.text('Total deducted from Wallet 1'), findsOneWidget);
    expect(find.text('ETB 220.00'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Confirm transfer'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Confirm transfer'));
    await tester.pumpAndSettle();

    expect(finance.lastFromWallet, 'w1');
    expect(finance.lastToWallet, 'w2');
    expect(finance.lastAmount, 200);
    expect(finance.lastFee, 20);
    expect(
      finance.lastTransferFee(fromWalletId: 'w1', toWalletId: 'w2'),
      20,
    );
  });

  test('FinanceProvider.lastTransferFee tracks directional wallet pairs', () {
    final provider = FinanceProvider()
      ..transfers = [
        TransferModel(
          id: 't3',
          fromWalletId: 'w1',
          fromWalletName: 'W1',
          toWalletId: 'w2',
          toWalletName: 'W2',
          amount: 100,
          fee: 0,
          description: '',
          transferDate: DateTime(2026, 12, 18, 12),
        ),
        TransferModel(
          id: 't2',
          fromWalletId: 'w1',
          fromWalletName: 'W1',
          toWalletId: 'w3',
          toWalletName: 'W3',
          amount: 100,
          fee: 12.5,
          description: '',
          transferDate: DateTime(2026, 12, 18, 11),
        ),
      ];

    expect(provider.lastTransferFee(fromWalletId: 'w1', toWalletId: 'w2'), 0);
    expect(provider.lastTransferFee(fromWalletId: 'w1', toWalletId: 'w3'), 12.5);
    expect(provider.lastTransferFee(fromWalletId: 'w2', toWalletId: 'w1'), isNull);
  });
}
