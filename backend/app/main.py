
from fastapi import FastAPI

from app.routers import auth, accounts, categories, expenses, budgets


app = FastAPI(
    title="Mobile Money Expense Tracker API",
    description="Backend API for managing personal expenses and monthly budgets in UGX.",
    version="1.0.0"
)


# ==========================================
# REGISTER API ROUTERS
# ==========================================

app.include_router(auth.router)
app.include_router(accounts.router)
app.include_router(categories.router)
app.include_router(expenses.router)
app.include_router(budgets.router)


# ==========================================
# HOME / HEALTH CHECK
# ==========================================

@app.get("/")
def home():
    return {
        "message": "Welcome to Mobile Money Expense Tracker API",
        "status": "Backend is running successfully"
    }
