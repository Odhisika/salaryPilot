from django.db import models
from django.contrib.auth.models import User
from django.db.models.signals import post_save
from django.dispatch import receiver

USER_TYPE_CHOICES = [
    ('employed',   'Employed / Salary Earner'),
    ('freelance',  'Freelancer / Gig Worker'),
    ('business',   'Business Owner'),
    ('unemployed', 'Unemployed / No Regular Income'),
    ('student',    'Student'),
]
CURRENCY_CHOICES = [
    ('GHS','Ghana Cedi'),('NGN','Nigerian Naira'),('KES','Kenyan Shilling'),
    ('UGX','Ugandan Shilling'),('TZS','Tanzanian Shilling'),('ZAR','South African Rand'),
    ('ETB','Ethiopian Birr'),('XOF','West African CFA Franc'),('USD','US Dollar'),
]
CURRENCY_SYMBOLS = {
    'GHS':'₵','NGN':'₦','KES':'KSh','UGX':'USh','TZS':'TSh','ZAR':'R','ETB':'Br','XOF':'CFA','USD':'$',
}
GOAL_CATEGORY_CHOICES = [
    ('emergency_fund','Emergency Fund'),('business_capital','Business Capital'),
    ('education','Education'),('housing','Housing / Land'),('vehicle','Vehicle'),
    ('travel','Travel'),('electronics','Electronics'),('health','Health'),('other','Other'),
]
INVESTMENT_RISK_CHOICES = [
    ('very_low','Very Low'),('low','Low'),('medium','Medium'),('high','High'),('very_high','Very High'),
]
INCOME_TYPE_CHOICES = [
    ('salary','Monthly Salary'),('daily','Daily Earnings'),
    ('weekly','Weekly Earnings'),('irregular','Irregular / Project-based'),
]


class Profile(models.Model):
    user           = models.OneToOneField(User, on_delete=models.CASCADE, related_name='profile')
    user_type      = models.CharField(max_length=20, choices=USER_TYPE_CHOICES, default='employed')
    currency       = models.CharField(max_length=3, choices=CURRENCY_CHOICES, default='GHS')
    country        = models.CharField(max_length=100, default='Ghana')
    monthly_income        = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    income_type           = models.CharField(max_length=20, choices=INCOME_TYPE_CHOICES, default='salary')
    rent_override         = models.DecimalField(max_digits=12, decimal_places=2, null=True, blank=True)
    income_month1         = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    income_month2         = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    income_month3         = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    daily_expense_target  = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True)
    created_at            = models.DateTimeField(auto_now_add=True)
    updated_at     = models.DateTimeField(auto_now=True)

    def __str__(self):
        return f"{self.user.username} ({self.get_user_type_display()})"

    @property
    def currency_symbol(self):
        return CURRENCY_SYMBOLS.get(self.currency, self.currency)

    @property
    def effective_monthly_income(self):
        if self.income_type == 'irregular':
            months = [float(self.income_month1), float(self.income_month2), float(self.income_month3)]
            filled = [m for m in months if m > 0]
            return round(sum(filled) / len(filled), 2) if filled else 0
        elif self.income_type == 'daily':
            return round(float(self.monthly_income) * 30, 2)
        elif self.income_type == 'weekly':
            return round(float(self.monthly_income) * 4.33, 2)
        return float(self.monthly_income)


def default_budget_items():
    import uuid
    return [
        {"id": str(uuid.uuid4()), "name": "Rent", "pct": 25.0, "amount": 0.0, "icon": "home_outlined", "type": "expense"},
        {"id": str(uuid.uuid4()), "name": "Food", "pct": 20.0, "amount": 0.0, "icon": "restaurant_outlined", "type": "expense"},
        {"id": str(uuid.uuid4()), "name": "Transport", "pct": 10.0, "amount": 0.0, "icon": "directions_bus_outlined", "type": "expense"},
        {"id": str(uuid.uuid4()), "name": "Savings", "pct": 20.0, "amount": 0.0, "icon": "savings_outlined", "type": "savings"},
        {"id": str(uuid.uuid4()), "name": "Investment", "pct": 10.0, "amount": 0.0, "icon": "trending_up_rounded", "type": "investment"},
        {"id": str(uuid.uuid4()), "name": "Free Spend", "pct": 15.0, "amount": 0.0, "icon": "shopping_bag_outlined", "type": "free_spend"},
    ]

