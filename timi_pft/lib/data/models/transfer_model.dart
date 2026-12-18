class TransferModel {
  final String id;
  final String fromWalletId;
  final String fromWalletName;
  final String toWalletId;
  final String toWalletName;
  final double amount;
  final double fee;
  final String description;
  final DateTime transferDate;

  TransferModel({
    required this.id,
    required this.fromWalletId,
    required this.fromWalletName,
    required this.toWalletId,
    required this.toWalletName,
    required this.amount,
    this.fee = 0,
    required this.description,
    required this.transferDate,
  });

  double get totalDeducted => amount + fee;

  factory TransferModel.fromJson(Map<String, dynamic> json) {
    return TransferModel(
      id: json['id'].toString(),
      fromWalletId: json['from_wallet'].toString(),
      fromWalletName: json['from_wallet_name'] ?? '',
      toWalletId: json['to_wallet'].toString(),
      toWalletName: json['to_wallet_name'] ?? '',
      amount: double.parse(json['amount'].toString()),
      fee: json['fee'] != null ? double.parse(json['fee'].toString()) : 0,
      description: json['description'] ?? '',
      transferDate: DateTime.parse(json['transfer_date']),
    );
  }
}
