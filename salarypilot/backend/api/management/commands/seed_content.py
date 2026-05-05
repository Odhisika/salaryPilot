"""
python manage.py seed_content
Seeds all investment options, business paths, and lessons.
Run once after migrations.
"""
from django.core.management.base import BaseCommand
from api.models import InvestmentOption, BusinessPath, Lesson


INVESTMENTS = [
    {
        "title": "Mobile Money Savings (MoMo Save)",
        "category": "Mobile Savings",
        "risk_level": "very_low",
        "min_amount_usd": 1,
        "expected_return": "4-7% per annum",
        "description": "Save directly from your mobile money wallet. Available across Africa via MTN MoMo, Airtel Money, M-Pesa. Your money earns interest daily and you can withdraw anytime. Perfect for beginners with no minimum balance.",
        "how_to_start": "Open your mobile money app, navigate to Save or Invest, choose a savings plan, deposit any amount from as low as the equivalent of $1. Interest is credited monthly.",
        "pros": ["No minimum balance", "Instant access", "Earn daily interest", "No bank account needed", "Available in rural areas"],
        "cons": ["Lower returns than other options", "Temptation to withdraw easily", "Limited to mobile network coverage"],
        "platforms": [
            {"name": "MTN MoMo Save", "countries": ["Ghana","Nigeria","Uganda","Rwanda"], "url": "mtn.com/momo"},
            {"name": "M-Pesa Lock Savings", "countries": ["Kenya","Tanzania"], "url": "safaricom.co.ke"},
            {"name": "Airtel Money Save", "countries": ["Uganda","Tanzania","Kenya"], "url": "airtel.africa"}
        ],
        "countries": [],
        "order": 1
    },
    {
        "title": "Susu / Ajo / Chama (Group Savings)",
        "category": "Community Savings",
        "risk_level": "very_low",
        "min_amount_usd": 5,
        "expected_return": "No interest — disciplined saving",
        "description": "A traditional African rotating savings group. Members contribute a fixed amount weekly or monthly. Each round, one member receives the full pot. Builds savings discipline and community trust. Known as Susu in Ghana, Ajo in Nigeria, Chama in Kenya.",
        "how_to_start": "Join an existing group through friends, family, or community. Agree on contribution amount, frequency, and rotation order. Keep records of all contributions. Consider starting a digital Susu using apps like Njangi House or Susu.co",
        "pros": ["Zero cost to join", "Builds saving discipline", "Community accountability", "Lump sum when it is your turn", "Social bonding"],
        "cons": ["No interest earned", "Risk if a member defaults", "Fixed schedule may be inconvenient", "Trust-based — no legal protection"],
        "platforms": [
            {"name": "Susu.co", "countries": ["Ghana"], "url": "susu.co"},
            {"name": "Njangi House", "countries": ["Cameroon","Nigeria"], "url": "njangihouse.com"},
            {"name": "Chama App", "countries": ["Kenya"], "url": "chamaapp.co.ke"}
        ],
        "countries": [],
        "order": 2
    },
    {
        "title": "Treasury Bills (Government Bonds)",
        "category": "Government Securities",
        "risk_level": "low",
        "min_amount_usd": 50,
        "expected_return": "15-25% per annum (varies by country)",
        "description": "Short-term debt instruments issued by your government. You lend money to the government for 91, 182, or 364 days and earn guaranteed interest. One of the safest investments available — backed by the state. Available in Ghana, Nigeria, Kenya, Uganda and most African countries.",
        "how_to_start": "Visit any commercial bank or licensed investment dealer. Request a Treasury Bill application form. Minimum investment varies — around GHS 500 in Ghana, NGN 10,000 in Nigeria. Fill the form, make payment, receive your certificate. Renew or withdraw at maturity.",
        "pros": ["Government-guaranteed — very safe", "Higher returns than bank savings", "Liquid — can sell before maturity", "Short tenure options (91 days)", "Available to all adults"],
        "cons": ["Money locked for the term", "Returns may not beat inflation in some periods", "Need a bank account", "Minimum investment required"],
        "platforms": [
            {"name": "Bank of Ghana Portal", "countries": ["Ghana"], "url": "bog.gov.gh"},
            {"name": "CBN via Commercial Banks", "countries": ["Nigeria"], "url": "cbn.gov.ng"},
            {"name": "CBK DhowCSD", "countries": ["Kenya"], "url": "cdk.centralbank.go.ke"},
            {"name": "BOU via Stanbic/ABSA", "countries": ["Uganda"], "url": "bou.or.ug"}
        ],
        "countries": [],
        "order": 3
    },
    {
        "title": "Fixed Deposit Account",
        "category": "Bank Products",
        "risk_level": "low",
        "min_amount_usd": 100,
        "expected_return": "10-20% per annum",
        "description": "Lock a lump sum in a bank for a fixed period (3, 6, or 12 months) and earn a higher interest rate than a regular savings account. The longer you lock, the higher the rate. Principal is fully guaranteed by the bank.",
        "how_to_start": "Visit any commercial bank — GCB, Ecobank, Absa, Zenith, Equity, KCB, Stanbic. Ask about their fixed deposit rates and minimum amounts. Transfer your funds. You will receive a certificate. Do not withdraw before maturity to avoid penalty.",
        "pros": ["Higher rate than regular savings", "Fully guaranteed", "Simple and straightforward", "Available at every bank"],
        "cons": ["Money locked — penalties for early withdrawal", "Need existing bank account", "Inflation can erode returns", "Minimum deposit required"],
        "platforms": [
            {"name": "Ecobank Fixed Deposit", "countries": [], "url": "ecobank.com"},
            {"name": "Equity Bank Fixed Deposit", "countries": ["Kenya","Uganda","Tanzania"], "url": "equitybankgroup.com"},
            {"name": "GCB Bank Ghana", "countries": ["Ghana"], "url": "gcbbank.com.gh"},
            {"name": "Zenith Bank Nigeria", "countries": ["Nigeria"], "url": "zenithbank.com"}
        ],
        "countries": [],
        "order": 4
    },
    {
        "title": "Mutual Funds",
        "category": "Collective Investment",
        "risk_level": "medium",
        "min_amount_usd": 20,
        "expected_return": "12-30% per annum (fund dependent)",
        "description": "Pool your money with thousands of other investors. Professional fund managers invest in stocks, bonds, and money market instruments on your behalf. Your money is spread across many assets — reducing risk. You can start with very small amounts and invest monthly.",
        "how_to_start": "Research fund managers registered with your country's SEC. In Ghana: Databank, Republic Investment, Gold Coast. In Nigeria: ARM, Stanbic IBTC. In Kenya: CIC, ICEA Lion. Visit their office or app. Choose a fund type — money market (safe) or equity (higher return). Complete KYC (ID + photo). Deposit to start.",
        "pros": ["Professional management", "Diversified automatically", "Start with small amounts", "Regular investment builds wealth", "Regulated and transparent"],
        "cons": ["Management fees reduce returns", "Market risk for equity funds", "Returns not guaranteed", "Requires patience — best held 1-3 years"],
        "platforms": [
            {"name": "Databank Brokerage", "countries": ["Ghana"], "url": "databankgroup.com"},
            {"name": "Republic Investment", "countries": ["Ghana"], "url": "rif.com.gh"},
            {"name": "ARM Investment", "countries": ["Nigeria"], "url": "arminvestments.com"},
            {"name": "CIC Asset Management", "countries": ["Kenya"], "url": "cicgroup.co.ke"}
        ],
        "countries": [],
        "order": 5
    },
    {
        "title": "Ghana / Nigeria / Kenya Stock Exchange",
        "category": "Equities",
        "risk_level": "high",
        "min_amount_usd": 50,
        "expected_return": "Variable — 15-100%+ or loss",
        "description": "Buy shares in listed African companies and own a piece of their business. When the company grows and profits, your shares rise in value. Some companies pay dividends — cash paid to shareholders. Higher risk but historically the best long-term wealth builder for patient investors.",
        "how_to_start": "Open a CDS (Central Depository System) account via a licensed broker. In Ghana: Databank, IC Securities, Goldlinks. In Nigeria: Stanbic, ARM Securities. Complete KYC. Fund your account. Choose companies to invest in — study their annual reports first. Start small while you learn.",
        "pros": ["Highest long-term returns", "Own part of real businesses", "Dividends provide passive income", "Liquid — can sell anytime market is open", "Inflation-beating"],
        "cons": ["Prices can drop significantly", "Requires research and patience", "Emotional discipline needed", "Not suitable for money you need soon", "Market can be illiquid"],
        "platforms": [
            {"name": "Ghana Stock Exchange", "countries": ["Ghana"], "url": "gse.com.gh"},
            {"name": "Nigerian Stock Exchange (NGX)", "countries": ["Nigeria"], "url": "ngxgroup.com"},
            {"name": "Nairobi Securities Exchange", "countries": ["Kenya"], "url": "nse.co.ke"},
            {"name": "Bamboo (pan-Africa)", "countries": [], "url": "investbamboo.com"}
        ],
        "countries": [],
        "order": 6
    },
    {
        "title": "Real Estate — Land Banking",
        "category": "Real Estate",
        "risk_level": "medium",
        "min_amount_usd": 500,
        "expected_return": "20-50% over 3-5 years",
        "description": "Buy undeveloped land in growing peri-urban areas and hold it as the city expands. One of the most reliable wealth-building strategies in Africa. Land prices near expanding cities can double or triple in 5 years. Even small plots can deliver life-changing returns.",
        "how_to_start": "Research areas within 10-30km of a growing city. Engage a licensed real estate agent or lawyer. Verify land title documents — check for encumbrances. Negotiate and agree price. Sign a purchase agreement. Register the land in your name at the Lands Commission or equivalent. Secure the land physically.",
        "pros": ["Tangible asset you own", "Land does not depreciate", "Values rise with city growth", "Can be used as loan collateral", "Generational wealth"],
        "cons": ["Large capital needed", "Not liquid — can take months to sell", "Title fraud risk if not careful", "Ongoing cost to secure land", "Returns only realized at sale"],
        "platforms": [
            {"name": "Meqasa", "countries": ["Ghana"], "url": "meqasa.com"},
            {"name": "PropertyPro", "countries": ["Nigeria"], "url": "propertypro.ng"},
            {"name": "BuyRentKenya", "countries": ["Kenya"], "url": "buyrentkenya.com"}
        ],
        "countries": [],
        "order": 7
    },
    {
        "title": "Dollar / USD Savings (Hedge Against Inflation)",
        "category": "Currency Hedge",
        "risk_level": "low",
        "min_amount_usd": 10,
        "expected_return": "Preserves value + 3-5% if in USD account",
        "description": "Save a portion of your income in US Dollars to protect against local currency devaluation. African currencies often lose 10-30% of their value per year against the dollar. Holding USD preserves your purchasing power for imported goods, education abroad, or travel.",
        "how_to_start": "Open a domiciliary (foreign currency) account at your bank. Alternatively use apps like Chipper Cash, Grey, or Eversend to hold USD digitally. Convert a portion of your savings monthly. Do not convert all your money — keep local currency for local expenses.",
        "pros": ["Protects against local currency depreciation", "Widely accepted for international transactions", "Easy access via apps", "Earn USD interest in some accounts"],
        "cons": ["Exchange rate risk when converting back", "USD savings accounts have low interest", "Some platforms charge conversion fees", "Not for money needed daily"],
        "platforms": [
            {"name": "Chipper Cash", "countries": [], "url": "chippercash.com"},
            {"name": "Grey Finance", "countries": ["Nigeria","Ghana","Kenya"], "url": "grey.co"},
            {"name": "Eversend", "countries": [], "url": "eversend.co"},
            {"name": "Nala", "countries": ["East Africa"], "url": "nala.money"}
        ],
        "countries": [],
        "order": 8
    },
    {
        "title": "Agriculture / Agri-Investment Platforms",
        "category": "Agriculture",
        "risk_level": "medium",
        "min_amount_usd": 50,
        "expected_return": "15-35% per cycle (3-12 months)",
        "description": "Invest in agricultural production — crops, poultry, fish farming — without doing the farming yourself. Digital platforms connect investors with vetted farmers. Your funds help finance a farming cycle and you receive returns at harvest. Agriculture is Africa's largest sector and has strong fundamentals.",
        "how_to_start": "Register on an agri-investment platform. Browse available farm investments showing expected returns and tenure. Choose one matching your budget and risk appetite. Invest and track progress via the app. Returns paid at harvest. Reinvest for compounding.",
        "pros": ["Support African farmers", "Diversified from financial markets", "Clear cycle — know when returns come", "Some platforms offer insurance", "Lower minimum than real estate"],
        "cons": ["Weather and pest risk", "Platform risk if company fails", "Returns not guaranteed", "Seasonal — not continuous"],
        "platforms": [
            {"name": "Farmcrowdy", "countries": ["Nigeria"], "url": "farmcrowdy.com"},
            {"name": "Thrive Agric", "countries": ["Nigeria"], "url": "thriveagric.com"},
            {"name": "FarmForce", "countries": ["Kenya","Uganda"], "url": "farmforce.com"},
            {"name": "Orda Africa", "countries": ["Ghana","Nigeria"], "url": "orda.africa"}
        ],
        "countries": [],
        "order": 9
    },
]


