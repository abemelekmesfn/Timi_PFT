class WalletModel {
  final String id;
  final String name;
  final String walletType;
  final String provider;
  final String currency;
  final bool isActive;
  final double openingBalance;
  final double balance;

  WalletModel({
    required this.id,
    required this.name,
    required this.walletType,
    required this.provider,
    required this.currency,
    required this.isActive,
    this.openingBalance = 0,
    required this.balance,
  });

  factory WalletModel.fromJson(Map<String, dynamic> json) {
    return WalletModel(
      id: json['id'].toString(),
      name: json['name'] ?? '',
      walletType: json['wallet_type'] ?? 'other',
      provider: json['provider'] ?? '',
      currency: json['currency'] ?? 'ETB',
      isActive: json['is_active'] ?? true,
      openingBalance: json['opening_balance'] != null
          ? double.parse(json['opening_balance'].toString())
          : 0,
      balance: double.parse(json['balance'].toString()),
    );
  }
}
