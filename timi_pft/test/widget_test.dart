import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:melo/app/app.dart';
import 'package:melo/core/widgets/app_bottom_nav.dart';
import 'package:melo/core/widgets/app_logo.dart';
import 'package:melo/core/widgets/balance_card.dart';
import 'package:melo/data/models/transaction_model.dart';
import 'package:melo/data/models/wallet_model.dart';
import 'package:melo/features/home/home_screen.dart';
import 'package:melo/features/reports/report_timeline.dart';
import 'package:melo/features/reports/reports_screen.dart';
import 'package:melo/features/settings/settings_screen.dart';
import 'package:melo/providers/auth_provider.dart';
import 'package:melo/providers/finance_provider.dart';

class _StubFinanceProvider extends FinanceProvider {
  @override
  Future<void> loadAll() async {}
}

void main() {
  testWidgets('Timi_PFT app renders login screen when unauthenticated', (
    WidgetTester tester,
  ) async {
    final authProvider = AuthProvider()..isInitializing = false;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<FinanceProvider>(
            create: (_) => _StubFinanceProvider(),
          ),
        ],
        child: const TimiPftApp(),
      ),
    );

    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Timi_PFT'), findsOneWidget);
    expect(find.byType(AppLogo), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
  });

  testWidgets('Authenticated shell switches tabs and renders reports cleanly', (
    WidgetTester tester,
  ) async {
    final financeProvider = _StubFinanceProvider()
      ..totalBalance = 2500
      ..totalIncome = 3000
      ..totalExpenses = 500
      ..wallets = [
        WalletModel(
          id: 'w1',
          name: 'Main Bank',
          walletType: 'bank',
          provider: 'CBE',
          currency: 'ETB',
          isActive: true,
          balance: 2500,
        ),
      ]
      ..transactions = [
        TransactionModel(
          id: 't1',
          walletId: 'w1',
          walletName: 'Main Bank',
          categoryId: 'c1',
          categoryName: 'Food',
          transactionType: 'expense',
          amount: 500,
          description: 'Dinner',
          transactionDate: DateTime.now(),
        ),
        TransactionModel(
          id: 't2',
          walletId: 'w1',
          walletName: 'Main Bank',
          categoryId: 'c2',
          categoryName: 'Salary',
          transactionType: 'income',
          amount: 3000,
          description: 'Monthly Pay',
          transactionDate: DateTime.now(),
        ),
      ];

    final authProvider = AuthProvider()
      ..isInitializing = false
      ..isAuthenticated = true;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<FinanceProvider>.value(value: financeProvider),
        ],
        child: const TimiPftApp(),
      ),
    );

    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Timi_PFT Overview'), findsOneWidget);
    expect(find.byType(AppLogo), findsWidgets);
    expect(find.text('Main Bank'), findsOneWidget);
    expect(find.text('ETB 2,500.00'), findsWidgets);

    final cardBoxBefore = tester.getSize(find.byType(BalanceCard));
    await tester.tap(find.byIcon(Icons.visibility_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('ETB ••••••'), findsOneWidget);
    expect(tester.getSize(find.byType(BalanceCard)), cardBoxBefore);

    await tester.tap(find.byIcon(Icons.visibility_off_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('ETB ••••••'), findsNothing);
    expect(find.text('ETB 2,500.00'), findsWidgets);
    await tester.drag(
      find
          .descendant(
            of: find.byType(HomeScreen),
            matching: find.byType(ListView),
          )
          .first,
      const Offset(0, -320),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Dinner'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomNav),
        matching: find.text('Reports'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('This Month'), findsOneWidget);
    expect(find.text('Cashflow timeline'), findsOneWidget);

    final reportsScrollable = find.descendant(
      of: find.byType(ReportsScreen),
      matching: find.byType(Scrollable),
    );

    await tester.scrollUntilVisible(
      find.text('What I spent on'),
      250,
      scrollable: reportsScrollable,
    );
    await tester.pump();
    expect(find.text('What I spent on'), findsOneWidget);
    expect(find.text('Food'), findsWidgets);

    await tester.scrollUntilVisible(
      find.text('What I got money from'),
      250,
      scrollable: reportsScrollable,
    );
    await tester.pump();
    expect(find.text('What I got money from'), findsOneWidget);
    expect(find.text('Salary'), findsWidgets);

    await tester.scrollUntilVisible(
      find.text('Day'),
      -250,
      scrollable: reportsScrollable,
    );
    await tester.pump();

    await tester.tap(find.text('Day'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Today'), findsOneWidget);

    await tester.tap(find.text('Week'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('This Week'), findsOneWidget);

    await tester.tap(find.text('Year'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('This Year'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomNav),
        matching: find.text('Wallets'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('TOTAL WALLET LIQUIDITY'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomNav),
        matching: find.text('Activity'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Expenses'), findsWidgets);
    expect(find.text('2 entries'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomNav),
        matching: find.text('Settings'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Timi_PFT Workspace'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Abemelek Mesfin'),
      250,
      scrollable: find.descendant(
        of: find.byType(SettingsScreen),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pump();
    expect(find.text('Abemelek Mesfin'), findsOneWidget);
    expect(find.text('devabemelek@gmail.com'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomNav),
        matching: find.text('Home'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Timi_PFT Workspace'), findsNothing);
    expect(find.text('Dinner'), findsOneWidget);

    await tester.drag(
      find
          .descendant(
            of: find.byType(HomeScreen),
            matching: find.byType(ListView),
          )
          .first,
      const Offset(0, 320),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Timi_PFT Overview'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(AppBottomNav),
        matching: find.text('Wallets'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('TOTAL WALLET LIQUIDITY'), findsOneWidget);

    await tester.tap(find.text('Add'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Add wallet'), findsOneWidget);
    expect(find.text('Create wallet'), findsOneWidget);

    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('TOTAL WALLET LIQUIDITY'), findsOneWidget);
    expect(find.text('Add wallet'), findsNothing);
  });

  test(
    'ReportTimelineBuilder aggregates day, week, month, and year cleanly',
    () {
      final now = DateTime(2026, 12, 17, 15, 0);
      final transactions = [
        TransactionModel(
          id: 'today-exp',
          walletId: 'w1',
          walletName: 'Cash',
          categoryId: 'c1',
          categoryName: 'Food',
          transactionType: 'expense',
          amount: 200,
          description: 'Lunch',
          transactionDate: DateTime(2026, 12, 17, 13, 0),
        ),
        TransactionModel(
          id: 'yesterday-exp',
          walletId: 'w2',
          walletName: 'CBE',
          categoryId: 'c2',
          categoryName: 'Transport',
          transactionType: 'expense',
          amount: 100,
          description: 'Taxi',
          transactionDate: DateTime(2026, 12, 16, 10, 0),
        ),
        TransactionModel(
          id: 'month-inc',
          walletId: 'w2',
          walletName: 'CBE',
          categoryId: 'c3',
          categoryName: 'Salary',
          transactionType: 'income',
          amount: 5000,
          description: 'Paycheck',
          transactionDate: DateTime(2026, 12, 2, 9, 0),
        ),
        TransactionModel(
          id: 'year-exp',
          walletId: 'w1',
          walletName: 'Cash',
          categoryId: 'c4',
          categoryName: 'Shopping',
          transactionType: 'expense',
          amount: 800,
          description: 'Shoes',
          transactionDate: DateTime(2026, 5, 11, 14, 0),
        ),
        TransactionModel(
          id: 'prev-year',
          walletId: 'w1',
          walletName: 'Cash',
          categoryId: 'c4',
          categoryName: 'Shopping',
          transactionType: 'expense',
          amount: 999,
          description: 'Old',
          transactionDate: DateTime(2025, 11, 1, 12, 0),
        ),
      ];

      final today = ReportTimelineBuilder.build(
        transactions: transactions,
        period: ReportPeriod.day,
        now: now,
      );
      expect(today.label, 'Today');
      expect(today.totalExpense, 200);
      expect(today.totalIncome, 0);
      expect(today.expenseCategories.single.name, 'Food');
      expect(today.buckets.length, 4);

      final yesterday = ReportTimelineBuilder.build(
        transactions: transactions,
        period: ReportPeriod.day,
        offset: -1,
        now: now,
      );
      expect(yesterday.label, 'Yesterday');
      expect(yesterday.totalExpense, 100);
      expect(yesterday.expenseCategories.single.name, 'Transport');

      final thisWeek = ReportTimelineBuilder.build(
        transactions: transactions,
        period: ReportPeriod.week,
        now: now,
      );
      expect(thisWeek.label, 'This Week');
      expect(thisWeek.totalExpense, 300);
      expect(thisWeek.buckets.length, 7);

      final thisMonth = ReportTimelineBuilder.build(
        transactions: transactions,
        period: ReportPeriod.month,
        now: now,
      );
      expect(thisMonth.label, 'This Month');
      expect(thisMonth.totalExpense, 300);
      expect(thisMonth.totalIncome, 5000);
      expect(thisMonth.incomeCategories.single.name, 'Salary');
      expect(thisMonth.walletFlows.length, 2);

      final thisYear = ReportTimelineBuilder.build(
        transactions: transactions,
        period: ReportPeriod.year,
        now: now,
      );
      expect(thisYear.label, 'This Year');
      expect(thisYear.totalExpense, 1100);
      expect(thisYear.totalIncome, 5000);
      expect(thisYear.buckets.length, 12);

      final lastYear = ReportTimelineBuilder.build(
        transactions: transactions,
        period: ReportPeriod.year,
        offset: -1,
        now: now,
      );
      expect(lastYear.label, 'Last Year');
      expect(lastYear.totalExpense, 999);
    },
  );
}
