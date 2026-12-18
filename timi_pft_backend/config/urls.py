
from django.contrib import admin
from django.urls import path, include

from rest_framework_simplejwt.views import (
    TokenObtainPairView,
    TokenRefreshView,
)

from accounts.views import RegisterView
from .views import health_check

urlpatterns = [
    path('admin/', admin.site.urls),
    path('api/health/', health_check, name='health-check'),

    path('api/accounts/register/', RegisterView.as_view()),
    path('api/accounts/token/', TokenObtainPairView.as_view()),
    path('api/accounts/token/refresh/', TokenRefreshView.as_view()),

    path('api/finance/', include('finance.urls')),
]
