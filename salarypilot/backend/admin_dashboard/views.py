from django.shortcuts import render, redirect
from django.contrib.auth.decorators import user_passes_test
from django.contrib.auth import authenticate, login, logout
from django.http import JsonResponse
from django.db.models import Count, Sum, Avg, Q, F
from django.utils import timezone
from datetime import timedelta
import json

from api.models import (
    Profile, Goal, IncomeLog, DailyExpense, LessonProgress,
    Budget, InvestmentOption, BusinessPath, Lesson,
    ChatMessage, DynamicMessage
)
from django.contrib.auth.models import User
from django.views.decorators.csrf import csrf_exempt
from django.forms.models import model_to_dict


def is_admin(user):
    return user.is_authenticated and user.is_staff


def admin_login(request):
    """Custom login view for admin dashboard"""
    if request.method == 'POST':
        username = request.POST.get('username')
        password = request.POST.get('password')
        user = authenticate(username=username, password=password)
        if user and user.is_staff:
            login(request, user)
            return redirect('admin_dashboard')
        else:
            error = 'Invalid credentials or insufficient permissions'
            return render(request, 'admin_dashboard/login.html', {'error': error})
    return render(request, 'admin_dashboard/login.html')


def admin_logout(request):
    """Logout view"""
    logout(request)
    return redirect('admin_login')


def is_admin(user):
    return user.is_authenticated and user.is_staff


@user_passes_test(is_admin)
def dashboard(request):
    """Main dashboard view"""
    return render(request, 'admin_dashboard/index.html')


@user_passes_test(is_admin)
def api_stats(request):
    """API endpoint for dashboard stats"""
    now = timezone.now()
    last_30 = now - timedelta(days=30)

    # User stats
    total_users = User.objects.count()
    new_users_30d = User.objects.filter(date_joined__gte=last_30).count()
    active_users_30d = User.objects.filter(
        Q(income_logs__created_at__gte=last_30) |
        Q(daily_expenses__created_at__gte=last_30)
    ).distinct().count()

    # Finance stats (last 30 days)
    total_income = IncomeLog.objects.filter(created_at__gte=last_30).aggregate(
        total=Sum('amount'))['total'] or 0
    total_expenses = DailyExpense.objects.filter(created_at__gte=last_30).aggregate(
        total=Sum('amount'))['total'] or 0
    income_count = IncomeLog.objects.filter(created_at__gte=last_30).count()
    expense_count = DailyExpense.objects.filter(created_at__gte=last_30).count()

    # Goals
    total_goals = Goal.objects.count()
    completed_goals = Goal.objects.filter(saved_amount__gte=F('target_amount')).count()

    # Currency distribution
    currency_dist = Profile.objects.values('currency').annotate(
        count=Count('currency')).order_by('-count')

    return JsonResponse({
        'users': {
            'total': total_users,
            'new_30d': new_users_30d,
            'active_30d': active_users_30d,
        },
        'finance': {
            'total_income_30d': float(total_income),
            'total_expenses_30d': float(total_expenses),
            'tx_count_30d': income_count + expense_count,
        },
        'goals': {
            'total': total_goals,
            'completed': completed_goals,
        },
        'currency_distribution': list(currency_dist),
    })


@user_passes_test(is_admin)
def api_goals(request):
    """API endpoint for all goals"""
    goals = Goal.objects.select_related('user__profile').all().order_by('-created_at')[:100]
    data = []
    for goal in goals:
        data.append({
            'id': goal.id,
            'username': goal.user.username,
            'name': goal.name,
            'target_amount': float(goal.target_amount),
            'saved_amount': float(goal.saved_amount),
            'progress_pct': goal.progress_pct,
            'category': goal.category,
            'currency_symbol': goal.user.profile.currency_symbol,
        })
    return JsonResponse({'goals': data})


