
from fastapi import FastAPI

from app.routers import auth, accounts, categories, expenses

app = FastAPI(
    title="Mobile Money Expense Tracker API",
    description="Backend API for managing personal expenses and budgets in UGX.",
    version="1.0.0"
)

# Authentication endpoints
app.include_router(auth.router)

# Accounts endpoints
app.include_router(accounts.router)

# Categories endpoints
app.include_router(categories.router)

# Expenses endpoints
app.include_router(expenses.router)


@app.get("/")
def home():
    return {
        "message": "Welcome to Mobile Money Expense Tracker API",
        "status": "Backend is running successfully"
    }


@app.get("/health")
def health_check():
    return {"status": "healthy"}

