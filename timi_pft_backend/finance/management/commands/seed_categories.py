from django.core.management.base import BaseCommand
from finance.models import Category


class Command(BaseCommand):
    help = 'Create Timi_PFT default transaction categories'

    def handle(self, *args, **options):

        categories = [
            ('Salary', 'income', 'work'),
            ('Freelance', 'income', 'laptop'),
            ('Business', 'income', 'briefcase'),
            ('Gift', 'income', 'gift'),
            ('Other Income', 'income', 'plus-circle'),

            ('Food', 'expense', 'utensils'),
            ('Transport', 'expense', 'bus'),
            ('Shopping', 'expense', 'shopping-bag'),
            ('Bills', 'expense', 'receipt'),
            ('Health', 'expense', 'heart'),
            ('Education', 'expense', 'book'),
            ('Entertainment', 'expense', 'film'),
            ('Other Expense', 'expense', 'circle-help'),
        ]

        for name, category_type, icon in categories:
            Category.objects.get_or_create(
                user=None,
                name=name,
                category_type=category_type,
                defaults={
                    'icon': icon,
                    'color': '#102D24',
                }
            )

        self.stdout.write(
            self.style.SUCCESS(
                'Timi_PFT default categories created successfully.'
            )
        )