BUSINESS_PATHS = [
    {
        "title": "Street Food / Cooked Food Seller",
        "description": "Prepare and sell cooked food at busy locations — near offices, schools, markets, or bus stations. Food is always in demand and cash flow is daily. One of the most proven micro-business models across Africa.",
        "min_capital_usd": 20, "max_capital_usd": 150,
        "category": "Food & Beverage",
        "skills_needed": ["Basic cooking", "Portion control", "Money handling"],
        "steps_to_start": [
            "Decide on one or two dishes you cook well",
            "Calculate cost per portion and set selling price (aim for 3x cost)",
            "Buy equipment: pots, serving containers, gas or charcoal",
            "Scout your location — near offices, schools, or bus stops",
            "Start on weekdays when workers are out",
            "Keep a simple daily record: income minus expenses",
            "Reinvest profits to increase portions and variety"
        ],
        "expected_income": "$50-200/month within 3 months",
        "risks": ["Weather affects outdoor sales", "Food spoilage if not sold", "Competition in busy areas"],
        "tips": ["Specialize in one dish first before expanding", "Be consistent — same spot, same time every day", "Maintain hygiene to build loyal customers", "Save 20% of daily profit from day one"],
        "countries": [],
        "order": 1
    },
    {
        "title": "Mobile Phone Accessories & Charging Business",
        "description": "Sell phone accessories (chargers, cases, screen protectors, earphones) from a small table or kiosk. Add mobile phone charging at a fee. Very low stock cost, high demand, and operates anywhere with electricity.",
        "min_capital_usd": 50, "max_capital_usd": 200,
        "category": "Technology",
        "skills_needed": ["Basic knowledge of phone models", "Customer service"],
        "steps_to_start": [
            "Buy a starter stock of chargers, cases, and earphones from a wholesale market",
            "Get a small table, umbrella, and display stand",
            "Set up near a busy market, school, or transport hub",
            "Add a power strip and offer phone charging at a small fee",
            "Restock fast-moving items weekly",
            "Track what sells and focus on top 5 products",
            "Expand to basic phone repairs after 3-6 months"
        ],
        "expected_income": "$80-250/month",
        "risks": ["Counterfeit products damage reputation", "Competition from other sellers"],
        "tips": ["Buy original products — customers return for quality", "Offer charging as a service to keep customers near your stand", "Keep a waiting list for popular items"],
        "countries": [],
        "order": 2
    },
    {
        "title": "Freelance Digital Services (Online)",
        "description": "Offer services online — graphic design, data entry, social media management, copywriting, transcription, or virtual assistance. Work for African and international clients. All you need is a smartphone or laptop and internet.",
        "min_capital_usd": 0, "max_capital_usd": 100,
        "category": "Digital & Online",
        "skills_needed": ["One marketable digital skill", "Basic English writing", "Reliability"],
        "steps_to_start": [
            "Choose one skill to start with — pick what you already know",
            "Create a free account on Fiverr, Upwork, or Contra",
            "Build a clear profile with examples of your work",
            "Price your first jobs low to get reviews",
            "Deliver every job on time — reviews build your reputation",
            "After 5 reviews, start raising your prices",
            "Reinvest early earnings into better tools or internet"
        ],
        "expected_income": "$100-800/month depending on skill and consistency",
        "risks": ["Slow start — takes 1-3 months to get first clients", "Platform fees reduce earnings", "Internet dependency"],
        "tips": ["Specialize in one niche rather than offering everything", "Communicate professionally with clients", "African timezone is an advantage for European clients needing early delivery"],
        "countries": [],
        "order": 3
    },
    {
        "title": "Hair Braiding / Beauty Services",
        "description": "Offer hair braiding, weaving, relaxing, or natural hair services from home or a rented chair. The African beauty market is growing rapidly and skilled stylists earn consistently. Requires skill but zero formal qualification.",
        "min_capital_usd": 100, "max_capital_usd": 400,
        "category": "Beauty & Wellness",
        "skills_needed": ["Hair braiding or styling skill", "Hygiene awareness", "Patience with clients"],
        "steps_to_start": [
            "Practice your signature styles until they are excellent",
            "Buy starter tools: combs, clips, braiding hair, oils, treatment products",
            "Take before-and-after photos of your work",
            "Create a WhatsApp Business profile and share photos",
            "Offer first 3 clients a discounted price in exchange for referrals",
            "Fix your price list and stick to it",
            "Save to rent a proper chair or small space after 3 months"
        ],
        "expected_income": "$150-600/month",
        "risks": ["Physical strain from long hours", "Seasonal demand variation", "Client trust takes time to build"],
        "tips": ["WhatsApp and Instagram are your best marketing tools", "Keep your workspace clean and presentable", "Upsell treatments and products to each client"],
        "countries": [],
        "order": 4
    },
    {
        "title": "Small Retail Shop / Provision Store",
        "description": "Open a small shop selling everyday essentials — food staples, toiletries, drinks, snacks. Serve your neighborhood. With the right location and consistent stock, a provision store generates daily cash flow and can grow significantly.",
        "min_capital_usd": 300, "max_capital_usd": 1500,
        "category": "Retail & Trade",
        "skills_needed": ["Basic arithmetic", "Stock management", "Customer relations"],
        "steps_to_start": [
            "Find a location with foot traffic — near homes, schools, or markets",
            "Negotiate rent or identify a space you can use",
            "Make a stock list of 20 fast-moving essentials",
            "Buy initial stock from a wholesale market",
            "Price items at 20-30% above wholesale",
            "Open early and close late — availability is your edge",
            "Track stock daily, restock what sells fastest",
            "Register the business after 3 months of steady income"
        ],
        "expected_income": "$200-800/month net profit",
        "risks": ["Theft if not secured", "Credit sales can drain cash flow", "Large stock investment upfront"],
        "tips": ["Avoid giving credit until the business is stable", "Sell on credit only to people you know personally", "Keep a clean, well-lit store — presentation matters"],
        "countries": [],
        "order": 5
    },
    {
        "title": "Logistics / Delivery Service",
        "description": "Use a motorbike, bicycle, or your feet to deliver food, packages, and goods for businesses and individuals. The e-commerce boom across Africa is creating massive demand for last-mile delivery. Very low startup cost if you already have a bike.",
        "min_capital_usd": 50, "max_capital_usd": 800,
        "category": "Transport & Logistics",
        "skills_needed": ["Local area knowledge", "Reliability", "Basic smartphone use"],
        "steps_to_start": [
            "Register on delivery platforms: Glovo, Jumia Food, Bolt Food, or local equivalents",
            "If you have a bike, start immediately on existing platforms",
            "Build a reputation for fast and safe delivery",
            "After 2 months, approach local restaurants and shops for direct contracts",
            "Charge a flat rate per delivery or a monthly retainer",
            "Hire a second rider when you have more orders than you can handle",
            "Track all income and expenses in a notebook or app"
        ],
        "expected_income": "$150-500/month",
        "risks": ["Road accidents", "Fuel price volatility", "Platform commission reduces earnings"],
        "tips": ["Platform work is great to start — but direct contracts pay more", "Maintain your bike — downtime means zero income", "Learn the fastest routes in your city"],
        "countries": [],
        "order": 6
    },
    {
        "title": "Tutoring & Educational Services",
        "description": "Teach students in subjects you are strong in — math, sciences, English, or exam preparation. Operate from home, visit students, or teach groups online via WhatsApp or Zoom. Africa's education market is large and growing.",
        "min_capital_usd": 0, "max_capital_usd": 100,
        "category": "Education",
        "skills_needed": ["Strong knowledge in at least one subject", "Patience", "Communication"],
        "steps_to_start": [
            "List the subjects and grade levels you can teach confidently",
            "Set your rate per hour or per month",
            "Tell friends, family, and neighbors you are available",
            "Post in WhatsApp groups and local community boards",
            "Offer a free first session to demonstrate your method",
            "Ask satisfied parents for referrals",
            "After 5 students, consider small group classes to earn more per hour"
        ],
        "expected_income": "$100-500/month",
        "risks": ["Seasonal — school holidays reduce demand", "Parents may delay payment"],
        "tips": ["Focus on exam preparation — WASSCE, KCSE, JAMB — parents pay well for results", "Group classes multiply your hourly rate dramatically", "Create simple practice worksheets to appear more professional"],
        "countries": [],
        "order": 7
    },
    {
        "title": "Import & Resale Business",
        "description": "Source products cheaply from China (Alibaba, 1688) or within Africa and resell at a profit. Start with small test orders. The import business can be run entirely online and scaled without a physical store.",
        "min_capital_usd": 500, "max_capital_usd": 5000,
        "category": "Trade & Import",
        "skills_needed": ["Negotiation", "Basic product research", "Social media marketing"],
        "steps_to_start": [
            "Identify a product with high local demand and low local supply",
            "Research suppliers on Alibaba.com — read reviews carefully",
            "Order a small test batch to verify quality",
            "Calculate total landed cost including shipping and duties",
            "Set your selling price at 2-3x landed cost minimum",
            "Sell via Instagram, WhatsApp, Jiji, or Jumia",
            "Use profits to fund the next larger order",
            "Register your business and open a business bank account after first successful cycle"
        ],
        "expected_income": "$300-3000/month depending on volume",
        "risks": ["Customs delays and duties", "Quality inconsistency", "Exchange rate risk", "Fraud risk from unverified suppliers"],
        "tips": ["Never import what you have not tested personally", "Start with one product and master it", "Build an email or WhatsApp list of loyal buyers before scaling"],
        "countries": [],
        "order": 8
    },
]


