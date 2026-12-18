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

    def test_edit_wallet_details_and_opening_balance(self):
        create_res = self.client.post(
            '/api/finance/wallets/',
            {
                'name': 'Typo Bank',
                'wallet_type': 'bank',
                'provider': 'Wrong Provider',
                'currency': 'ETB',
                'opening_balance': '500.00',
            },
            format='json',
        )
        self.assertEqual(create_res.status_code, status.HTTP_201_CREATED)
        self.assertEqual(
            Decimal(create_res.data['opening_balance']),
            Decimal('500.00'),
        )
        wallet_id = create_res.data['id']

        patch_res = self.client.patch(
            f'/api/finance/wallets/{wallet_id}/',
            {
                'name': 'Primary CBE',
                'wallet_type': 'mobile_money',
                'provider': 'Telebirr',
                'opening_balance': '750.00',
            },
            format='json',
        )
        self.assertEqual(patch_res.status_code, status.HTTP_200_OK)
        self.assertEqual(patch_res.data['name'], 'Primary CBE')
        self.assertEqual(patch_res.data['wallet_type'], 'mobile_money')
        self.assertEqual(patch_res.data['provider'], 'Telebirr')
        self.assertEqual(
            Decimal(patch_res.data['opening_balance']),
            Decimal('750.00'),
        )
        self.assertEqual(
            Decimal(patch_res.data['balance']),
            Decimal('750.00'),
        )

        # PUT omitting opening_balance must preserve the existing opening balance.
        put_res = self.client.put(
            f'/api/finance/wallets/{wallet_id}/',
            {
                'name': 'CBE Savings',
                'wallet_type': 'bank',
                'provider': 'CBE',
                'currency': 'ETB',
                'is_active': True,
            },
            format='json',
        )
        self.assertEqual(put_res.status_code, status.HTTP_200_OK)
        self.assertEqual(
            Decimal(put_res.data['opening_balance']),
            Decimal('750.00'),
        )

        food_cat = Category.objects.get(name='Food', category_type='expense')
        expense_res = self.client.post(
            '/api/finance/transactions/',
            {
                'wallet': wallet_id,
                'category': str(food_cat.id),
                'transaction_type': 'expense',
                'amount': '400.00',
                'description': 'Groceries',
                'transaction_date': timezone.now().isoformat(),
            },
            format='json',
        )
        self.assertEqual(expense_res.status_code, status.HTTP_201_CREATED)

        invalid_reduce_res = self.client.patch(
            f'/api/finance/wallets/{wallet_id}/',
            {'opening_balance': '300.00'},
            format='json',
        )
        self.assertEqual(
            invalid_reduce_res.status_code,
            status.HTTP_400_BAD_REQUEST,
        )

        valid_reduce_res = self.client.patch(
            f'/api/finance/wallets/{wallet_id}/',
            {'opening_balance': '450.00'},
            format='json',
        )
        self.assertEqual(valid_reduce_res.status_code, status.HTTP_200_OK)
        self.assertEqual(
            Decimal(valid_reduce_res.data['balance']),
            Decimal('50.00'),
        )

    def test_transfer_fees_deducted_from_source_and_validated(self):
        w1 = self.client.post(
            '/api/finance/wallets/',
            {
                'name': 'Wallet 1',
                'wallet_type': 'bank',
                'provider': 'CBE',
                'currency': 'ETB',
                'opening_balance': '1000.00',
            },
            format='json',
        ).data
        w2 = self.client.post(
            '/api/finance/wallets/',
            {
                'name': 'Wallet 2',
                'wallet_type': 'mobile_money',
                'provider': 'Telebirr',
                'currency': 'ETB',
                'opening_balance': '0.00',
            },
            format='json',
        ).data
        w3 = self.client.post(
            '/api/finance/wallets/',
            {
                'name': 'Wallet 3',
                'wallet_type': 'cash',
                'currency': 'ETB',
                'opening_balance': '0.00',
            },
            format='json',
        ).data

        t1 = self.client.post(
            '/api/finance/transfers/',
            {
                'from_wallet': w1['id'],
                'to_wallet': w2['id'],
                'amount': '200.00',
                'fee': '15.00',
                'description': 'Top up',
                'transfer_date': timezone.now().isoformat(),
            },
            format='json',
        )
        self.assertEqual(t1.status_code, status.HTTP_201_CREATED)
        self.assertEqual(Decimal(t1.data['fee']), Decimal('15.00'))

        t2 = self.client.post(
            '/api/finance/transfers/',
            {
                'from_wallet': w1['id'],
                'to_wallet': w3['id'],
                'amount': '100.00',
                'fee': '0.00',
                'description': 'Cash withdraw',
                'transfer_date': timezone.now().isoformat(),
            },
            format='json',
        )
        self.assertEqual(t2.status_code, status.HTTP_201_CREATED)
        self.assertEqual(Decimal(t2.data['fee']), Decimal('0.00'))

        w1_latest = self.client.get(f"/api/finance/wallets/{w1['id']}/").data
        w2_latest = self.client.get(f"/api/finance/wallets/{w2['id']}/").data
        w3_latest = self.client.get(f"/api/finance/wallets/{w3['id']}/").data

        self.assertEqual(Decimal(w1_latest['balance']), Decimal('685.00'))
        self.assertEqual(Decimal(w2_latest['balance']), Decimal('200.00'))
        self.assertEqual(Decimal(w3_latest['balance']), Decimal('100.00'))

        dashboard = self.client.get('/api/finance/dashboard/').data
        self.assertEqual(Decimal(dashboard['total_balance']), Decimal('985.00'))
        self.assertEqual(
            Decimal(dashboard['total_transfer_fees']),
            Decimal('15.00'),
        )

        # Insufficient balance when amount + fee exceeds remaining 685.00
        too_much = self.client.post(
            '/api/finance/transfers/',
            {
                'from_wallet': w1['id'],
                'to_wallet': w2['id'],
                'amount': '680.00',
                'fee': '10.00',
                'description': 'Over balance with fee',
                'transfer_date': timezone.now().isoformat(),
            },
            format='json',
        )
        self.assertEqual(too_much.status_code, status.HTTP_400_BAD_REQUEST)

        # Negative fee rejected
        neg_fee = self.client.post(
            '/api/finance/transfers/',
            {
                'from_wallet': w1['id'],
                'to_wallet': w2['id'],
                'amount': '50.00',
                'fee': '-1.00',
                'transfer_date': timezone.now().isoformat(),
            },
            format='json',
        )
        self.assertEqual(neg_fee.status_code, status.HTTP_400_BAD_REQUEST)

        transfers_list = self.client.get('/api/finance/transfers/').data
        self.assertEqual(len(transfers_list), 2)
        self.assertEqual(Decimal(transfers_list[0]['fee']), Decimal('0.00'))
        self.assertEqual(Decimal(transfers_list[1]['fee']), Decimal('15.00'))
