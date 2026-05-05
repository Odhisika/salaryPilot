import os, json, urllib.request, urllib.error
from rest_framework import generics, status, permissions
from rest_framework.decorators import api_view, permission_classes
from rest_framework.response import Response
from rest_framework_simplejwt.tokens import RefreshToken
from django.contrib.auth import authenticate
from django.contrib.auth.models import User
from django.utils import timezone

from .models import (
    Profile, Budget, Goal, IncomeLog,
    InvestmentOption, InvestmentBookmark,
    BusinessPath, Lesson, LessonProgress, ChatMessage, DailyExpense, DynamicMessage
)
from .serializers import (
    RegisterSerializer, ProfileSerializer, BudgetSerializer,
    GoalSerializer, IncomeLogSerializer, DailyExpenseSerializer,
    InvestmentOptionSerializer,
    BusinessPathSerializer, LessonSerializer, ChatMessageSerializer,
    DynamicMessageSerializer
)


# ─── Auth ─────────────────────────────────────────────────────────────────────

class RegisterView(generics.CreateAPIView):
    queryset = User.objects.all()
    serializer_class = RegisterSerializer
    permission_classes = [permissions.AllowAny]

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()
        refresh = RefreshToken.for_user(user)
        return Response({
            'user': serializer.data,
            'refresh': str(refresh),
            'access': str(refresh.access_token),
        }, status=status.HTTP_201_CREATED)


@api_view(['POST'])
@permission_classes([permissions.AllowAny])
def login_view(request):
    username = request.data.get('username')
    password = request.data.get('password')
    user = authenticate(username=username, password=password)
    if not user:
        return Response({'error': 'Invalid credentials'}, status=status.HTTP_401_UNAUTHORIZED)
    refresh = RefreshToken.for_user(user)
    return Response({
        'refresh': str(refresh),
        'access': str(refresh.access_token),
        'user': {'id': user.id, 'username': user.username, 'email': user.email}
    })


# ─── Profile ──────────────────────────────────────────────────────────────────

class ProfileView(generics.RetrieveUpdateAPIView):
    serializer_class = ProfileSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_object(self):
        profile, _ = Profile.objects.get_or_create(user=self.request.user)
        return profile


# ─── Budget ───────────────────────────────────────────────────────────────────

@api_view(['POST'])
@permission_classes([permissions.IsAuthenticated])
def calculate_budget(request):
    try:
        budget = request.user.budget
    except Budget.DoesNotExist:
        budget = Budget.objects.create(user=request.user)

    serializer = BudgetSerializer(budget, data=request.data, partial=True)
    if serializer.is_valid():
        serializer.save()
        budget.refresh_from_db()
        return Response(BudgetSerializer(budget).data)
    return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)


class BudgetView(generics.RetrieveUpdateAPIView):
    serializer_class = BudgetSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_object(self):
        budget, _ = Budget.objects.get_or_create(user=self.request.user)
        return budget


# ─── Goals ────────────────────────────────────────────────────────────────────

class GoalListCreateView(generics.ListCreateAPIView):
    serializer_class = GoalSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return Goal.objects.filter(user=self.request.user).order_by('-created_at')

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)


class GoalDetailView(generics.RetrieveUpdateDestroyAPIView):
    serializer_class = GoalSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return Goal.objects.filter(user=self.request.user)

    def partial_update(self, request, *args, **kwargs):
        kwargs['partial'] = True
        return self.update(request, *args, **kwargs)


# ─── Income Log (for non-salaried users) ─────────────────────────────────────

class IncomeLogListCreateView(generics.ListCreateAPIView):
    serializer_class = IncomeLogSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        qs = IncomeLog.objects.filter(user=self.request.user)
        # Optional date filter ?month=2024-01
        month = self.request.query_params.get('month')
        if month:
            try:
                year, m = month.split('-')
                qs = qs.filter(date__year=int(year), date__month=int(m))
            except Exception:
                pass
        return qs

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)


