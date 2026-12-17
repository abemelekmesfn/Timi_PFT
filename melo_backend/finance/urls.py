
from django.urls import path, include
from rest_framework.routers import DefaultRouter

from .views import (
    WalletViewSet,
    CategoryListView,
    TransactionListCreateView,
    TransferListCreateView,
    DashboardView,
)

router = DefaultRouter()
router.register('wallets', WalletViewSet, basename='wallet')

urlpatterns = [
    path('', include(router.urls)),
    path('categories/', CategoryListView.as_view()),
    path('transactions/', TransactionListCreateView.as_view()),
    path('transfers/', TransferListCreateView.as_view()),
    path('dashboard/', DashboardView.as_view()),
]