@user_passes_test(is_admin)
def api_transactions(request):
    """API endpoint for recent transactions (Income + Expense)"""
    # Get last 50 of each and combine
    incomes = IncomeLog.objects.select_related('user__profile').all().order_by('-created_at')[:50]
    expenses = DailyExpense.objects.select_related('user__profile').all().order_by('-created_at')[:50]
    
    transactions = []
    for inc in incomes:
        transactions.append({
            'user': inc.user.username,
            'type': 'Income',
            'amount': float(inc.amount),
            'category': inc.source or 'General',
            'date': inc.created_at.isoformat(),
            'currency_symbol': inc.user.profile.currency_symbol,
        })
    
    for exp in expenses:
        transactions.append({
            'user': exp.user.username,
            'type': 'Expense',
            'amount': float(exp.amount),
            'category': exp.get_category_display(),
            'date': exp.created_at.isoformat(),
            'currency_symbol': exp.user.profile.currency_symbol,
        })
    
    # Sort by date descending
    transactions.sort(key=lambda x: x['date'], reverse=True)
    
    return JsonResponse({'transactions': transactions[:100]})



@user_passes_test(is_admin)
def api_users(request):
    """API endpoint for user list"""
    now = timezone.now()
    last_30 = now - timedelta(days=30)
    
    users = User.objects.select_related('profile').all().order_by('-date_joined')[:100]
    data = []
    for user in users:
        profile = getattr(user, 'profile', None)
        
        # Check if user has any activity in last 30 days
        has_recent_activity = IncomeLog.objects.filter(user=user, created_at__gte=last_30).exists() or \
                             DailyExpense.objects.filter(user=user, created_at__gte=last_30).exists()
        
        data.append({
            'id': user.id,
            'username': user.username,
            'email': user.email,
            'date_joined': user.date_joined.isoformat(),
            'is_active': user.is_active,
            'is_recent_active': has_recent_activity,
            'is_staff': user.is_staff,
            'currency': profile.currency if profile else 'N/A',
            'monthly_income': float(profile.effective_monthly_income) if profile else 0,
        })
    return JsonResponse({'users': data})


def _serialize_investment(item):
    return {
        'id': item.id,
        'title': item.title,
        'category': item.category,
        'risk_level': item.risk_level,
        'min_amount': float(item.min_amount),
        'min_amount_usd': float(item.min_amount_usd),
        'expected_return': item.expected_return,
        'description': item.description,
        'how_to_start': item.how_to_start,
        'pros': item.pros,
        'cons': item.cons,
        'platforms': item.platforms,
        'countries': item.countries,
        'is_active': item.is_active,
        'order': item.order,
    }


@csrf_exempt
@user_passes_test(is_admin)
def api_investments(request):
    """CRUD for InvestmentOption"""
    if request.method == 'GET':
        items = InvestmentOption.objects.all().order_by('order')
        return JsonResponse({'items': [_serialize_investment(i) for i in items]})

    if request.method == 'POST':
        data = json.loads(request.body)
        # Only accept known scalar fields from form
        allowed = ['title', 'category', 'risk_level', 'min_amount', 'min_amount_usd',
                   'expected_return', 'description', 'how_to_start', 'is_active', 'order']
        clean = {k: v for k, v in data.items() if k in allowed}
        item = InvestmentOption.objects.create(**clean)
        return JsonResponse(_serialize_investment(item), status=201)


@csrf_exempt
@user_passes_test(is_admin)
def api_investment_detail(request, pk):
    """Detail CRUD for InvestmentOption"""
    try:
        item = InvestmentOption.objects.get(pk=pk)
    except InvestmentOption.DoesNotExist:
        return JsonResponse({'error': 'Not found'}, status=404)

    if request.method == 'GET':
        return JsonResponse(_serialize_investment(item))

    if request.method == 'PUT':
        data = json.loads(request.body)
        allowed = ['title', 'category', 'risk_level', 'min_amount', 'min_amount_usd',
                   'expected_return', 'description', 'how_to_start', 'is_active', 'order']
        for key in allowed:
            if key in data:
                setattr(item, key, data[key])
        item.save()
        return JsonResponse(_serialize_investment(item))

    if request.method == 'DELETE':
        item.delete()
        return JsonResponse({'status': 'deleted'})


