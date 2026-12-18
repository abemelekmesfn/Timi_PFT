from decimal import Decimal

from django.contrib.auth.models import User
from django.core.management import call_command
from django.utils import timezone
from rest_framework import status
from rest_framework.test import APITestCase

from .models import Category, Wallet


class FinanceEndpointsTests(APITestCase):
    def setUp(self):
        self.user = User.objects.create_user(
            username='tester',
            email='tester@example.com',
            password='StrongPassword123!',
        )
        self.client.force_authenticate(user=self.user)
        call_command('seed_categories')

    def test_seed_categories_and_list(self):
        res = self.client.get('/api/finance/categories/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(len(res.data), 13)

    def test_wallet_transactions_transfers_and_dashboard(self):
        cash_res = self.client.post(
            '/api/finance/wallets/',
            {
                'name': 'Cash',
                'wallet_type': 'cash',
                'currency': 'ETB',
                'opening_balance': '1000.00',
            },
            format='json',
        )
        self.assertEqual(cash_res.status_code, status.HTTP_201_CREATED)
        self.assertEqual(Decimal(cash_res.data['balance']), Decimal('1000.00'))

        bank_res = self.client.post(
            '/api/finance/wallets/',
            {
                'name': 'CBE',
                'wallet_type': 'bank',
                'provider': 'Commercial Bank',
                'currency': 'ETB',
                'opening_balance': '0.00',
            },
            format='json',
        )
        self.assertEqual(bank_res.status_code, status.HTTP_201_CREATED)

        food_cat = Category.objects.get(name='Food', category_type='expense')
        expense_res = self.client.post(
            '/api/finance/transactions/',
            {
                'wallet': cash_res.data['id'],
                'category': str(food_cat.id),
                'transaction_type': 'expense',
                'amount': '250.00',
                'description': 'Lunch',
                'transaction_date': timezone.now().isoformat(),
            },
            format='json',
        )
        self.assertEqual(expense_res.status_code, status.HTTP_201_CREATED)

        transfer_res = self.client.post(
            '/api/finance/transfers/',
            {
                'from_wallet': cash_res.data['id'],
                'to_wallet': bank_res.data['id'],
                'amount': '300.00',
                'description': 'Deposit',
                'transfer_date': timezone.now().isoformat(),
            },
            format='json',
        )
        self.assertEqual(transfer_res.status_code, status.HTTP_201_CREATED)

        over_expense_res = self.client.post(
            '/api/finance/transactions/',
            {
                'wallet': cash_res.data['id'],
                'category': str(food_cat.id),
                'transaction_type': 'expense',
                'amount': '500.00',
                'description': 'Too expensive',
                'transaction_date': timezone.now().isoformat(),
            },
            format='json',
        )
        self.assertEqual(over_expense_res.status_code, status.HTTP_400_BAD_REQUEST)

        dashboard_res = self.client.get('/api/finance/dashboard/')
        self.assertEqual(dashboard_res.status_code, status.HTTP_200_OK)
        self.assertEqual(
            Decimal(dashboard_res.data['total_balance']),
            Decimal('750.00'),
        )
        self.assertEqual(
            Decimal(dashboard_res.data['total_expenses']),
            Decimal('250.00'),
        )
        self.assertEqual(dashboard_res.data['wallet_count'], 2)

        delete_protected_res = self.client.delete(
            f"/api/finance/wallets/{cash_res.data['id']}/"
        )
        self.assertEqual(
            delete_protected_res.status_code,
            status.HTTP_400_BAD_REQUEST,
        )
        self.assertTrue(Wallet.objects.filter(id=cash_res.data['id']).exists())
