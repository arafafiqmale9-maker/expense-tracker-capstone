from fastapi import FastAPI

from app.routers import auth

app = FastAPI(
    title="Mobile Money Expense Tracker API",
    description="Backend API for managing personal expenses and budgets in UGX.",
    version="1.0.0"
)

# Authentication routes
app.include_router(auth.router)


@app.get("/")
def home():
    return {
        "message": "Welcome to Mobile Money Expense Tracker API",
        "status": "Backend is running successfully"
    }


@app.get("/health")
def health_check():
    return {
        "status": "healthy"
    }