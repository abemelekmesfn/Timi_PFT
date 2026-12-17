import 'package:flutter/material.dart';

class MeloIcons {
  MeloIcons._();

  static IconData forCategory(
    String? name, {
    String? iconKey,
    bool isCredit = false,
    bool isOpening = false,
  }) {
    if (isOpening) {
      return Icons.account_balance_wallet_rounded;
    }

    switch ((iconKey ?? '').toLowerCase()) {
      case 'work':
        return Icons.work_outline_rounded;
      case 'laptop':
        return Icons.laptop_mac_rounded;
      case 'briefcase':
        return Icons.business_center_outlined;
      case 'gift':
        return Icons.card_giftcard_rounded;
      case 'plus-circle':
        return Icons.add_circle_outline_rounded;
      case 'utensils':
        return Icons.restaurant_rounded;
      case 'bus':
        return Icons.directions_bus_rounded;
      case 'shopping-bag':
        return Icons.shopping_bag_outlined;
      case 'receipt':
        return Icons.receipt_long_rounded;
      case 'heart':
        return Icons.favorite_border_rounded;
      case 'book':
        return Icons.menu_book_rounded;
      case 'film':
        return Icons.movie_outlined;
      case 'circle-help':
        return Icons.category_outlined;
    }

    switch ((name ?? '').toLowerCase()) {
      case 'salary':
        return Icons.work_outline_rounded;
      case 'freelance':
        return Icons.laptop_mac_rounded;
      case 'business':
        return Icons.business_center_outlined;
      case 'gift':
        return Icons.card_giftcard_rounded;
      case 'other income':
        return Icons.trending_up_rounded;
      case 'food':
        return Icons.restaurant_rounded;
      case 'transport':
        return Icons.directions_bus_rounded;
      case 'shopping':
        return Icons.shopping_bag_outlined;
      case 'bills':
        return Icons.receipt_long_rounded;
      case 'health':
        return Icons.favorite_border_rounded;
      case 'education':
        return Icons.menu_book_rounded;
      case 'entertainment':
        return Icons.movie_outlined;
      case 'other expense':
        return Icons.category_outlined;
      default:
        return isCredit
            ? Icons.south_west_rounded
            : Icons.north_east_rounded;
    }
  }

  static IconData forWalletType(String walletType) {
    switch (walletType) {
      case 'cash':
        return Icons.payments_outlined;
      case 'bank':
        return Icons.account_balance_rounded;
      case 'mobile_money':
        return Icons.phone_android_rounded;
      default:
        return Icons.account_balance_wallet_outlined;
    }
  }

  static String walletTypeLabel(String walletType) {
    switch (walletType) {
      case 'cash':
        return 'Cash';
      case 'bank':
        return 'Bank';
      case 'mobile_money':
        return 'Mobile Money';
      default:
        return 'Other';
    }
  }
}
