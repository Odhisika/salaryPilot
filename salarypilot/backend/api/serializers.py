from rest_framework import serializers
from django.contrib.auth.models import User
from django.utils import timezone
from .models import (
    Profile, Budget, Goal, IncomeLog,
    InvestmentOption, InvestmentBookmark,
    BusinessPath, Lesson, LessonProgress, ChatMessage, DailyExpense, DynamicMessage
)


class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, min_length=6)

    class Meta:
        model = User
        fields = ['id', 'username', 'email', 'password']

    def create(self, validated_data):
        return User.objects.create_user(
            username=validated_data['username'],
            email=validated_data.get('email', ''),
            password=validated_data['password']
        )


class ProfileSerializer(serializers.ModelSerializer):
    currency_symbol        = serializers.ReadOnlyField()
    effective_monthly_income = serializers.ReadOnlyField()
    user_type_display      = serializers.SerializerMethodField()

    class Meta:
        model = Profile
        fields = [
            'user_type', 'user_type_display', 'currency', 'currency_symbol',
            'country', 'monthly_income', 'income_type',
            'rent_override', 'income_month1', 'income_month2', 'income_month3',
            'effective_monthly_income', 'daily_expense_target', 'updated_at'
        ]

    def get_user_type_display(self, obj):
        return obj.get_user_type_display()

    def update(self, instance, validated_data):
        for attr, value in validated_data.items():
            setattr(instance, attr, value)
        instance.save()
        try:
            instance.user.budget.recalculate()
        except Budget.DoesNotExist:
            Budget.objects.create(user=instance.user)
            instance.user.budget.recalculate()
        return instance


class BudgetSerializer(serializers.ModelSerializer):
    daily_spend = serializers.ReadOnlyField()
    savings = serializers.ReadOnlyField()
    investment = serializers.ReadOnlyField()
    free_spend = serializers.ReadOnlyField()

    class Meta:
        model = Budget
        fields = [
            'items', 'daily_spend', 'savings', 'investment', 'free_spend', 'updated_at'
        ]

    def validate(self, data):
        items = data.get('items')
        if items is not None:
            total = sum(float(item.get('pct', 0)) for item in items)
            if abs(total - 100) > 0.01:
                raise serializers.ValidationError(f"Percentages must sum to 100. Current: {total:.1f}")
        return data

    def update(self, instance, validated_data):
        if 'items' in validated_data:
            instance.items = validated_data['items']
        instance.save()
        instance.recalculate()
        return instance


class GoalSerializer(serializers.ModelSerializer):
    progress_pct   = serializers.ReadOnlyField()
    months_to_goal = serializers.ReadOnlyField()
    milestone      = serializers.ReadOnlyField()
    category_display = serializers.SerializerMethodField()

    class Meta:
        model = Goal
        fields = [
            'id', 'name', 'category', 'category_display',
            'target_amount', 'saved_amount', 'target_date', 'notes',
            'progress_pct', 'months_to_goal', 'milestone',
            'created_at', 'updated_at'
        ]
        read_only_fields = ['id', 'created_at', 'updated_at']

    def get_category_display(self, obj):
        return obj.get_category_display()


class IncomeLogSerializer(serializers.ModelSerializer):
    class Meta:
        model = IncomeLog
        fields = ['id', 'amount', 'source', 'date', 'notes', 'created_at']
        read_only_fields = ['id', 'created_at']


class DailyExpenseSerializer(serializers.ModelSerializer):
    category_display = serializers.SerializerMethodField()

    class Meta:
        model = DailyExpense
        fields = ['id', 'date', 'item_name', 'amount', 'category', 'category_display', 'notes', 'created_at']
        read_only_fields = ['id', 'created_at']

    def get_category_display(self, obj):
        return obj.get_category_display()


class InvestmentOptionSerializer(serializers.ModelSerializer):
    is_bookmarked = serializers.SerializerMethodField()

    class Meta:
        model = InvestmentOption
        fields = [
            'id', 'title', 'category', 'risk_level', 'min_amount_usd',
            'expected_return', 'description', 'how_to_start',
            'pros', 'cons', 'platforms', 'countries', 'is_bookmarked'
        ]

    def get_is_bookmarked(self, obj):
        request = self.context.get('request')
        if request and request.user.is_authenticated:
            return InvestmentBookmark.objects.filter(user=request.user, option=obj).exists()
        return False


class BusinessPathSerializer(serializers.ModelSerializer):
    class Meta:
        model = BusinessPath
        fields = [
            'id', 'title', 'description', 'min_capital_usd', 'max_capital_usd',
            'category', 'skills_needed', 'steps_to_start',
            'expected_income', 'risks', 'tips', 'countries'
        ]


class LessonSerializer(serializers.ModelSerializer):
    is_completed = serializers.SerializerMethodField()

    class Meta:
        model = Lesson
        fields = [
            'id', 'title', 'category', 'summary', 'content',
            'action_step', 'read_time', 'is_completed'
        ]

    def get_is_completed(self, obj):
        request = self.context.get('request')
        if request and request.user.is_authenticated:
            return LessonProgress.objects.filter(
                user=request.user, lesson=obj, completed=True).exists()
        return False


class ChatMessageSerializer(serializers.ModelSerializer):
    class Meta:
        model = ChatMessage
        fields = ['id', 'role', 'content', 'created_at']
        read_only_fields = ['id', 'created_at']


class DynamicMessageSerializer(serializers.ModelSerializer):
    class Meta:
        model = DynamicMessage
        fields = ['id', 'message', 'created_at']
