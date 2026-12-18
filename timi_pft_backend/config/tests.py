from unittest.mock import patch

from django.db.utils import OperationalError
from django.test import SimpleTestCase, TestCase


class HealthCheckTests(TestCase):
    def test_health_check_returns_ok(self):
        response = self.client.get('/api/health/')
        self.assertEqual(response.status_code, 200)
        self.assertEqual(
            response.json(),
            {'status': 'ok', 'database': 'ok'},
        )


class HealthCheckFailureTests(SimpleTestCase):
    def test_health_check_returns_503_when_database_unavailable(self):
        with patch('config.views.connections') as mock_connections:
            mock_connections.__getitem__.return_value.cursor.side_effect = (
                OperationalError('connection failed')
            )
            response = self.client.get('/api/health/')

        self.assertEqual(response.status_code, 503)
        self.assertEqual(
            response.json(),
            {'status': 'error', 'database': 'unavailable'},
        )