def _serialize_business(item):
    return {
        'id': item.id,
        'title': item.title,
        'category': item.category,
        'description': item.description,
        'min_capital_usd': float(item.min_capital_usd),
        'max_capital_usd': float(item.max_capital_usd),
        'expected_income': item.expected_income,
        'skills_needed': item.skills_needed,
        'steps_to_start': item.steps_to_start,
        'risks': item.risks,
        'tips': item.tips,
        'countries': item.countries,
        'is_active': item.is_active,
        'order': item.order,
    }


@csrf_exempt
@user_passes_test(is_admin)
def api_business_paths(request):
    """CRUD for BusinessPath"""
    if request.method == 'GET':
        items = BusinessPath.objects.all().order_by('order')
        return JsonResponse({'items': [_serialize_business(i) for i in items]})

    if request.method == 'POST':
        data = json.loads(request.body)
        allowed = ['title', 'category', 'description', 'min_capital_usd', 'max_capital_usd',
                   'expected_income', 'is_active', 'order']
        clean = {k: v for k, v in data.items() if k in allowed}
        item = BusinessPath.objects.create(**clean)
        return JsonResponse(_serialize_business(item), status=201)


@csrf_exempt
@user_passes_test(is_admin)
def api_business_path_detail(request, pk):
    try:
        item = BusinessPath.objects.get(pk=pk)
    except BusinessPath.DoesNotExist:
        return JsonResponse({'error': 'Not found'}, status=404)

    if request.method == 'GET':
        return JsonResponse(_serialize_business(item))

    if request.method == 'PUT':
        data = json.loads(request.body)
        allowed = ['title', 'category', 'description', 'min_capital_usd', 'max_capital_usd',
                   'expected_income', 'is_active', 'order']
        for key in allowed:
            if key in data:
                setattr(item, key, data[key])
        item.save()
        return JsonResponse(_serialize_business(item))

    if request.method == 'DELETE':
        item.delete()
        return JsonResponse({'status': 'deleted'})


def _serialize_lesson(item):
    return {
        'id': item.id,
        'title': item.title,
        'category': item.category,
        'summary': item.summary,
        'content': item.content,
        'action_step': item.action_step,
        'read_time': item.read_time,
        'order': item.order,
        'is_active': item.is_active,
    }


@csrf_exempt
@user_passes_test(is_admin)
def api_lessons(request):
    """CRUD for Lesson"""
    if request.method == 'GET':
        items = Lesson.objects.all().order_by('category', 'order')
        return JsonResponse({'items': [_serialize_lesson(i) for i in items]})

    if request.method == 'POST':
        data = json.loads(request.body)
        allowed = ['title', 'category', 'summary', 'content', 'action_step',
                   'read_time', 'order', 'is_active']
        clean = {k: v for k, v in data.items() if k in allowed}
        item = Lesson.objects.create(**clean)
        return JsonResponse(_serialize_lesson(item), status=201)


@csrf_exempt
@user_passes_test(is_admin)
def api_lesson_detail(request, pk):
    try:
        item = Lesson.objects.get(pk=pk)
    except Lesson.DoesNotExist:
        return JsonResponse({'error': 'Not found'}, status=404)

    if request.method == 'GET':
        return JsonResponse(_serialize_lesson(item))

    if request.method == 'PUT':
        data = json.loads(request.body)
        allowed = ['title', 'category', 'summary', 'content', 'action_step',
                   'read_time', 'order', 'is_active']
        for key in allowed:
            if key in data:
                setattr(item, key, data[key])
        item.save()
        return JsonResponse(_serialize_lesson(item))

    if request.method == 'DELETE':
        item.delete()
        return JsonResponse({'status': 'deleted'})


def _serialize_message(item):
    return {
        'id': item.id,
        'message': item.message,
        'is_active': item.is_active,
        'created_at': item.created_at.isoformat(),
    }


