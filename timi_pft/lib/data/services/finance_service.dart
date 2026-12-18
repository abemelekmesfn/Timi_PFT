import '../../core/network/api_client.dart';
import '../models/wallet_model.dart';
import '../models/transaction_model.dart';

class FinanceService {
  Future<Map<String, dynamic>> getDashboard() async {
    final response = await ApiClient.dio.get('finance/dashboard/');

    return Map<String, dynamic>.from(response.data);
  }

  Future<List<WalletModel>> getWallets() async {
    final response = await ApiClient.dio.get('finance/wallets/');

    return _extractResults(response.data).map((item) {
      return WalletModel.fromJson(Map<String, dynamic>.from(item));
    }).toList();
  }

  Future<List<TransactionModel>> getTransactions() async {
    final response = await ApiClient.dio.get('finance/transactions/');

    return _extractResults(response.data).map((item) {
      return TransactionModel.fromJson(Map<String, dynamic>.from(item));
    }).toList();
  }

  Future<void> createWallet({
    required String name,
    required String walletType,
    required double openingBalance,
    String provider = '',
  }) async {
    await ApiClient.dio.post(
      'finance/wallets/',
      data: {
        'name': name,
        'wallet_type': walletType,
        'provider': provider,
        'currency': 'ETB',
        'opening_balance': openingBalance.toStringAsFixed(2),
      },
    );
  }

  Future<void> createTransaction({
    required String walletId,
    required String type,
    required double amount,
    required String description,
    String? categoryId,
  }) async {
    await ApiClient.dio.post(
      'finance/transactions/',
      data: {
        'wallet': walletId,
        'category': categoryId,
        'transaction_type': type,
        'amount': amount.toStringAsFixed(2),
        'description': description,
        'transaction_date': DateTime.now().toUtc().toIso8601String(),
      },
    );
  }

  Future<void> createTransfer({
    required String fromWalletId,
    required String toWalletId,
    required double amount,
    required String description,
  }) async {
    await ApiClient.dio.post(
      'finance/transfers/',
      data: {
        'from_wallet': fromWalletId,
        'to_wallet': toWalletId,
        'amount': amount.toStringAsFixed(2),
        'description': description,
        'transfer_date': DateTime.now().toUtc().toIso8601String(),
      },
    );
  }

  Future<List<Map<String, dynamic>>> getCategories() async {
    final response = await ApiClient.dio.get('finance/categories/');

    return _extractResults(response.data).map((item) {
      return Map<String, dynamic>.from(item);
    }).toList();
  }

  List<dynamic> _extractResults(dynamic response) {
    if (response is List) {
      return response;
    }

    if (response is Map && response['results'] is List) {
      return response['results'] as List;
    }

    return [];
  }
}
