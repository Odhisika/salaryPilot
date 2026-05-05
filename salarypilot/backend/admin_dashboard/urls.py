from django.urls import path
from . import views

urlpatterns = [
    path('', views.dashboard, name='admin_dashboard'),
    path('login/', views.admin_login, name='admin_login'),
    path('logout/', views.admin_logout, name='admin_logout'),
    path('api/stats/', views.api_stats, name='admin_api_stats'),
    path('api/users/', views.api_users, name='admin_api_users'),
    path('api/user/<int:user_id>/', views.api_user_detail, name='admin_api_user_detail'),
    path('api/goals/', views.api_goals, name='admin_api_goals'),
    path('api/transactions/', views.api_transactions, name='admin_api_transactions'),
    
    path('api/investments/', views.api_investments, name='admin_api_investments'),
    path('api/investments/<int:pk>/', views.api_investment_detail, name='admin_api_investment_detail'),
    
    path('api/business-paths/', views.api_business_paths, name='admin_api_business_paths'),
    path('api/business-paths/<int:pk>/', views.api_business_path_detail, name='admin_api_business_path_detail'),
    
    path('api/lessons/', views.api_lessons, name='admin_api_lessons'),
    path('api/lessons/<int:pk>/', views.api_lesson_detail, name='admin_api_lesson_detail'),
    
    path('api/messages/', views.api_messages, name='admin_api_messages'),
    path('api/messages/<int:pk>/', views.api_message_detail, name='admin_api_message_detail'),
    
    path('api/chats/', views.api_chats, name='admin_api_chats'),

]
