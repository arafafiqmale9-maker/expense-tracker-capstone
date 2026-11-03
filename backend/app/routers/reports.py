
import re
from datetime import datetime, date
from decimal import Decimal

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import func, and_

from database import get_db
from app.models import Category, Account, Expense
from app.schemas import (
    CategorySpendingItem,
    CategorySpendingReportResponse
)
from app.routers.accounts import get_current_user_id


router = APIRouter(
    prefix="/reports",
    tags=["Category Spending Reports"]
)


@router.get(
    "/categories/{month}",
    response_model=CategorySpendingReportResponse
)
def get_category_spending_report(
    month: str,
    db: Session = Depends(get_db),
    user_id: int = Depends(get_current_user_id)
):
    # Validate month format
    if not re.fullmatch(r"\d{4}-(0[1-9]|1[0-2])", month):
        raise HTTPException(
            status_code=400,
            detail="Invalid month format. Use YYYY-MM, for example 2026-11"
        )

    selected_month = datetime.strptime(month, "%Y-%m")

    # Calculate the beginning and end of the month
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

    # Find all accounts belonging to the logged-in user
    user_accounts = db.query(Account.id).filter(
        Account.user_id == user_id
    ).subquery()

    # Retrieve every category, including categories with no spending
    category_results = db.query(
        Category.id,
        Category.name,
        func.coalesce(
            func.sum(Expense.amount),
            0
        ).label("total_spent")
    ).outerjoin(
        Expense,
        and_(
            Expense.category_id == Category.id,
            Expense.account_id.in_(user_accounts),
            Expense.expense_date >= start_date,
            Expense.expense_date < end_date
        )
    ).group_by(
        Category.id,
        Category.name
    ).order_by(
        Category.name.asc()
    ).all()

    # Calculate total spending across all categories
    total_spent = sum(
        (
            Decimal(str(row.total_spent or 0))
            for row in category_results
        ),
        Decimal("0.00")
    )

    # Build the category report
    category_items = []

    for row in category_results:
        category_amount = Decimal(str(row.total_spent or 0))

        if total_spent > 0:
            percentage = (
                category_amount / total_spent * Decimal("100")
            ).quantize(Decimal("0.01"))
        else:
            percentage = Decimal("0.00")

        category_items.append(
            CategorySpendingItem(
                category_id=row.id,
                category_name=row.name,
                total_spent=category_amount,
                percentage=percentage
            )
        )

    # Return the report
    return CategorySpendingReportResponse(
        month=month,
        total_spent=total_spent,
        categories=category_items
    )
