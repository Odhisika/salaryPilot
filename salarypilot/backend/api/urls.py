from django.urls import path
from rest_framework_simplejwt.views import TokenRefreshView
from . import views

urlpatterns = [
    # Auth
    path('register',       views.RegisterView.as_view(), name='register'),
    path('login',          views.login_view,              name='login'),
    path('token/refresh',  TokenRefreshView.as_view(),    name='token_refresh'),

    # Profile & Budget
    path('profile',          views.ProfileView.as_view(),  name='profile'),
    path('calculate-budget', views.calculate_budget,       name='calculate_budget'),
    path('budget',           views.BudgetView.as_view(),   name='budget'),

    # Goals
    path('goals',       views.GoalListCreateView.as_view(), name='goals'),
    path('goals/<int:pk>', views.GoalDetailView.as_view(), name='goal_detail'),

    # Income log (for non-salaried)
    path('income-log',              views.IncomeLogListCreateView.as_view(), name='income_log'),
    path('income-log/summary',      views.income_log_summary,               name='income_log_summary'),  # must be before <int:pk>
    path('income-log/<int:pk>',     views.IncomeLogDetailView.as_view(),    name='income_log_detail'),

    # Daily Expense Log
    path('expenses',              views.DailyExpenseListCreateView.as_view(), name='expense_list'),
    path('expenses/summary',      views.daily_expense_summary,               name='expense_summary'),  # before <int:pk>
    path('expenses/<int:pk>',     views.DailyExpenseDetailView.as_view(),    name='expense_detail'),
    path('expenses/target',       views.update_daily_target,                 name='expense_target'),

    # Investments
    path('investments',                  views.investment_list,     name='investments'),
    path('investments/bookmarks',        views.my_bookmarks,        name='my_bookmarks'),  # before <int:pk>
    path('investments/<int:pk>',         views.investment_detail,   name='investment_detail'),
    path('investments/<int:pk>/bookmark',views.investment_bookmark, name='investment_bookmark'),

    # Business paths
    path('business-paths',          views.business_path_list,   name='business_paths'),
    path('business-paths/<int:pk>', views.business_path_detail, name='business_path_detail'),

    # Lessons
    path('lessons',                    views.lesson_list,         name='lessons'),
    path('lessons/progress',           views.my_lesson_progress,  name='lesson_progress'),  # before <int:pk>
    path('lessons/<int:pk>',           views.lesson_detail,       name='lesson_detail'),
    path('lessons/<int:pk>/complete',  views.lesson_complete,     name='lesson_complete'),

    # AI Advisor
    path('chat',       views.chat_send,    name='chat_send'),
    path('chat/history', views.chat_history, name='chat_history'),
    path('chat/clear',  views.chat_clear,   name='chat_clear'),

    # Dashboard
    path('dashboard', views.dashboard, name='dashboard'),
]
