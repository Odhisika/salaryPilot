# SalaryPilot v3

> Know exactly how to use your salary. Built for Africa.

---

## Quick Start (Ubuntu)

### 1. Start the Backend

```bash
cd salarypilot/backend

# Create virtual environment
python3 -m venv venv && source venv/bin/activate

# Install dependencies
pip install -r requirements.txt

# Set up database (uses SQLite by default for local dev — no PostgreSQL needed)
python manage.py migrate

# Seed all investment options, business paths, and lessons
python manage.py seed_content

# (Optional) Enable AI Advisor
export GEMINI_API_KEY="your-key-here"
export DEEPSEEK_API_KEY="your-key-here"
export ANTHROPIC_API_KEY="your-key-here"

# Start server
python manage.py runserver
```

Backend runs at: http://localhost:8000

---

### 2. Run the Flutter Web App

```bash
cd salarypilot/frontend

# Enable web support (one time only)
flutter config --enable-web

# Install packages
flutter pub get

# Run in browser
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000/api
```

App opens at: http://localhost:8080

---

## Switch to SQLite (No PostgreSQL needed locally)

Open `backend/core/settings.py` and replace the DATABASES block with:

```python
DATABASES = {
    'default': {
        'ENGINE': 'django.db.backends.sqlite3',
        'NAME': BASE_DIR / 'db.sqlite3',
    }
}
```

---

## API Endpoints (25 total)

| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | /api/register | Create account |
| POST | /api/login | Login, returns JWT |
| POST | /api/token/refresh | Refresh access token |
| GET/PATCH | /api/profile | Get or update profile |
| POST | /api/calculate-budget | Recalculate budget |
| GET/PATCH | /api/budget | Budget breakdown |
| GET/POST | /api/goals | List or create goals |
| PATCH/DELETE | /api/goals/{id} | Update or delete goal |
| GET/POST | /api/income-log | List or add income entries |
| GET | /api/income-log/summary | Today/week/month totals |
| DELETE | /api/income-log/{id} | Delete income entry |
| GET | /api/investments | All investment options |
| GET | /api/investments/bookmarks | My bookmarked investments |
| GET | /api/investments/{id} | Investment detail |
| POST/DELETE | /api/investments/{id}/bookmark | Bookmark or unbookmark |
| GET | /api/business-paths | All business path guides |
| GET | /api/business-paths/{id} | Business path detail |
| GET | /api/lessons | All lessons |
| GET | /api/lessons/progress | My lesson completion stats |
| GET | /api/lessons/{id} | Lesson detail |
| POST | /api/lessons/{id}/complete | Mark lesson complete |
| POST | /api/chat | Send message to AI advisor |
| GET | /api/chat/history | Chat conversation history |
| DELETE | /api/chat/clear | Clear chat history |
| GET | /api/dashboard | Full home screen data |

---

## Settings (stored locally on device)

- Currency: 9 African currencies
- Language: 8 African languages
- Biometric lock toggle
- Hide balances toggle
- Notification preferences (budget alerts, goal milestones, weekly summary, daily reminder)
- Display: dark mode, compact numbers
- Data: export, clear chat, delete account
- Change password

---

## Screens (17 Dart files)

| Screen | Purpose |
|--------|---------|
| auth_screen | Login + Register with tab switcher |
| onboarding_screen | 3-step setup: user type, currency, income |
| shell_screen | Bottom nav + Explore grid |
| home_screen | Dashboard: daily spend, budget bar, goals |
| plan_screen | Budget sliders with live 100% validation |
| goals_screen | Savings goals with progress tracking |
| invest_screen | Investment guide by risk level |
| learn_screen | Financial lessons with completion tracking |
| business_screen | Business ideas by capital level |
| advisor_screen | AI chat with suggested questions |
| income_log_screen | Daily income tracker |
| profile_screen | Income edit + quick settings |
| settings_screen | Full settings panel |

## Configuration Notes

- Set `API_BASE_URL` with `--dart-define` when running Flutter outside localhost.
- For web, `http://localhost:8000/api` is the normal local development value.
- For mobile devices on the same network, use your machine's reachable LAN URL such as `http://192.168.x.x:8000/api`.
- Keep AI provider keys in environment variables or a local `.env` file. Do not commit real keys to this repository.
