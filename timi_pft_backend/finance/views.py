
from decimal import Decimal

from django.db import transaction as db_transaction
from django.db.models import Sum, Q, ProtectedError
from django.db.models.functions import Coalesce

from rest_framework import viewsets, generics
from rest_framework.permissions import IsAuthenticated
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.exceptions import ValidationError

from .models import Wallet, Category, Transaction, Transfer
from .serializers import (
    WalletSerializer,
    CategorySerializer,
    TransactionSerializer,
    TransferSerializer,
)
from .services import wallet_balance


class WalletViewSet(viewsets.ModelViewSet):
    serializer_class = WalletSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return Wallet.objects.filter(
            user=self.request.user
        )

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)

    def destroy(self, request, *args, **kwargs):
        try:
            return super().destroy(request, *args, **kwargs)
        except ProtectedError:
            raise ValidationError(
                'Cannot delete a wallet that has transactions or transfers.'
            )


class CategoryListView(generics.ListAPIView):
    serializer_class = CategorySerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return Category.objects.filter(
            Q(user=self.request.user) | Q(user__isnull=True)
        )



class TransactionListCreateView(generics.ListCreateAPIView):
    serializer_class = TransactionSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return Transaction.objects.filter(
            user=self.request.user
        ).select_related('wallet', 'category')

    @db_transaction.atomic
    def perform_create(self, serializer):
        wallet_id = serializer.validated_data['wallet'].id

        wallet = Wallet.objects.select_for_update().get(
            id=wallet_id,
            user=self.request.user
        )

        if not wallet.is_active:
            raise ValidationError('This wallet is inactive.')

        transaction_type = serializer.validated_data['transaction_type']
        amount = serializer.validated_data['amount']

        if transaction_type == Transaction.TransactionType.EXPENSE:
            if amount > wallet_balance(wallet):
                raise ValidationError('Insufficient wallet balance.')

        serializer.save(
            user=self.request.user,
            wallet=wallet
        )



class TransferListCreateView(generics.ListCreateAPIView):
    serializer_class = TransferSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        return Transfer.objects.filter(
            user=self.request.user
        ).select_related('from_wallet', 'to_wallet')

    @db_transaction.atomic
    def perform_create(self, serializer):
        source = serializer.validated_data['from_wallet']
        destination = serializer.validated_data['to_wallet']

        # Lock both wallet rows to prevent simultaneous
        # transfers from spending the same balance.
        wallets = list(
            Wallet.objects.select_for_update()
            .filter(
                id__in=[source.id, destination.id],
                user=self.request.user,
            )
            .order_by('id')
        )

        if len(wallets) != 2:
            raise ValidationError('Invalid wallet selection.')

        locked_source = next(
            wallet for wallet in wallets
            if wallet.id == source.id
        )

        locked_destination = next(
            wallet for wallet in wallets
            if wallet.id == destination.id
        )

        if not locked_source.is_active or not locked_destination.is_active:
            raise ValidationError('Both wallets must be active.')

        amount = serializer.validated_data['amount']
        fee = serializer.validated_data.get('fee', Decimal('0.00'))

        if amount + fee > wallet_balance(locked_source):
            raise ValidationError(
                'Insufficient wallet balance to cover transfer amount and fee.'
            )

        serializer.save(
            user=self.request.user,
            from_wallet=locked_source,
            to_wallet=locked_destination,
        )


class DashboardView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        user = request.user

        wallets = Wallet.objects.filter(
            user=user,
            is_active=True
        )

        total_balance = sum(
            (wallet_balance(wallet) for wallet in wallets),
            Decimal('0.00')
        )

        transaction_totals = Transaction.objects.filter(
            user=user
        ).aggregate(
            income=Coalesce(
                Sum(
                    'amount',
                    filter=Q(transaction_type='income')
                ),
                Decimal('0.00')
            ),
            expenses=Coalesce(
                Sum(
                    'amount',
                    filter=Q(transaction_type='expense')
                ),
                Decimal('0.00')
            ),
        )

        transfer_fees = Transfer.objects.filter(
            user=user
        ).aggregate(
            fees=Coalesce(Sum('fee'), Decimal('0.00'))
        )['fees']

        return Response({
            'total_balance': str(total_balance),
            'total_income': str(transaction_totals['income']),
            'total_expenses': str(transaction_totals['expenses']),
            'total_transfer_fees': str(transfer_fees),
            'wallet_count': wallets.count(),
        })