class IncomeLogDetailView(generics.DestroyAPIView):
    serializer_class = IncomeLogSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return IncomeLog.objects.filter(user=self.request.user)


@api_view(['GET'])
@permission_classes([permissions.IsAuthenticated])
def income_log_summary(request):
    """Returns daily/weekly/monthly totals for the income log."""
    from django.db.models import Sum
    from datetime import date, timedelta

    today = date.today()
    week_start = today - timedelta(days=today.weekday())
    month_start = today.replace(day=1)

    logs = IncomeLog.objects.filter(user=request.user)
    today_total  = logs.filter(date=today).aggregate(t=Sum('amount'))['t'] or 0
    week_total   = logs.filter(date__gte=week_start).aggregate(t=Sum('amount'))['t'] or 0
    month_total  = logs.filter(date__gte=month_start).aggregate(t=Sum('amount'))['t'] or 0

    recent = logs[:10]
    return Response({
        'today':  float(today_total),
        'week':   float(week_total),
        'month':  float(month_total),
        'recent': IncomeLogSerializer(recent, many=True).data,
    })


# ─── Daily Expense Log ────────────────────────────────────────────────────────

class DailyExpenseListCreateView(generics.ListCreateAPIView):
    serializer_class = DailyExpenseSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        from datetime import date, timedelta

        qs = DailyExpense.objects.filter(user=self.request.user)
        date_filter = self.request.query_params.get('date')
        period = self.request.query_params.get('period')
        if date_filter:
            try:
                import datetime
                d = datetime.date.fromisoformat(date_filter)
                qs = qs.filter(date=d)
            except (ValueError, TypeError):
                pass
        elif period:
            today = date.today()
            if period == 'day':
                qs = qs.filter(date=today)
            elif period == 'week':
                week_start = today - timedelta(days=today.weekday())
                qs = qs.filter(date__gte=week_start)
            elif period == 'month':
                qs = qs.filter(date__year=today.year, date__month=today.month)
            elif period == 'year':
                qs = qs.filter(date__year=today.year)
        return qs

    def perform_create(self, serializer):
        serializer.save(user=self.request.user)


class DailyExpenseDetailView(generics.RetrieveUpdateDestroyAPIView):
    serializer_class = DailyExpenseSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return DailyExpense.objects.filter(user=self.request.user)

    def partial_update(self, request, *args, **kwargs):
        kwargs['partial'] = True
        return self.update(request, *args, **kwargs)


@api_view(['GET'])
@permission_classes([permissions.IsAuthenticated])
def daily_expense_summary(request):
    """Returns spending totals + today's items + has_logged_today flag."""
    from django.db.models import Sum
    from datetime import date, timedelta

    today = date.today()
    week_start  = today - timedelta(days=today.weekday())
    month_start = today.replace(day=1)
    year_start  = today.replace(month=1, day=1)

    expenses = DailyExpense.objects.filter(user=request.user)

    today_total    = expenses.filter(date=today).aggregate(t=Sum('amount'))['t'] or 0
    week_total     = expenses.filter(date__gte=week_start).aggregate(t=Sum('amount'))['t'] or 0
    month_total    = expenses.filter(date__gte=month_start).aggregate(t=Sum('amount'))['t'] or 0
    year_total     = expenses.filter(date__gte=year_start).aggregate(t=Sum('amount'))['t'] or 0
    lifetime_total = expenses.aggregate(t=Sum('amount'))['t'] or 0

    today_items = expenses.filter(date=today)
    has_logged_today = today_items.exists()
    category_totals = {
        entry['category']: float(entry['total'] or 0)
        for entry in today_items.values('category').annotate(total=Sum('amount'))
    }

    # Determine effective daily target
    try:
        profile = request.user.profile
        if profile.daily_expense_target is not None:
            daily_target = float(profile.daily_expense_target)
        else:
            try:
                daily_target = float(request.user.budget.daily_spend)
            except Exception:
                daily_target = 0.0
    except Exception:
        daily_target = 0.0

    today_pct = round((float(today_total) / daily_target * 100), 1) if daily_target > 0 else 0
    met_target = float(today_total) <= daily_target if daily_target > 0 else None
    today_remaining = round(daily_target - float(today_total), 2) if daily_target > 0 else 0.0

    return Response({
        'today':           float(today_total),
        'week':            float(week_total),
        'month':           float(month_total),
        'year':            float(year_total),
        'lifetime':        float(lifetime_total),
        'daily_target':    daily_target,
        'today_pct':       today_pct,
        'today_remaining': today_remaining,
        'met_target':      met_target,
        'has_logged_today': has_logged_today,
        'category_totals': category_totals,
        'today_items':     DailyExpenseSerializer(today_items, many=True).data,
    })


