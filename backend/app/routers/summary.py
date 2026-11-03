
from datetime import datetime, date
from decimal import Decimal

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import func

from database import get_db
from app.models import Budget, Account, Expense
from app.schemas import MonthlySummaryResponse
from app.routers.accounts import get_current_user_id


router = APIRouter(
    prefix="/summary",
    tags=["Monthly Spending Summary"]
)


@router.get("/{month}", response_model=MonthlySummaryResponse)
def get_monthly_summary(
    month: str,
    db: Session = Depends(get_db),
    user_id: int = Depends(get_current_user_id)
):
    # Validate month format
    try:
        selected_month = datetime.strptime(month, "%Y-%m")
    except ValueError:
        raise HTTPException(
            status_code=400,
            detail="Invalid month format. Use YYYY-MM, for example 2026-11"
        )

    # Calculate the beginning and end of the selected month
    start_date = date(
        selected_month.year,
        selected_month.month,
        1
    )

    if selected_month.month == 12:
        end_date = date(selected_month.year + 1, 1, 1)
    else:
        end_date = date(
            selected_month.year,
            selected_month.month + 1,
            1
        )

    # Find the user's budget for the selected month
    budget = db.query(Budget).filter(
        Budget.user_id == user_id,
        Budget.month == month
    ).first()

    # Get the budget amount
    budget_amount = (
        Decimal(str(budget.amount))
        if budget else Decimal("0.00")
    )

    # Calculate total expenses across all accounts
    total_spent = db.query(
        func.coalesce(func.sum(Expense.amount), 0)
    ).join(
        Account,
        Expense.account_id == Account.id
    ).filter(
        Account.user_id == user_id,
        Expense.expense_date >= start_date,
        Expense.expense_date < end_date
    ).scalar()

    total_spent = Decimal(str(total_spent or 0))

    # Calculate remaining budget
    remaining = budget_amount - total_spent

    # Calculate percentage used
    if budget_amount > 0:
        percentage_used = (
            (total_spent / budget_amount) * Decimal("100")
        ).quantize(Decimal("0.01"))
    else:
        percentage_used = None

    # Return monthly summary
    return MonthlySummaryResponse(
        month=month,
        budget_set=budget is not None,
        budget_amount=budget_amount,
        total_spent=total_spent,
        remaining=remaining,
        percentage_used=percentage_used
    )
