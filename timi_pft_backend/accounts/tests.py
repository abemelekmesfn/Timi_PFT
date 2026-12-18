from django.contrib.auth.models import User
from rest_framework import status
from rest_framework.test import APITestCase


class AuthEndpointsTests(APITestCase):
    def test_register_and_obtain_and_refresh_token(self):
        register_res = self.client.post(
            '/api/accounts/register/',
            {
                'username': 'timipftuser',
                'email': 'timi_pft@example.com',
                'password': 'StrongPassword123!',
            },
            format='json',
        )
        self.assertEqual(register_res.status_code, status.HTTP_201_CREATED)
        self.assertEqual(User.objects.count(), 1)

        token_res = self.client.post(
            '/api/accounts/token/',
            {'username': 'timipftuser', 'password': 'StrongPassword123!'},
            format='json',
        )
        self.assertEqual(token_res.status_code, status.HTTP_200_OK)
        self.assertIn('access', token_res.data)
        self.assertIn('refresh', token_res.data)

        refresh_res = self.client.post(
            '/api/accounts/token/refresh/',
            {'refresh': token_res.data['refresh']},
            format='json',
        )
        self.assertEqual(refresh_res.status_code, status.HTTP_200_OK)
        self.assertIn('access', refresh_res.data)

    def test_duplicate_email_case_insensitive_rejected(self):
        User.objects.create_user(
            username='firstuser',
            email='User@Example.com',
            password='StrongPassword123!',
        )

        res = self.client.post(
            '/api/accounts/register/',
            {
                'username': 'seconduser',
                'email': 'user@example.com',
                'password': 'StrongPassword123!',
            },
            format='json',
        )
        self.assertEqual(res.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('email', res.data)