@api_view(['PATCH'])
@permission_classes([permissions.IsAuthenticated])
def update_daily_target(request):
    """Update the user's personal daily expense target."""
    target = request.data.get('daily_expense_target')
    try:
        target = float(target)
        if target < 0:
            return Response({'error': 'Target must be positive'}, status=status.HTTP_400_BAD_REQUEST)
        profile, _ = Profile.objects.get_or_create(user=request.user)
        profile.daily_expense_target = target
        profile.save()
        return Response({'daily_expense_target': target})
    except (TypeError, ValueError):
        return Response({'error': 'Invalid target value'}, status=status.HTTP_400_BAD_REQUEST)


# ─── Investments ──────────────────────────────────────────────────────────────

@api_view(['GET'])
@permission_classes([permissions.IsAuthenticated])
def investment_list(request):
    """Returns all investment options, filtered by risk level if provided."""
    qs = InvestmentOption.objects.filter(is_active=True)
    risk = request.query_params.get('risk')
    if risk:
        qs = qs.filter(risk_level=risk)
    serializer = InvestmentOptionSerializer(qs, many=True, context={'request': request})
    return Response(serializer.data)


@api_view(['GET'])
@permission_classes([permissions.IsAuthenticated])
def investment_detail(request, pk):
    try:
        option = InvestmentOption.objects.get(pk=pk, is_active=True)
    except InvestmentOption.DoesNotExist:
        return Response({'error': 'Not found'}, status=status.HTTP_404_NOT_FOUND)
    return Response(InvestmentOptionSerializer(option, context={'request': request}).data)


@api_view(['POST', 'DELETE'])
@permission_classes([permissions.IsAuthenticated])
def investment_bookmark(request, pk):
    try:
        option = InvestmentOption.objects.get(pk=pk)
    except InvestmentOption.DoesNotExist:
        return Response({'error': 'Not found'}, status=status.HTTP_404_NOT_FOUND)

    if request.method == 'POST':
        InvestmentBookmark.objects.get_or_create(user=request.user, option=option)
        return Response({'bookmarked': True})
    else:
        InvestmentBookmark.objects.filter(user=request.user, option=option).delete()
        return Response({'bookmarked': False})


@api_view(['GET'])
@permission_classes([permissions.IsAuthenticated])
def my_bookmarks(request):
    bookmarks = InvestmentBookmark.objects.filter(user=request.user).select_related('option')
    options = [b.option for b in bookmarks]
    return Response(InvestmentOptionSerializer(options, many=True, context={'request': request}).data)


# ─── Business Paths ───────────────────────────────────────────────────────────

@api_view(['GET'])
@permission_classes([permissions.IsAuthenticated])
def business_path_list(request):
    """
    Returns business paths filtered by savings amount.
    ?savings_usd=200 returns paths where min_capital_usd <= 200
    """
    qs = BusinessPath.objects.filter(is_active=True)
    savings_usd = request.query_params.get('savings_usd')
    if savings_usd:
        try:
            amount = float(savings_usd)
            qs = qs.filter(min_capital_usd__lte=amount)
        except ValueError:
            pass
    return Response(BusinessPathSerializer(qs, many=True).data)


