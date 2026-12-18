import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import '../data/services/finance_service.dart';
import '../data/models/wallet_model.dart';
import '../data/models/transaction_model.dart';

class FinanceProvider extends ChangeNotifier {
  final FinanceService _service = FinanceService();

  List<WalletModel> wallets = [];
  List<TransactionModel> transactions = [];
  List<Map<String, dynamic>> categories = [];

  double totalBalance = 0;
  double totalIncome = 0;
  double totalExpenses = 0;

  bool isLoading = false;
  String? errorMessage;

  void clear() {
    wallets = [];
    transactions = [];
    categories = [];
    totalBalance = 0;
    totalIncome = 0;
    totalExpenses = 0;
    isLoading = false;
    errorMessage = null;
    notifyListeners();
  }

  Future<void> loadAll() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _service.getDashboard(),
        _service.getWallets(),
        _service.getTransactions(),
        _service.getCategories(),
      ]);

      final dashboard = results[0] as Map<String, dynamic>;

      totalBalance = double.parse(dashboard['total_balance'].toString());

      totalIncome = double.parse(dashboard['total_income'].toString());

      totalExpenses = double.parse(dashboard['total_expenses'].toString());

      wallets = results[1] as List<WalletModel>;
      transactions = results[2] as List<TransactionModel>;
      categories = results[3] as List<Map<String, dynamic>>;
    } on DioException catch (e) {
      errorMessage = _extractError(e);
    } catch (e) {
      errorMessage = 'Unable to load financial information: $e';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addWallet({
    required String name,
    required String walletType,
    required double openingBalance,
    String provider = '',
  }) async {
    errorMessage = null;

    try {
      await _service.createWallet(
        name: name,
        walletType: walletType,
        openingBalance: openingBalance,
        provider: provider,
      );

      await loadAll();
      return true;
    } on DioException catch (e) {
      errorMessage = _extractError(e);
      notifyListeners();
      return false;
    } catch (e) {
      errorMessage = 'Unable to create wallet: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> addTransaction({
    required String walletId,
    required String type,
    required double amount,
    required String description,
    String? categoryId,
  }) async {
    errorMessage = null;

    try {
      await _service.createTransaction(
        walletId: walletId,
        type: type,
        amount: amount,
        description: description,
        categoryId: categoryId,
      );

      await loadAll();
      return true;
    } on DioException catch (e) {
      errorMessage = _extractError(e);
      notifyListeners();
      return false;
    } catch (e) {
      errorMessage = 'Unable to save transaction: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> transferMoney({
    required String fromWalletId,
    required String toWalletId,
    required double amount,
    required String description,
  }) async {
    errorMessage = null;

    try {
      await _service.createTransfer(
        fromWalletId: fromWalletId,
        toWalletId: toWalletId,
        amount: amount,
        description: description,
      );

      await loadAll();
      return true;
    } on DioException catch (e) {
      errorMessage = _extractError(e);
      notifyListeners();
      return false;
    } catch (e) {
      errorMessage = 'Unable to complete transfer: $e';
      notifyListeners();
      return false;
    }
  }

  String _extractError(DioException error) {
    final data = error.response?.data;

    if (data is Map) {
      if (data['detail'] != null) {
        return data['detail'].toString();
      }

      for (final value in data.values) {
        if (value is List && value.isNotEmpty) {
          return value.first.toString();
        }
        if (value is String && value.isNotEmpty) {
          return value;
        }
      }
    }

    return 'Unable to connect to Timi_PFT server.';
  }
}
