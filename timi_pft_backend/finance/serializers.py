
from decimal import Decimal

from django.db import transaction as db_transaction
from django.db.models import Sum
from django.db.models.functions import Coalesce
from rest_framework import serializers

from .models import Wallet, Category, Transaction, Transfer
from .services import wallet_balance


class WalletSerializer(serializers.ModelSerializer):
    opening_balance = serializers.DecimalField(
        max_digits=14,
        decimal_places=2,
        required=False,
        min_value=Decimal('0.00')
    )

    balance = serializers.SerializerMethodField()

    class Meta:
        model = Wallet
        fields = [
            'id',
            'name',
            'wallet_type',
            'provider',
            'currency',
            'is_active',
            'opening_balance',
            'balance',
            'created_at',
        ]
        read_only_fields = ['id', 'balance', 'created_at']

    def validate(self, attrs):
        if attrs.get('currency', 'ETB') != 'ETB':
            raise serializers.ValidationError(
                'Timi_PFT currently supports ETB wallets only.'
            )

        return attrs

    def _opening_balance_total(self, wallet):
        return wallet.transactions.filter(
            transaction_type=Transaction.TransactionType.OPENING
        ).aggregate(
            total=Coalesce(Sum('amount'), Decimal('0.00'))
        )['total']

    def to_representation(self, instance):
        # Serialize opening_balance from the OPENING transaction without storing a duplicate column.
        opening_total = self._opening_balance_total(instance)
        instance.opening_balance = opening_total
        return super().to_representation(instance)

    @db_transaction.atomic
    def create(self, validated_data):
        opening_balance = validated_data.pop('opening_balance', Decimal('0.00'))

        wallet = Wallet.objects.create(**validated_data)

        if opening_balance > 0:
            Transaction.objects.create(
                user=wallet.user,
                wallet=wallet,
                transaction_type=Transaction.TransactionType.OPENING,
                amount=opening_balance,
                description='Initial wallet balance',
                transaction_date=wallet.created_at,
            )

        return wallet

    @db_transaction.atomic
    def update(self, instance, validated_data):
        has_opening_update = 'opening_balance' in validated_data
        new_opening = validated_data.pop('opening_balance', None)

        wallet = Wallet.objects.select_for_update().get(id=instance.id)
        for attr, value in validated_data.items():
            setattr(wallet, attr, value)
        wallet.save()

        if has_opening_update:
            old_opening = self._opening_balance_total(wallet)
            projected_balance = wallet_balance(wallet) - old_opening + new_opening
            if projected_balance < Decimal('0.00'):
                raise serializers.ValidationError({
                    'opening_balance': (
                        'Opening balance cannot be reduced below what has already been spent or transferred.'
                    )
                })

            opening_qs = wallet.transactions.filter(
                transaction_type=Transaction.TransactionType.OPENING
            ).order_by('created_at')

            if new_opening == Decimal('0.00'):
                opening_qs.delete()
            else:
                first_opening = opening_qs.first()
                if first_opening is not None:
                    first_opening.amount = new_opening
                    first_opening.save(update_fields=['amount'])
                    opening_qs.exclude(id=first_opening.id).delete()
                else:
                    Transaction.objects.create(
                        user=wallet.user,
                        wallet=wallet,
                        transaction_type=Transaction.TransactionType.OPENING,
                        amount=new_opening,
                        description='Initial wallet balance',
                        transaction_date=wallet.created_at,
                    )

        return wallet

    def get_balance(self, obj):
        return wallet_balance(obj)


class CategorySerializer(serializers.ModelSerializer):
    class Meta:
        model = Category
        fields = [
            'id',
            'name',
            'category_type',
            'icon',
            'color',
        ]


class TransactionSerializer(serializers.ModelSerializer):
    wallet_name = serializers.CharField(
        source='wallet.name',
        read_only=True
    )

    category_name = serializers.CharField(
        source='category.name',
        read_only=True
    )

    class Meta:
        model = Transaction
        fields = [
            'id',
            'wallet',
            'wallet_name',
            'category',
            'category_name',
            'transaction_type',
            'amount',
            'description',
            'transaction_date',
            'created_at',
        ]
        read_only_fields = ['id', 'created_at']

    def validate(self, attrs):
        request = self.context['request']

        wallet = attrs['wallet']
        category = attrs.get('category')
        transaction_type = attrs['transaction_type']

        if wallet.user_id != request.user.id:
            raise serializers.ValidationError(
                'You cannot use another user’s wallet.'
            )

        if not wallet.is_active:
            raise serializers.ValidationError(
                'This wallet is inactive.'
            )

        if transaction_type == Transaction.TransactionType.OPENING:
            raise serializers.ValidationError(
                'Opening balances are created when a wallet is created.'
            )

        if category:
            if category.user_id not in (None, request.user.id):
                raise serializers.ValidationError(
                    'Invalid category.'
                )

            if category.category_type != transaction_type:
                raise serializers.ValidationError(
                    'Category type does not match transaction type.'
                )
        if transaction_type == Transaction.TransactionType.EXPENSE:
            if attrs['amount'] > wallet_balance(wallet):
                raise serializers.ValidationError(
                    'Insufficient wallet balance.'
        )

        return attrs


class TransferSerializer(serializers.ModelSerializer):
    from_wallet_name = serializers.CharField(
        source='from_wallet.name',
        read_only=True
    )

    to_wallet_name = serializers.CharField(
        source='to_wallet.name',
        read_only=True
    )

    fee = serializers.DecimalField(
        max_digits=14,
        decimal_places=2,
        required=False,
        default=Decimal('0.00'),
        min_value=Decimal('0.00')
    )

    class Meta:
        model = Transfer
        fields = [
            'id',
            'from_wallet',
            'from_wallet_name',
            'to_wallet',
            'to_wallet_name',
            'amount',
            'fee',
            'description',
            'transfer_date',
            'created_at',
        ]
        read_only_fields = ['id', 'created_at']

    def validate(self, attrs):
        request = self.context['request']

        source = attrs['from_wallet']
        destination = attrs['to_wallet']
        amount = attrs['amount']
        fee = attrs.get('fee', Decimal('0.00'))

        if source.user_id != request.user.id:
            raise serializers.ValidationError(
                'Invalid source wallet.'
            )

        if destination.user_id != request.user.id:
            raise serializers.ValidationError(
                'Invalid destination wallet.'
            )

        if source.id == destination.id:
            raise serializers.ValidationError(
                'Source and destination must be different.'
            )

        if not source.is_active or not destination.is_active:
            raise serializers.ValidationError(
                'Both wallets must be active.'
            )

        if source.currency != destination.currency:
            raise serializers.ValidationError(
                'Wallet currencies must match.'
            )

        if amount + fee > wallet_balance(source):
            raise serializers.ValidationError(
                'Insufficient wallet balance to cover transfer amount and fee.'
            )

        return attrs