@api_view(['GET'])
@permission_classes([permissions.IsAuthenticated])
def business_path_detail(request, pk):
    try:
        path = BusinessPath.objects.get(pk=pk, is_active=True)
    except BusinessPath.DoesNotExist:
        return Response({'error': 'Not found'}, status=status.HTTP_404_NOT_FOUND)
    return Response(BusinessPathSerializer(path).data)


# ─── Lessons ──────────────────────────────────────────────────────────────────

@api_view(['GET'])
@permission_classes([permissions.IsAuthenticated])
def lesson_list(request):
    qs = Lesson.objects.filter(is_active=True)
    category = request.query_params.get('category')
    if category:
        qs = qs.filter(category=category)
    return Response(LessonSerializer(qs, many=True, context={'request': request}).data)


@api_view(['GET'])
@permission_classes([permissions.IsAuthenticated])
def lesson_detail(request, pk):
    try:
        lesson = Lesson.objects.get(pk=pk, is_active=True)
    except Lesson.DoesNotExist:
        return Response({'error': 'Not found'}, status=status.HTTP_404_NOT_FOUND)
    return Response(LessonSerializer(lesson, context={'request': request}).data)


@api_view(['POST'])
@permission_classes([permissions.IsAuthenticated])
def lesson_complete(request, pk):
    try:
        lesson = Lesson.objects.get(pk=pk)
    except Lesson.DoesNotExist:
        return Response({'error': 'Not found'}, status=status.HTTP_404_NOT_FOUND)
    progress, created = LessonProgress.objects.get_or_create(user=request.user, lesson=lesson)
    if not progress.completed:
        progress.completed = True
        progress.completed_at = timezone.now()
        progress.save()
    return Response({'completed': True, 'lesson_id': pk})


@api_view(['GET'])
@permission_classes([permissions.IsAuthenticated])
def my_lesson_progress(request):
    total   = Lesson.objects.filter(is_active=True).count()
    done    = LessonProgress.objects.filter(user=request.user, completed=True).count()
    return Response({'total': total, 'completed': done, 'pct': round(done/total*100, 1) if total else 0})


# ─── AI Advisor Chat ──────────────────────────────────────────────────────────

@api_view(['GET'])
@permission_classes([permissions.IsAuthenticated])
def chat_history(request):
    messages = ChatMessage.objects.filter(user=request.user).order_by('created_at')[:50]
    return Response(ChatMessageSerializer(messages, many=True).data)


