import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../data/services/finance_service.dart';
import '../data/models/wallet_model.dart';
import '../data/models/transaction_model.dart';
import '../data/models/transfer_model.dart';

class FinanceProvider extends ChangeNotifier {
  final FinanceService _service = FinanceService();

  List<WalletModel> wallets = [];
  List<TransactionModel> transactions = [];
  List<TransferModel> transfers = [];
  List<Map<String, dynamic>> categories = [];

  double totalBalance = 0;
  double totalIncome = 0;
  double totalExpenses = 0;

  bool isLoading = false;
  String? errorMessage;
  int _sessionEpoch = 0;

  void clear() {
    _sessionEpoch++;
    wallets = [];
    transactions = [];
    transfers = [];
    categories = [];
    totalBalance = 0;
    totalIncome = 0;
    totalExpenses = 0;
    isLoading = false;
    errorMessage = null;
    notifyListeners();
  }

  double? lastTransferFee({
    required String fromWalletId,
    required String toWalletId,
  }) {
    for (final transfer in transfers) {
      if (transfer.fromWalletId == fromWalletId &&
          transfer.toWalletId == toWalletId) {
        return transfer.fee;
      }
    }
    return null;
  }

  Future<void> loadAll() async {
    final epoch = _sessionEpoch;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _service.getDashboard(),
        _service.getWallets(),
        _service.getTransactions(),
        _service.getTransfers(),
        _service.getCategories(),
      ]);

      if (epoch != _sessionEpoch) return;

      final dashboard = results[0] as Map<String, dynamic>;

      totalBalance = double.parse(dashboard['total_balance'].toString());

      totalIncome = double.parse(dashboard['total_income'].toString());

      totalExpenses = double.parse(dashboard['total_expenses'].toString());

      wallets = results[1] as List<WalletModel>;
      transactions = results[2] as List<TransactionModel>;
      transfers = results[3] as List<TransferModel>;
      categories = results[4] as List<Map<String, dynamic>>;
    } on DioException catch (e) {
      if (epoch != _sessionEpoch) return;
      errorMessage = ApiClient.extractErrorMessage(e);
    } catch (e) {
      if (epoch != _sessionEpoch) return;
      errorMessage = 'Unable to load financial information: $e';
    } finally {
      if (epoch == _sessionEpoch) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> addWallet({
    required String name,
    required String walletType,
    required double openingBalance,
    String provider = '',
  }) async {
    final epoch = _sessionEpoch;
    errorMessage = null;

    try {
      await _service.createWallet(
        name: name,
        walletType: walletType,
        openingBalance: openingBalance,
        provider: provider,
      );

      if (epoch != _sessionEpoch) return false;
      await loadAll();
      return true;
    } on DioException catch (e) {
      if (epoch != _sessionEpoch) return false;
      errorMessage = ApiClient.extractErrorMessage(e);
      notifyListeners();
      return false;
    } catch (e) {
      if (epoch != _sessionEpoch) return false;
      errorMessage = 'Unable to create wallet: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateWallet({
    required String walletId,
    required String name,
    required String walletType,
    required String provider,
    required bool isActive,
    double? openingBalance,
  }) async {
    final epoch = _sessionEpoch;
    errorMessage = null;

    try {
      await _service.updateWallet(
        walletId: walletId,
        name: name,
        walletType: walletType,
        provider: provider,
        isActive: isActive,
        openingBalance: openingBalance,
      );

      if (epoch != _sessionEpoch) return false;
      await loadAll();
      return true;
    } on DioException catch (e) {
      if (epoch != _sessionEpoch) return false;
      errorMessage = ApiClient.extractErrorMessage(e);
      notifyListeners();
      return false;
    } catch (e) {
      if (epoch != _sessionEpoch) return false;
      errorMessage = 'Unable to update wallet: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteWallet(String walletId) async {
    final epoch = _sessionEpoch;
    errorMessage = null;

    try {
      await _service.deleteWallet(walletId);

      if (epoch != _sessionEpoch) return false;
      await loadAll();
      return true;
    } on DioException catch (e) {
      if (epoch != _sessionEpoch) return false;
      errorMessage = ApiClient.extractErrorMessage(e);
      notifyListeners();
      return false;
    } catch (e) {
      if (epoch != _sessionEpoch) return false;
      errorMessage = 'Unable to delete wallet: $e';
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
    final epoch = _sessionEpoch;
    errorMessage = null;

    try {
      await _service.createTransaction(
        walletId: walletId,
        type: type,
        amount: amount,
        description: description,
        categoryId: categoryId,
      );

      if (epoch != _sessionEpoch) return false;
      await loadAll();
      return true;
    } on DioException catch (e) {
      if (epoch != _sessionEpoch) return false;
      errorMessage = ApiClient.extractErrorMessage(e);
      notifyListeners();
      return false;
    } catch (e) {
      if (epoch != _sessionEpoch) return false;
      errorMessage = 'Unable to save transaction: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> transferMoney({
    required String fromWalletId,
    required String toWalletId,
    required double amount,
    double fee = 0,
    required String description,
  }) async {
    final epoch = _sessionEpoch;
    errorMessage = null;

    try {
      await _service.createTransfer(
        fromWalletId: fromWalletId,
        toWalletId: toWalletId,
        amount: amount,
        fee: fee,
        description: description,
      );

      if (epoch != _sessionEpoch) return false;
      await loadAll();
      return true;
    } on DioException catch (e) {
      if (epoch != _sessionEpoch) return false;
      errorMessage = ApiClient.extractErrorMessage(e);
      notifyListeners();
      return false;
    } catch (e) {
      if (epoch != _sessionEpoch) return false;
      errorMessage = 'Unable to complete transfer: $e';
      notifyListeners();
      return false;
    }
  }
}