class Budget(models.Model):
    user           = models.OneToOneField(User, on_delete=models.CASCADE, related_name='budget')
    items          = models.JSONField(default=default_budget_items)
    updated_at     = models.DateTimeField(auto_now=True)

    def __str__(self):
        return f"{self.user.username} - Daily: {self.daily_spend}"

    @property
    def daily_spend(self):
        free_spend = sum(float(item.get('amount', 0)) for item in self.items if item.get('type') == 'free_spend')
        return round(free_spend / 30, 2)
        
    @property
    def free_spend(self):
        return sum(float(item.get('amount', 0)) for item in self.items if item.get('type') == 'free_spend')

    @property
    def savings(self):
        return sum(float(item.get('amount', 0)) for item in self.items if item.get('type') == 'savings')

    @property
    def investment(self):
        return sum(float(item.get('amount', 0)) for item in self.items if item.get('type') == 'investment')
        
    @property
    def savings_pct(self):
        return sum(float(item.get('pct', 0)) for item in self.items if item.get('type') == 'savings')

    @property
    def investment_pct(self):
        return sum(float(item.get('pct', 0)) for item in self.items if item.get('type') == 'investment')
        
    @property
    def rent_pct(self):
        for item in self.items:
            if item.get('name', '').lower() == 'rent':
                return float(item.get('pct', 0))
        return 0.0

    def recalculate(self):
        income = float(self.user.profile.effective_monthly_income)
        if self.user.profile.rent_override is not None:
            rent = float(self.user.profile.rent_override)
            remaining = income - rent
            
            for item in self.items:
                if item.get('name', '').lower() == 'rent':
                    item['amount'] = round(rent, 2)
                    
            other_items = [item for item in self.items if item.get('name', '').lower() != 'rent']
            total_other_pct = sum(float(item.get('pct', 0)) for item in other_items)
            
            for item in other_items:
                pct = float(item.get('pct', 0))
                if total_other_pct > 0:
                    item['amount'] = round(remaining * (pct / total_other_pct), 2)
                else:
                    item['amount'] = 0.0
        else:
            for item in self.items:
                pct = float(item.get('pct', 0))
                item['amount'] = round(income * pct / 100, 2)
                
        self.save()


class Goal(models.Model):
    user          = models.ForeignKey(User, on_delete=models.CASCADE, related_name='goals')
    name          = models.CharField(max_length=255)
    category      = models.CharField(max_length=30, choices=GOAL_CATEGORY_CHOICES, default='other')
    target_amount = models.DecimalField(max_digits=12, decimal_places=2)
    saved_amount  = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    target_date   = models.DateField(null=True, blank=True)
    notes         = models.TextField(blank=True)
    created_at    = models.DateTimeField(auto_now_add=True)
    updated_at    = models.DateTimeField(auto_now=True)

    @property
    def progress_pct(self):
        if self.target_amount == 0: return 0
        return round(float(self.saved_amount) / float(self.target_amount) * 100, 1)

    @property
    def milestone(self):
        p = self.progress_pct
        if p >= 100: return 'complete'
        if p >= 75: return '75'
        if p >= 50: return '50'
        if p >= 25: return '25'
        return 'started'

    @property
    def months_to_goal(self):
        try:
            monthly = float(self.user.budget.savings) + float(self.user.budget.investment)
            if monthly <= 0: return None
            remaining = float(self.target_amount) - float(self.saved_amount)
            if remaining <= 0: return 0
            return round(remaining / monthly, 1)
        except Budget.DoesNotExist:
            return None


class IncomeLog(models.Model):
    user       = models.ForeignKey(User, on_delete=models.CASCADE, related_name='income_logs')
    amount     = models.DecimalField(max_digits=12, decimal_places=2)
    source     = models.CharField(max_length=255, blank=True)
    date       = models.DateField()
    notes      = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-date']