@csrf_exempt
@user_passes_test(is_admin)
def api_messages(request):
    """CRUD for DynamicMessage"""
    if request.method == 'GET':
        items = DynamicMessage.objects.all().order_by('-created_at')
        return JsonResponse({'items': [_serialize_message(i) for i in items]})

    if request.method == 'POST':
        data = json.loads(request.body)
        item = DynamicMessage.objects.create(
            message=data.get('message', ''),
            is_active=data.get('is_active', True)
        )
        return JsonResponse(_serialize_message(item), status=201)


@csrf_exempt
@user_passes_test(is_admin)
def api_message_detail(request, pk):
    try:
        item = DynamicMessage.objects.get(pk=pk)
    except DynamicMessage.DoesNotExist:
        return JsonResponse({'error': 'Not found'}, status=404)

    if request.method == 'GET':
        return JsonResponse(_serialize_message(item))

    if request.method == 'PUT':
        data = json.loads(request.body)
        if 'message' in data:
            item.message = data['message']
        if 'is_active' in data:
            item.is_active = data['is_active']
        item.save()
        return JsonResponse(_serialize_message(item))

    if request.method == 'DELETE':
        item.delete()
        return JsonResponse({'status': 'deleted'})


@user_passes_test(is_admin)
def api_chats(request):
    """List for ChatMessage"""
    items = ChatMessage.objects.select_related('user').all().order_by('-created_at')[:200]
    data = []
    for chat in items:
        data.append({
            'id': chat.id,
            'username': chat.user.username,
            'role': chat.role,
            'content': chat.content,
            'created_at': chat.created_at.isoformat(),
        })
    return JsonResponse({'items': data})


@csrf_exempt
@user_passes_test(is_admin)
def api_user_detail(request, user_id):
    """API endpoint for user detail and deletion"""
    try:
        user = User.objects.select_related('profile').get(id=user_id)
        
        if request.method == 'DELETE':
            # Don't let admin delete themselves by accident easily
            if user.id == request.user.id:
                return JsonResponse({'error': 'Cannot delete your own admin account'}, status=400)
            user.delete()
            return JsonResponse({'status': 'deleted'})

        profile = getattr(user, 'profile', None)
        
        # Get user's goals
        goals_qs = Goal.objects.filter(user=user)
        goals = []
        for g in goals_qs:
            goals.append({
                'id': g.id,
                'name': g.name,
                'target_amount': float(g.target_amount),
                'saved_amount': float(g.saved_amount),
                'progress_pct': g.progress_pct,
            })
        
        # Get recent income logs
        income_qs = IncomeLog.objects.filter(user=user).order_by('-created_at')[:10]
        income_logs = []
        for log in income_qs:
            income_logs.append({
                'id': log.id,
                'amount': float(log.amount),
                'source': log.source,
                'created_at': log.created_at.isoformat(),
            })
        
        # Get recent expenses
        expense_qs = DailyExpense.objects.filter(user=user).order_by('-created_at')[:10]
        expenses = []
        for exp in expense_qs:
            expenses.append({
                'id': exp.id,
                'amount': float(exp.amount),
                'category': exp.get_category_display(),
                'created_at': exp.created_at.isoformat(),
            })
        
        return JsonResponse({
            'user': {
                'id': user.id,
                'username': user.username,
                'email': user.email,
                'date_joined': user.date_joined.isoformat(),
                'is_active': user.is_active,
                'is_staff': user.is_staff,
                'last_login': user.last_login.isoformat() if user.last_login else None,
            },
            'profile': {
                'currency': profile.currency if profile else 'N/A',
                'monthly_income': float(profile.effective_monthly_income) if profile else 0,
                'user_type': profile.user_type if profile else 'N/A',
                'currency_symbol': profile.currency_symbol if profile else 'N/A',
                'country': profile.country if profile else 'N/A',
            } if profile else None,
            'goals': goals,
            'income_logs': income_logs,
            'expenses': expenses,
        })
    except User.DoesNotExist:
        return JsonResponse({'error': 'User not found'}, status=404)
