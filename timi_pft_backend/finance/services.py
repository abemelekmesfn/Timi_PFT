
from decimal import Decimal

from django.db.models import Sum, Q
from django.db.models.functions import Coalesce

from .models import Transaction, Transfer


def wallet_balance(wallet):
    transactions = Transaction.objects.filter(
        wallet=wallet
    ).aggregate(
        income=Coalesce(
            Sum(
                'amount',
                filter=Q(transaction_type=Transaction.TransactionType.INCOME)
            ),
            Decimal('0.00')
        ),
        expenses=Coalesce(
            Sum(
                'amount',
                filter=Q(transaction_type=Transaction.TransactionType.EXPENSE)
            ),
            Decimal('0.00')
        ),
        opening=Coalesce(
            Sum(
                'amount',
                filter=Q(transaction_type=Transaction.TransactionType.OPENING)
            ),
            Decimal('0.00')
        ),
    )

    transfers = Transfer.objects.filter(
        Q(from_wallet=wallet) | Q(to_wallet=wallet)
    ).aggregate(
        incoming=Coalesce(
            Sum(
                'amount',
                filter=Q(to_wallet=wallet)
            ),
            Decimal('0.00')
        ),
        outgoing=Coalesce(
            Sum(
                'amount',
                filter=Q(from_wallet=wallet)
            ),
            Decimal('0.00')
        ),
        fees=Coalesce(
            Sum(
                'fee',
                filter=Q(from_wallet=wallet)
            ),
            Decimal('0.00')
        ),
    )

    return (
        transactions['opening']
        + transactions['income']
        - transactions['expenses']
        + transfers['incoming']
        - transfers['outgoing']
        - transfers['fees']
    )
