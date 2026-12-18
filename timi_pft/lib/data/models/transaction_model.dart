class TransactionModel {
  final String id;
  final String walletId;
  final String walletName;
  final String? categoryId;
  final String? categoryName;
  final String transactionType;
  final double amount;
  final String description;
  final DateTime transactionDate;

  TransactionModel({
    required this.id,
    required this.walletId,
    required this.walletName,
    this.categoryId,
    this.categoryName,
    required this.transactionType,
    required this.amount,
    required this.description,
    required this.transactionDate,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'].toString(),
      walletId: json['wallet'].toString(),
      walletName: json['wallet_name'] ?? '',
      categoryId: json['category']?.toString(),
      categoryName: json['category_name'],
      transactionType: json['transaction_type'] ?? '',
      amount: double.parse(json['amount'].toString()),
      description: json['description'] ?? '',
      transactionDate: DateTime.parse(json['transaction_date']),
    );
  }
}
