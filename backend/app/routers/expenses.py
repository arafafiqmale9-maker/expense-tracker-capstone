
from datetime import date
from typing import Optional

from fastapi import (
    APIRouter,
    Depends,
    HTTPException,
    Response,
    status,
)
from sqlalchemy.orm import Session

from database import get_db
from app.models import Expense, Account, Category
from app.schemas import ExpenseCreate, ExpenseUpdate, ExpenseResponse
from app.routers.accounts import get_current_user_id


router = APIRouter(
    prefix="/expenses",
    tags=["Expenses"]
)


# ==========================================
# VERIFY ACCOUNT OWNERSHIP
# ==========================================

def verify_account_ownership(
    db: Session,
    account_id: int,
    user_id: int
):
    account = db.query(Account).filter(
        Account.id == account_id,
        Account.user_id == user_id
    ).first()

    if account is None:
        raise HTTPException(
            status_code=404,
            detail="Account not found or does not belong to you"
        )

    return account


# ==========================================
# VERIFY CATEGORY
# ==========================================

def verify_category(
    db: Session,
    category_id: int
):
    category = db.query(Category).filter(
        Category.id == category_id
    ).first()

    if category is None:
        raise HTTPException(
            status_code=404,
            detail="Category not found"
        )

    return category


# ==========================================
# CREATE EXPENSE
# POST /expenses/
# ==========================================

@router.post(
    "/",
    response_model=ExpenseResponse,
    status_code=status.HTTP_201_CREATED
)
def create_expense(
    expense: ExpenseCreate,
    db: Session = Depends(get_db),
    user_id: int = Depends(get_current_user_id)
):
    verify_account_ownership(
        db, expense.account_id, user_id
    )

    verify_category(
        db, expense.category_id
    )

    new_expense = Expense(
        account_id=expense.account_id,
        category_id=expense.category_id,
        amount=expense.amount,
        expense_date=expense.expense_date,
        description=expense.description
    )

    try:
        db.add(new_expense)
        db.commit()
        db.refresh(new_expense)
        return new_expense

    except Exception:
        db.rollback()
        raise


# ==========================================
# GET EXPENSE HISTORY WITH FILTERS
# GET /expenses/
# ==========================================

@router.get(
    "/",
    response_model=list[ExpenseResponse]
)
def get_my_expenses(
    date_from: Optional[date] = None,
    date_to: Optional[date] = None,
    category_id: Optional[int] = None,
    account_id: Optional[int] = None,
    search: Optional[str] = None,
    db: Session = Depends(get_db),
    user_id: int = Depends(get_current_user_id)
):
    # Validate date range
    if date_from and date_to and date_from > date_to:
        raise HTTPException(
            status_code=400,
            detail="date_from cannot be later than date_to"
        )

    # Verify requested account belongs to this user
    if account_id is not None:
        verify_account_ownership(
            db, account_id, user_id
        )

    # Verify requested category exists
    if category_id is not None:
        verify_category(
            db, category_id
        )

    # Start with expenses belonging to the logged-in user
    query = (
        db.query(Expense)
        .join(
            Account,
            Expense.account_id == Account.id
        )
        .filter(
            Account.user_id == user_id
        )
    )

    # Filter by starting date
    if date_from is not None:
        query = query.filter(
            Expense.expense_date >= date_from
        )

    # Filter by ending date
    if date_to is not None:
        query = query.filter(
            Expense.expense_date <= date_to
        )

    # Filter by category
    if category_id is not None:
        query = query.filter(
            Expense.category_id == category_id
        )

    # Filter by mobile money account
    if account_id is not None:
        query = query.filter(
            Expense.account_id == account_id
        )

    # Search expense descriptions
    if search is not None:
        search_text = search.strip()

        if search_text:
            query = query.filter(
                Expense.description.ilike(
                    f"%{search_text}%"
                )
            )

    # Return newest expenses first
    return (
        query.order_by(
            Expense.expense_date.desc(),
            Expense.id.desc()
        ).all()
    )


# ==========================================
# GET ONE EXPENSE
# GET /expenses/{expense_id}
# ==========================================

@router.get(
    "/{expense_id}",
    response_model=ExpenseResponse
)
def get_expense(
    expense_id: int,
    db: Session = Depends(get_db),
    user_id: int = Depends(get_current_user_id)
):
    expense = (
        db.query(Expense)
        .join(Account, Expense.account_id == Account.id)
        .filter(
            Expense.id == expense_id,
            Account.user_id == user_id
        )
        .first()
    )

    if expense is None:
        raise HTTPException(
            status_code=404,
            detail="Expense not found"
        )

    return expense


# ==========================================
# UPDATE EXPENSE
# PUT /expenses/{expense_id}
# ==========================================

@router.put(
    "/{expense_id}",
    response_model=ExpenseResponse
)
def update_expense(
    expense_id: int,
    expense_data: ExpenseUpdate,
    db: Session = Depends(get_db),
    user_id: int = Depends(get_current_user_id)
):
    expense = (
        db.query(Expense)
        .join(Account, Expense.account_id == Account.id)
        .filter(
            Expense.id == expense_id,
            Account.user_id == user_id
        )
        .first()
    )

    if expense is None:
        raise HTTPException(
            status_code=404,
            detail="Expense not found"
        )

    update_data = expense_data.model_dump(
        exclude_unset=True
    )

    if "account_id" in update_data:
        verify_account_ownership(
            db,
            update_data["account_id"],
            user_id
        )

    if "category_id" in update_data:
        verify_category(
            db,
            update_data["category_id"]
        )

    for field, value in update_data.items():
        setattr(expense, field, value)

    try:
        db.commit()
        db.refresh(expense)
        return expense

    except Exception:
        db.rollback()
        raise


# ==========================================
# DELETE EXPENSE
# DELETE /expenses/{expense_id}
# ==========================================

@router.delete(
    "/{expense_id}",
    status_code=status.HTTP_204_NO_CONTENT
)
def delete_expense(
    expense_id: int,
    db: Session = Depends(get_db),
    user_id: int = Depends(get_current_user_id)
):
    expense = (
        db.query(Expense)
        .join(Account, Expense.account_id == Account.id)
        .filter(
            Expense.id == expense_id,
            Account.user_id == user_id
        )
        .first()
    )

    if expense is None:
        raise HTTPException(
            status_code=404,
            detail="Expense not found"
        )

    try:
        db.delete(expense)
        db.commit()

    except Exception:
        db.rollback()
        raise

    return Response(
        status_code=status.HTTP_204_NO_CONTENT
    )
