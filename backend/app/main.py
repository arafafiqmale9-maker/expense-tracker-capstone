
from fastapi import FastAPI

from app.routers import (
    auth,
    accounts,
    categories,
    expenses,
    budgets,
    summary,
    reports
)


app = FastAPI(
    title="Mobile Money Expense Tracker API",
    description=(
        "Backend API for managing personal expenses, "
        "monthly budgets, spending summaries and category reports in UGX."
    ),
    version="1.0.0"
)


# Register API routers
app.include_router(auth.router)
app.include_router(accounts.router)
app.include_router(categories.router)
app.include_router(expenses.router)
app.include_router(budgets.router)
app.include_router(summary.router)
app.include_router(reports.router)


@app.get("/")
def home():
    return {
        "message": "Welcome to Mobile Money Expense Tracker API",
        "status": "Backend is running successfully"
    }
