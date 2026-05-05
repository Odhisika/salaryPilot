from django.contrib import admin
from .models import (
    Profile, Budget, Goal, IncomeLog,
    InvestmentOption, InvestmentBookmark,
    BusinessPath, Lesson, LessonProgress,
    ChatMessage, DailyExpense, DynamicMessage
)

@admin.register(Profile)
class ProfileAdmin(admin.ModelAdmin):
    list_display = ['user', 'user_type', 'currency', 'monthly_income', 'created_at']
    search_fields = ['user__username', 'user__email']

@admin.register(Budget)
class BudgetAdmin(admin.ModelAdmin):
    list_display = ['user', 'updated_at']

@admin.register(Goal)
class GoalAdmin(admin.ModelAdmin):
    list_display = ['user', 'name', 'category', 'target_amount', 'saved_amount']
    list_filter = ['category']

@admin.register(DynamicMessage)
class DynamicMessageAdmin(admin.ModelAdmin):
    list_display = ['message', 'is_active', 'created_at']
    list_filter = ['is_active']

admin.site.register(IncomeLog)
admin.site.register(InvestmentOption)
admin.site.register(BusinessPath)
admin.site.register(Lesson)
admin.site.register(LessonProgress)
admin.site.register(ChatMessage)
admin.site.register(DailyExpense)