@api_view(['POST'])
@permission_classes([permissions.IsAuthenticated])
def chat_send(request):
    user_message = request.data.get('message', '').strip()
    if not user_message:
        return Response({'error': 'Message cannot be empty'}, status=status.HTTP_400_BAD_REQUEST)

    # Save user message
    ChatMessage.objects.create(user=request.user, role='user', content=user_message)

    # Build context from user's financial profile
    profile = None
    budget = None
    goals = Goal.objects.none()
    try:
        profile = request.user.profile
        budget  = request.user.budget
        goals   = Goal.objects.filter(user=request.user)
        savings_total = sum(float(g.saved_amount) for g in goals)

        budget_str = ", ".join(f"{item.get('name', 'Item')} {item.get('pct', 0)}%" for item in budget.items)
        financial_context = f"""
User financial profile:
- User type: {profile.get_user_type_display()}
- Country: {profile.country}
- Currency: {profile.currency} ({profile.currency_symbol})
- Monthly income: {profile.currency_symbol}{profile.effective_monthly_income}
- Monthly savings allocation: {profile.currency_symbol}{budget.savings}
- Monthly investment allocation: {profile.currency_symbol}{budget.investment}
- Total saved across goals: {profile.currency_symbol}{savings_total:.2f}
- Number of active goals: {goals.count()}
- Budget breakdown: {budget_str}
"""
    except Exception:
        financial_context = "User profile not yet set up."

    # Get recent chat history for context (last 10 messages)
    recent_messages = list(ChatMessage.objects.filter(user=request.user).order_by('-created_at')[:10])
    recent_messages.reverse()
    history = [{"role": m.role, "content": m.content} for m in recent_messages[:-1]]

    system_prompt = f"""You are a knowledgeable, practical, and empathetic financial advisor for African users. You speak plainly — no jargon, no condescension. You understand the African economic reality: irregular incomes, mobile money, high inflation, limited banking access, family financial pressures, and the entrepreneurial spirit.

Your role is to:
1. Give concrete, actionable financial advice tailored to the user's actual situation
2. Recommend appropriate savings, investment, and business strategies for their income level
3. Guide unemployed users on micro-savings and low-capital business ideas
4. Explain financial concepts simply, with African examples
5. Be encouraging but honest — never give false hope

{financial_context}

Keep responses concise — 3 to 5 short paragraphs maximum. Always end with one specific action the user can take today or this week. Do not use emojis."""

    gemini_key = os.environ.get('GEMINI_API_KEY', '')
    gemini_model = os.environ.get('GEMINI_MODEL', 'gemini-2.5-flash').strip()
    anthropic_key = os.environ.get('ANTHROPIC_API_KEY', '')
    deepseek_key = os.environ.get('DEEPSEEK_API_KEY', '')

    reply = None
    
    # 1. Try Gemini
    if gemini_key and not reply:
        try:
            contents = []
            for m in history:
                role = "user" if m['role'] == "user" else "model"
                contents.append({"role": role, "parts": [{"text": m['content']}]})
            contents.append({"role": "user", "parts": [{"text": user_message}]})

            payload = json.dumps({
                "contents": contents,
                "system_instruction": {"parts": [{"text": system_prompt}]},
                "generationConfig": {"maxOutputTokens": 800, "temperature": 0.7}
            }).encode('utf-8')

            model_name = gemini_model if gemini_model.startswith('models/') else f"models/{gemini_model}"
            url = f"https://generativelanguage.googleapis.com/v1beta/{model_name}:generateContent"
            req = urllib.request.Request(
                url,
                data=payload,
                headers={
                    "Content-Type": "application/json",
                    "x-goog-api-key": gemini_key,
                },
                method="POST"
            )
            with urllib.request.urlopen(req, timeout=15) as resp:
                result = json.loads(resp.read())
                reply = result['candidates'][0]['content']['parts'][0]['text']
        except Exception as e:
            print(f"Gemini Error: {e}")

    # 2. Fallback to DeepSeek
    if deepseek_key and not reply:
        try:
            # DeepSeek uses OpenAI-compatible format
            payload = json.dumps({
                "model": "deepseek-chat",
                "messages": [
                    {"role": "system", "content": system_prompt},
                    *history,
                    {"role": "user", "content": user_message}
                ],
                "max_tokens": 800,
                "temperature": 0.7
            }).encode('utf-8')

            req = urllib.request.Request(
                "https://api.deepseek.com/v1/chat/completions",
                data=payload,
                headers={
                    "Authorization": f"Bearer {deepseek_key}",
                    "Content-Type": "application/json",
                },
                method="POST"
            )
            with urllib.request.urlopen(req, timeout=20) as resp:
                result = json.loads(resp.read())
                reply = result['choices'][0]['message']['content']
        except Exception as e:
            print(f"DeepSeek Error: {e}")

    # 3. Fallback to Anthropic
    if anthropic_key and not reply:
        try:
            payload = json.dumps({
                "model": "claude-3-sonnet-20240229",
                "max_tokens": 600,
                "system": system_prompt,
                "messages": history + [{"role": "user", "content": user_message}]
            }).encode('utf-8')

            req = urllib.request.Request(
                "https://api.anthropic.com/v1/messages",
                data=payload,
                headers={
                    "x-api-key": anthropic_key,
                    "anthropic-version": "2023-06-01",
                    "content-type": "application/json",
                },
                method="POST"
            )
            with urllib.request.urlopen(req, timeout=30) as resp:
                result = json.loads(resp.read())
                reply = result['content'][0]['text']
        except Exception as e:
            print(f"Anthropic Error: {e}")

    if not reply:
        reply = _build_local_advisor_reply(user_message, profile, budget, goals)

    # Save assistant reply
    ChatMessage.objects.create(user=request.user, role='assistant', content=reply)
    return Response({'reply': reply})