LESSONS = [
    # Budgeting
    {
        "title": "The 50-30-20 Rule Explained for Africa",
        "category": "budgeting",
        "summary": "A simple framework to divide any income — salary, daily earnings, or business revenue.",
        "content": """The 50-30-20 rule is a starting point for anyone managing money. It divides your income into three buckets:

50% for Needs — rent, food, transport, utilities, and anything essential for daily life. If you cannot live without it, it goes here.

30% for Wants — entertainment, eating out, new clothes, leisure. Important for mental wellbeing but not survival.

20% for Savings and Investment — this is where your future wealth is built.

For Africa specifically, this rule often needs adapting. If you earn a low income, your Needs may exceed 60-70%. That is okay. The principle is still the same: track what you spend, understand where your money goes, and deliberately set something aside — even if it is only 5% to start.

The key insight is this: your savings rate is the single biggest predictor of your financial future. Someone earning less but saving 20% will outperform someone earning twice as much but saving nothing.""",
        "action_step": "Write down your three biggest monthly expenses right now. Add them up and calculate what percentage of your income they represent.",
        "read_time": 3, "order": 1
    },
    {
        "title": "How to Budget When Your Income is Irregular",
        "category": "budgeting",
        "summary": "For freelancers, traders, and daily earners — a budget system that actually works.",
        "content": """When income varies month to month, the biggest mistake is spending freely in good months and struggling in bad ones. The solution is the Average Income Budget.

Step 1: Record your income for 3 months. If you earned $200, $350, and $150 — your average is $233.

Step 2: Budget based on $233 even in the month you earned $350. Put the excess aside.

Step 3: In the month you only earn $150, draw from what you saved in the good month.

This creates a personal income stabilizer. You stop living on a financial rollercoaster.

For daily earners specifically, divide your day into three parts: one third for daily expenses, one third toward weekly needs, one third saved. Even saving the equivalent of $1 per day adds up to $365 in a year — enough to start a small business or fund an emergency.""",
        "action_step": "Log your income every day this week — even small amounts. At the end of 7 days, calculate your average daily earnings.",
        "read_time": 3, "order": 2
    },
    # Saving
    {
        "title": "Why You Should Save Before You Spend",
        "category": "saving",
        "summary": "The Pay Yourself First principle — the most powerful saving habit you can build.",
        "content": """Most people plan to save what is left after spending. The problem: nothing is ever left.

Pay Yourself First means the moment you receive any income, you immediately move your savings target to a separate account or wallet. You then live on what remains.

This sounds simple but it changes everything. Your spending automatically adjusts to what is available. You stop negotiating with yourself about whether to save this month.

How much to start with: If saving feels hard, start with 5% or even 2%. The habit matters more than the amount at the beginning. As your income grows or expenses reduce, increase the percentage.

Where to put it: Use a separate mobile money wallet, a fixed deposit, or a T-bill so it is not immediately accessible. Friction between you and your savings is a feature, not a bug.

Automate it if possible: Set up a standing order from your bank account or schedule a weekly transfer on your mobile money app.""",
        "action_step": "Decide on a percentage to save — even 5% is fine. Set a reminder on your phone to transfer it the moment your next income arrives.",
        "read_time": 2, "order": 1
    },
    {
        "title": "Building Your Emergency Fund First",
        "category": "saving",
        "summary": "Before investing, before goals — you need a financial cushion.",
        "content": """An emergency fund is 3 to 6 months of your basic living expenses, set aside in a liquid account you can access within 24 hours.

Why it matters: Without an emergency fund, any unexpected expense — medical bill, job loss, car breakdown, family emergency — forces you to borrow at high interest, sell investments at the wrong time, or ask for help that damages relationships.

With an emergency fund, you handle the crisis calmly and your long-term financial plan stays intact.

How to build it fast: Calculate your minimum monthly expenses — rent, food, transport, utilities. Multiply by 3. That is your target.

Where to keep it: Mobile money savings, a money market fund, or a savings account you can access instantly. It is not an investment — it is insurance.

Common mistake: Using the emergency fund for non-emergencies. A sale is not an emergency. A trip is not an emergency. Define what counts before you need it.

Once you have your emergency fund, you can invest confidently — knowing any market downturn or dry month will not force you to sell.""",
        "action_step": "Calculate your 3-month emergency target right now: (monthly rent + food + transport + utilities) multiplied by 3. Write that number down.",
        "read_time": 3, "order": 2
    },
    # Investing
    {
        "title": "Understanding Risk vs Return",
        "category": "investing",
        "summary": "Why higher returns always come with higher risk — and how to choose wisely.",
        "content": """Every investment involves a trade-off between risk and return. There is no such thing as high return with zero risk. When anyone promises you that, it is a scam.

Low risk, low return: savings accounts, mobile money, T-bills. Your money is safe but grows slowly.

Medium risk, medium return: mutual funds, fixed deposits, agriculture platforms. Your money has some protection but can fluctuate.

High risk, high return: stocks, real estate development, starting a business. You can earn significantly more — or lose significantly.

The key principle is: only take risks you can afford. Money you need in 6 months should not be in stocks. Money you will not touch for 5 years can afford more risk.

The most powerful concept in investing is compounding. When you earn returns on your returns, your wealth grows exponentially over time. A $100 investment at 20% per year becomes $248 in 5 years — without adding a single additional dollar.

Start with low-risk investments while you learn. Gradually move toward medium risk as your knowledge and savings grow. Reserve high-risk for a small portion of your total savings.""",
        "action_step": "List three things you are saving for. For each one, write whether you need the money in under 1 year, 1-3 years, or 3+ years. This tells you what risk level is appropriate.",
        "read_time": 3, "order": 1
    },
    {
        "title": "How Treasury Bills Work in Africa",
        "category": "investing",
        "summary": "One of the safest and highest-return investments available to ordinary Africans.",
        "content": """A Treasury Bill is a short-term loan you make to your government. The government promises to repay you in 91 days, 182 days, or 364 days with interest.

Why T-bills are excellent for African investors:
First, they are government-guaranteed. If the government defaults, everything in your country has already failed — so they are as safe as anything can be.
Second, the returns are competitive. In Ghana they have paid 25-30%. In Nigeria 15-18%. This often beats inflation.
Third, they are short-term. Your money is not locked for years.

How to buy in Ghana: Walk into any bank. Ask for Treasury Bill application. You need your Ghana Card and a bank account. Minimum is around GHS 500. Interest is paid at maturity.

How to buy in Nigeria: Through your bank, a stockbroker, or platforms like Cowrywise or PiggyVest which have simplified the process significantly.

How to buy in Kenya: Through the CBK DhowCSD app, your bank, or through Sacco platforms.

Reinvesting strategy: When your T-bill matures, reinvest the principal plus interest. This compounds your returns over time.""",
        "action_step": "Find out the current T-bill rate in your country. Search '[your country] Treasury Bill rate [current year]'. Compare it to what your bank savings account pays.",
        "read_time": 3, "order": 2
    },
    # Business
    {
        "title": "Starting a Business With Very Little Money",
        "category": "business",
        "summary": "How to test your business idea before spending anything significant.",
        "content": """The biggest myth about starting a business is that you need a lot of money. Most successful African businesses started with less than $100.

The key principle is Minimum Viable Business: do the smallest possible version of your business to test if people will pay for it. Before you rent a shop, sell from home. Before you buy a full stock, buy one unit and test the price. Before you quit your job, run the business on weekends.

Validation first: Find 3 people who will actually pay money for what you want to sell. Not people who say it is a good idea — people who hand over cash. This proves the market exists before you invest.

Start service businesses first: Services require almost no capital. If you can cook, clean, teach, design, deliver, or repair something — you can start immediately. Use the profits to fund a product business later.

Keep records from day one: Even a simple notebook. Income and expenses, tracked daily. This tells you if your business is actually profitable and helps you make decisions.

The reinvestment rule: Put 50% of profits back into growing the business for the first year. This is how small businesses become big businesses.""",
        "action_step": "Write down one skill or service you could offer starting tomorrow with zero investment. Then identify 3 people who might pay for it and approach one of them today.",
        "read_time": 3, "order": 1
    },
    {
        "title": "How to Register Your Business in Africa",
        "category": "business",
        "summary": "Making your business official — why it matters and how to do it affordably.",
        "content": """Registering your business is not just bureaucracy — it unlocks opportunities.

A registered business can open a business bank account, apply for loans and grants, bid for government contracts, build supplier relationships on credit, and protect your personal assets from business liabilities.

When to register: Once your business is generating consistent monthly income — not at the idea stage. Registration is confirmation, not a starting point.

How to register in Ghana: Visit the Registrar General's Department or use the ORC online portal. Sole proprietorship costs approximately GHS 55-200. Takes 1-3 days online.

How to register in Nigeria: CAC (Corporate Affairs Commission) — use the CAC online portal. Business name registration costs NGN 10,000-15,000. Takes 1-2 weeks.

How to register in Kenya: eCitizen portal at ecitizen.go.ke. Business name registration costs KES 1,000. Takes 1-3 days.

After registration: Open a business bank account separate from your personal account. This is critical — mixing personal and business money is one of the top reasons small businesses fail. You cannot tell if your business is actually profitable.""",
        "action_step": "Search for the official business registration portal for your country. Find out the exact cost and document requirements. Set a target date to register once you reach consistent monthly income.",
        "read_time": 3, "order": 2
    },
    # Debt
    {
        "title": "How to Get Out of Debt Systematically",
        "category": "debt",
        "summary": "A step-by-step method to eliminate debt and stay free of it.",
        "content": """Debt is not a character flaw — it is a financial position. And like any position, it can be changed systematically.

Step 1: List every debt you owe. Include the lender, balance, and interest rate. Seeing everything clearly removes the psychological weight of the unknown.

Step 2: Stop creating new debt. This is non-negotiable. You cannot fill a bucket while the tap is running.

Step 3: Pay minimums on all debts except one. On the smallest balance, put every extra shilling you can find. When it is paid off, roll that payment amount to the next debt. This is the Debt Snowball method.

Alternatively, pay off the highest interest rate first. This saves more money mathematically — but the snowball method is often more motivating psychologically.

Step 4: Negotiate with lenders. Many will accept reduced settlements or payment plans. A creditor getting 70% now is better for them than chasing 100% for years.

Step 5: After clearing debt, build your emergency fund immediately. Debt often accumulates because there was no buffer for emergencies.

Interest is the most expensive thing most people buy. A loan at 30% annual interest on $500 costs $150 per year — just for the privilege of borrowing.""",
        "action_step": "List every debt you currently owe. Write the name of the lender, how much you owe, and the interest rate if you know it. Total it up.",
        "read_time": 3, "order": 1
    },
    # Mindset
    {
        "title": "The Wealth Gap Is Built in Daily Decisions",
        "category": "mindset",
        "summary": "How small consistent choices over time create dramatically different outcomes.",
        "content": """The difference between financial struggle and financial security is rarely one big decision. It is hundreds of small decisions made consistently over years.

Person A earns $500/month and saves $50 (10%). Over 10 years at 15% annual return, they accumulate $12,000.

Person B earns the same $500 but saves $100 (20%). Over the same 10 years, they accumulate $24,000 — double.

The difference is not income. It is one decision made and repeated every month.

The most dangerous financial trap in Africa is visible consumption — spending on what others can see to signal status. New clothes, expensive data bundles, eating out, drinking — these are the budget leaks that keep people in a cycle.

Delayed gratification is the core skill of wealth building. It means choosing the future version of yourself over the present version. It is hard. It goes against human nature. But it is learnable.

Practical mindset shifts:
Compare your present self to your past self, not to others around you.
Celebrate savings milestones like you would celebrate purchases.
Associate with people who talk about building — not just spending.
Understand that looking rich and being rich are often opposites.""",
        "action_step": "Identify one daily expense you could reduce or eliminate this week. Calculate how much that adds up to over a year.",
        "read_time": 3, "order": 1
    },
]


class Command(BaseCommand):
    help = "Seed investment options, business paths, and lessons"

    def handle(self, *args, **options):
        # Investments
        InvestmentOption.objects.all().delete()
        for i, data in enumerate(INVESTMENTS):
            InvestmentOption.objects.create(**data)
        self.stdout.write(self.style.SUCCESS(f"Created {len(INVESTMENTS)} investment options"))

        # Business paths
        BusinessPath.objects.all().delete()
        for data in BUSINESS_PATHS:
            BusinessPath.objects.create(**data)
        self.stdout.write(self.style.SUCCESS(f"Created {len(BUSINESS_PATHS)} business paths"))

        # Lessons
        Lesson.objects.all().delete()
        for data in LESSONS:
            Lesson.objects.create(**data)
        self.stdout.write(self.style.SUCCESS(f"Created {len(LESSONS)} lessons"))

        self.stdout.write(self.style.SUCCESS("Seed complete."))
