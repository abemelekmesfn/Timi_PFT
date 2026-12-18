
from django.contrib import admin
from .models import Wallet, Category, Transaction, Transfer


@admin.register(Wallet)
class WalletAdmin(admin.ModelAdmin):
    list_display = (
        'name',
        'user',
        'wallet_type',
        'currency',
        'is_active',
    )
    search_fields = ('name', 'user__username')


@admin.register(Category)
class CategoryAdmin(admin.ModelAdmin):
    list_display = ('name', 'category_type', 'user')
    list_filter = ('category_type',)


@admin.register(Transaction)
class TransactionAdmin(admin.ModelAdmin):
    list_display = (
        'description',
        'user',
        'wallet',
        'transaction_type',
        'amount',
        'transaction_date',
    )
    list_filter = ('transaction_type',)
    search_fields = ('description',)


@admin.register(Transfer)
class TransferAdmin(admin.ModelAdmin):
    list_display = (
        'user',
        'from_wallet',
        'to_wallet',
        'amount',
        'fee',
        'transfer_date',
    )