def _build_local_advisor_reply(user_message, profile=None, budget=None, goals=None):
    prompt = user_message.lower()
    goals = goals if goals is not None else []

    currency_symbol = getattr(profile, 'currency_symbol', '')
    income = float(profile.effective_monthly_income) if profile else 0.0
    daily_spend = float(budget.daily_spend) if budget else 0.0
    savings = float(budget.savings) if budget else 0.0
    investment = float(budget.investment) if budget else 0.0
    savings_rate = ((savings + investment) / income * 100) if income > 0 else 0.0

    if any(word in prompt for word in ['debt', 'loan', 'owing', 'owe']):
        return (
            "Start by listing every debt with its balance, monthly payment, and interest rate. "
            "Pay all minimums, then push every extra amount into the most expensive debt first.\n\n"
            "If your budget is tight, protect rent, food, transport, and essentials before adding extra debt payments. "
            "Do not spread the same extra money across multiple debts unless one is overdue and at risk of penalties.\n\n"
            "This week, write down all your debts in one list and choose the single debt you will attack first."
        )

    if any(word in prompt for word in ['emergency', 'buffer', 'rainy day']):
        target = max(daily_spend * 30, income * 0.25) if income > 0 else 0
        target_text = f"{currency_symbol}{target:,.0f}" if target > 0 else "one month of essential expenses"
        return (
            f"Your first emergency-fund target should be about {target_text}. Build it before taking bigger risks with long-term investing.\n\n"
            "Keep the fund somewhere safe and liquid, not mixed with daily spending. Small, consistent deposits matter more than waiting for a perfect month.\n\n"
            "This week, create a separate emergency-fund goal and move your first fixed deposit into it."
        )

    if any(word in prompt for word in ['invest', 't-bill', 'tbill', 'mutual fund', 'treasury']):
        if savings + investment <= 0:
            return (
                "You should start by creating a stable savings habit before taking investment risk. Even a small automatic monthly amount is enough to begin.\n\n"
                "If safety matters most, treasury bills are the simpler first step. If you want easier diversification and can leave the money longer, a low-risk mutual fund can work well.\n\n"
                "This week, decide the exact amount you can set aside every month for investing and protect that amount in your budget."
            )
        return (
            f"You currently have about {currency_symbol}{savings:,.0f} going to savings and {currency_symbol}{investment:,.0f} going to investing each month. "
            "If capital protection matters most, start with treasury bills; if you want broader exposure and a longer horizon, use a good mutual fund.\n\n"
            "Do not invest money you may need for rent, food, transport, or emergencies in the next few months. Build safety first, then scale risk gradually.\n\n"
            "This week, pick one investment vehicle only and fund it with your next planned contribution."
        )

    if any(word in prompt for word in ['business', 'side hustle', 'side business']):
        return (
            "Choose a business that matches what people already pay for around you: food, delivery, resale, printing, beauty, repairs, or digital services. Start with demand, not with excitement alone.\n\n"
            "Keep startup costs low, test with a few paying customers first, and separate business cash from personal spending from day one. A small profitable model beats a large untested one.\n\n"
            "This week, write down three business ideas, the startup cost of each, and how the first customer would actually find you."
        )

    if any(word in prompt for word in ['irregular', 'freelance', 'daily income', 'weekly income']):
        return (
            "When income is unstable, budget by percentages, not fixed lifestyle promises. Cover essentials first, then save a slice from every inflow before increasing flexible spending.\n\n"
            "A good structure is to keep a buffer in your account so low-income weeks do not destroy the whole month. Track every payment you receive and review the last three months, not just the last few days.\n\n"
            "This week, decide the percentage you will save from every inflow and follow it on the next payment you receive."
        )

    base_advice = _generate_advice(budget, goals, profile) if budget and profile else (
        "Set up your income and budget first so the advisor can tailor guidance to your real numbers."
    )
    goal_line = ""
    if goals:
        next_goal = next((g for g in goals if float(g.progress_pct) < 100), None)
        if next_goal is not None:
            goal_line = f"\n\nYour next focus should be your '{next_goal.name}' goal until it reaches a safer level."

    return (
        f"{base_advice}\n\n"
        f"Right now you are putting about {savings_rate:.0f}% of monthly income into savings and investing."
        f"{goal_line}\n\n"
        "This week, make one concrete change in your budget and keep it for the next 7 days before adjusting again."
    )



