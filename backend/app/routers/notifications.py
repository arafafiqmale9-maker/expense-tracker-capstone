
from datetime import date
from decimal import Decimal

from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from sqlalchemy import func

from database import get_db
from app.models import Budget, Account, Expense
from app.routers.accounts import get_current_user_id


router = APIRouter(
    prefix="/notifications",
    tags=["Notifications"]
)


def get_budget_alerts(db: Session, user_id: int):
    # Retrieve this user's monthly budgets
    budgets = (
        db.query(Budget)
        .filter(Budget.user_id == user_id)
        .order_by(Budget.month.desc())
        .all()
    )

    # Retrieve only accounts belonging to this user
    user_account_ids = (
        db.query(Account.id)
        .filter(Account.user_id == user_id)
        .subquery()
    )

    notifications = []

    for budget in budgets:
        # Calculate the beginning and end of the budget month
        year, month = map(int, budget.month.split("-"))

        start_date = date(year, month, 1)

        if month == 12:
            end_date = date(year + 1, 1, 1)
        else:
            end_date = date(year, month + 1, 1)

        # Calculate actual spending for this budget month
        total_spent = (
            db.query(
                func.coalesce(func.sum(Expense.amount), 0)
            )
            .filter(
                Expense.account_id.in_(user_account_ids),
                Expense.expense_date >= start_date,
                Expense.expense_date < end_date
            )
            .scalar()
        )

        spent = Decimal(str(total_spent or 0))
        budget_limit = Decimal(str(budget.amount))

        if budget_limit <= 0:
            continue

        percentage = (spent / budget_limit) * Decimal("100")

        # Determine alert level
        if percentage < Decimal("80"):
            continue
        elif percentage < Decimal("100"):
            alert_level = "warning"
            title = "Budget Warning"
            message = (
                f"You have used {percentage.quantize(Decimal('0.01'))}% "
                f"of your monthly budget for {budget.month}."
            )
        elif percentage == Decimal("100"):
            alert_level = "limit_reached"
            title = "Budget Limit Reached"
            message = (
                f"You have reached 100% of your monthly budget "
                f"for {budget.month}."
            )
        else:
            alert_level = "danger"
            title = "Budget Exceeded"
            message = (
                f"You have exceeded your monthly budget "
                f"for {budget.month}."
            )

        notifications.append({
            "id": f"budget-{budget.id}-{budget.month}-{alert_level}",
            "title": title,
            "message": message,
            "is_read": False,
            "type": alert_level
        })

    return notifications


@router.get("/")
def get_notifications(
    db: Session = Depends(get_db),
    user_id: int = Depends(get_current_user_id)
):
    return get_budget_alerts(db, user_id)


@router.get("/unread-count")
def get_notification_count(
    db: Session = Depends(get_db),
    user_id: int = Depends(get_current_user_id)
):
    notifications = get_budget_alerts(db, user_id)

    return {
        "active_count": len(notifications)
    }
