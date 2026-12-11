
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.routers import (
    auth,
    accounts,
    categories,
    expenses,
    budgets,
    summary,
    reports,
    notifications
)

app = FastAPI(
    title="Mobile Money Expense Tracker API",
    description=(
        "Backend API for managing personal expenses, "
        "accounts, categories, monthly budgets, "
        "spending summaries, category reports "
        "and dynamic budget notifications in UGX."
    ),
    version="1.0.0"
)

# ==========================================
# CORS CONFIGURATION FOR FLUTTER WEB
# ==========================================

app.add_middleware(
    CORSMiddleware,
    allow_origin_regex=r"http://(localhost|127\.0\.0\.1):\d+",
    allow_methods=["*"],
    allow_headers=["*"],
)

# ==========================================
# REGISTER API ROUTERS
# ==========================================

app.include_router(auth.router)
app.include_router(accounts.router)
app.include_router(categories.router)
app.include_router(expenses.router)
app.include_router(budgets.router)
app.include_router(summary.router)
app.include_router(reports.router)
app.include_router(notifications.router)

# ==========================================
# HOME ENDPOINT
# ==========================================

@app.get("/")
def home():
    return {
        "message": "Welcome to Mobile Money Expense Tracker API",
        "status": "Backend is running successfully"
    }