class InvestmentOption(models.Model):
    title           = models.CharField(max_length=255)
    category        = models.CharField(max_length=100)
    risk_level      = models.CharField(max_length=20, choices=INVESTMENT_RISK_CHOICES)
    min_amount      = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    min_amount_usd  = models.DecimalField(max_digits=10, decimal_places=2, default=0)
    expected_return = models.CharField(max_length=100)
    description     = models.TextField()
    how_to_start    = models.TextField()
    pros            = models.JSONField(default=list)
    cons            = models.JSONField(default=list)
    platforms       = models.JSONField(default=list)
    countries       = models.JSONField(default=list)
    is_active       = models.BooleanField(default=True)
    order           = models.IntegerField(default=0)

    class Meta:
        ordering = ['order']

    def __str__(self):
        return f"{self.title} ({self.risk_level})"


class InvestmentBookmark(models.Model):
    user       = models.ForeignKey(User, on_delete=models.CASCADE, related_name='bookmarks')
    option     = models.ForeignKey(InvestmentOption, on_delete=models.CASCADE)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ['user', 'option']


class BusinessPath(models.Model):
    title           = models.CharField(max_length=255)
    description     = models.TextField()
    min_capital_usd = models.DecimalField(max_digits=10, decimal_places=2, default=0)
    max_capital_usd = models.DecimalField(max_digits=10, decimal_places=2, default=999999)
    category        = models.CharField(max_length=100)
    skills_needed   = models.JSONField(default=list)
    steps_to_start  = models.JSONField(default=list)
    expected_income = models.CharField(max_length=100)
    risks           = models.JSONField(default=list)
    tips            = models.JSONField(default=list)
    countries       = models.JSONField(default=list)
    is_active       = models.BooleanField(default=True)
    order           = models.IntegerField(default=0)

    class Meta:
        ordering = ['min_capital_usd', 'order']

    def __str__(self):
        return f"{self.title} (${self.min_capital_usd}-${self.max_capital_usd})"


class Lesson(models.Model):
    CATEGORY_CHOICES = [
        ('budgeting','Budgeting'),('saving','Saving'),('investing','Investing'),
        ('business','Starting a Business'),('debt','Managing Debt'),('mindset','Money Mindset'),
    ]
    title       = models.CharField(max_length=255)
    category    = models.CharField(max_length=30, choices=CATEGORY_CHOICES)
    summary     = models.CharField(max_length=300)
    content     = models.TextField()
    action_step = models.CharField(max_length=500)
    read_time   = models.IntegerField(default=2)
    order       = models.IntegerField(default=0)
    is_active   = models.BooleanField(default=True)
    created_at  = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['category', 'order']


class LessonProgress(models.Model):
    user         = models.ForeignKey(User, on_delete=models.CASCADE, related_name='lesson_progress')
    lesson       = models.ForeignKey(Lesson, on_delete=models.CASCADE)
    completed    = models.BooleanField(default=False)
    completed_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        unique_together = ['user', 'lesson']


class ChatMessage(models.Model):
    ROLE_CHOICES = [('user','User'),('assistant','Assistant')]
    user       = models.ForeignKey(User, on_delete=models.CASCADE, related_name='chat_messages')
    role       = models.CharField(max_length=10, choices=ROLE_CHOICES)
    content    = models.TextField()
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['created_at']


EXPENSE_CATEGORY_CHOICES = [
    ('food',        'Food & Drinks'),
    ('transport',   'Transport'),
    ('utilities',   'Utilities'),
    ('shopping',    'Shopping'),
    ('health',      'Health'),
    ('education',   'Education'),
    ('entertainment','Entertainment'),
    ('personal',    'Personal Care'),
    ('other',       'Other'),
]


class DailyExpense(models.Model):
    user       = models.ForeignKey(User, on_delete=models.CASCADE, related_name='daily_expenses')
    date       = models.DateField()
    item_name  = models.CharField(max_length=255)
    amount     = models.DecimalField(max_digits=10, decimal_places=2)
    category   = models.CharField(max_length=30, choices=EXPENSE_CATEGORY_CHOICES, default='other')
    notes      = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-date', '-created_at']

    def __str__(self):
        return f"{self.user.username} – {self.item_name} ({self.amount}) on {self.date}"


class DynamicMessage(models.Model):
    message    = models.TextField()
    is_active  = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return self.message[:50]


@receiver(post_save, sender=User)
def create_user_profile(sender, instance, created, **kwargs):
    if created:
        Profile.objects.create(user=instance)
        Budget.objects.create(user=instance)