@api_view(['DELETE'])
@permission_classes([permissions.IsAuthenticated])
def chat_clear(request):
    ChatMessage.objects.filter(user=request.user).delete()
    return Response({'cleared': True})


# ─── Dashboard ────────────────────────────────────────────────────────────────

@api_view(['GET'])
@permission_classes([permissions.IsAuthenticated])
def dashboard(request):
    user = request.user
    try:
        budget  = user.budget
        profile = user.profile
    except (Budget.DoesNotExist, Profile.DoesNotExist):
        return Response({'error': 'Profile not set up yet.'}, status=status.HTTP_404_NOT_FOUND)

    goals        = Goal.objects.filter(user=user)
    lessons_done = LessonProgress.objects.filter(user=user, completed=True).count()
    total_lessons= Lesson.objects.filter(is_active=True).count()

    return Response({
        'daily_spend':     budget.daily_spend,
        'monthly_income':  profile.effective_monthly_income,
        'savings':         float(budget.savings),
        'investment':      float(budget.investment),
        'free_spend':      float(budget.free_spend),
        'currency':        profile.currency,
        'currency_symbol': profile.currency_symbol,
        'user_type':       profile.user_type,
        'advice':          _generate_advice(budget, goals, profile),
        'goals':           GoalSerializer(goals, many=True).data,
        'budget':          BudgetSerializer(budget).data,
        'lessons_done':    lessons_done,
        'total_lessons':   total_lessons,
        'dynamic_messages': _get_active_messages(),
    })


def _get_active_messages():
    return list(DynamicMessage.objects.filter(is_active=True).values_list('message', flat=True))


# ─── Advice Engine ────────────────────────────────────────────────────────────

def _generate_advice(budget, goals, profile):
    income = profile.effective_monthly_income
    if income == 0:
        if profile.user_type == 'unemployed':
            return "Start by logging any income you earn each day, no matter how small. Even saving the equivalent of $1 a day builds momentum."
        return "Set your monthly income to get your personalised plan."

    savings_pct = float(budget.savings_pct)
    inv_pct     = float(budget.investment_pct)
    rent_pct    = float(budget.rent_pct)
    total_productive = savings_pct + inv_pct

    behind_goals = [
        g for g in goals
        if float(g.progress_pct) < 25
        and g.months_to_goal is not None
        and float(g.months_to_goal) > 12
    ]

    if profile.user_type == 'unemployed':
        return "Focus on building a consistent income source first. Log every earning in the Income Tracker and set a daily savings target of even 1-2% of what you earn."
    elif rent_pct > 40:
        return "Your housing cost is above 40% of income. Look for ways to reduce it — sharing accommodation, relocating — as it is limiting your ability to save and invest."
    elif total_productive < 10:
        return "You are currently saving and investing less than 10% of your income. Aim to increase this to at least 20% to build meaningful wealth over time."
    elif behind_goals:
        return f"You are behind on your '{behind_goals[0].name}' goal. Redirecting some free spending toward savings this month will help close the gap."
    elif total_productive >= 30:
        return f"Excellent — you are putting {total_productive:.0f}% of your income to work. Keep this discipline and explore the Investment Guide to maximise your returns."
    else:
        return f"You are on a solid track. Daily budget: {profile.currency_symbol}{budget.daily_spend}. Consider exploring the Investment Guide to grow your savings faster."
