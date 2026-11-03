
from fastapi import APIRouter, Depends, HTTPException, Response, status
from sqlalchemy.orm import Session
from sqlalchemy.exc import IntegrityError

from database import get_db
from app.models import Budget
from app.schemas import BudgetCreate, BudgetUpdate, BudgetResponse
from app.routers.accounts import get_current_user_id


router = APIRouter(
    prefix="/budgets",
    tags=["Budgets"]
)


# ==========================================
# CREATE MONTHLY BUDGET
# POST /budgets/
# ==========================================

@router.post(
    "/",
    response_model=BudgetResponse,
    status_code=status.HTTP_201_CREATED
)
def create_budget(
    budget_data: BudgetCreate,
    db: Session = Depends(get_db),
    user_id: int = Depends(get_current_user_id)
):
    existing_budget = db.query(Budget).filter(
        Budget.user_id == user_id,
        Budget.month == budget_data.month
    ).first()

    if existing_budget:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="A budget already exists for this month"
        )

    new_budget = Budget(
        user_id=user_id,
        month=budget_data.month,
        amount=budget_data.amount
    )

    try:
        db.add(new_budget)
        db.commit()
        db.refresh(new_budget)
        return new_budget

    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="A budget already exists for this month"
        )


# ==========================================
# GET ALL USER BUDGETS
# GET /budgets/
# ==========================================

@router.get(
    "/",
    response_model=list[BudgetResponse]
)
def get_my_budgets(
    db: Session = Depends(get_db),
    user_id: int = Depends(get_current_user_id)
):
    return (
        db.query(Budget)
        .filter(Budget.user_id == user_id)
        .order_by(Budget.month.desc())
        .all()
    )


# ==========================================
# GET ONE BUDGET
# GET /budgets/{budget_id}
# ==========================================

@router.get(
    "/{budget_id}",
    response_model=BudgetResponse
)
def get_budget(
    budget_id: int,
    db: Session = Depends(get_db),
    user_id: int = Depends(get_current_user_id)
):
    budget = db.query(Budget).filter(
        Budget.id == budget_id,
        Budget.user_id == user_id
    ).first()

    if budget is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Budget not found"
        )

    return budget


# ==========================================
# UPDATE BUDGET
# PUT /budgets/{budget_id}
# ==========================================

@router.put(
    "/{budget_id}",
    response_model=BudgetResponse
)
def update_budget(
    budget_id: int,
    budget_data: BudgetUpdate,
    db: Session = Depends(get_db),
    user_id: int = Depends(get_current_user_id)
):
    budget = db.query(Budget).filter(
        Budget.id == budget_id,
        Budget.user_id == user_id
    ).first()

    if budget is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Budget not found"
        )

    update_data = budget_data.model_dump(
        exclude_unset=True
    )

    new_month = update_data.get("month", budget.month)

    if new_month != budget.month:
        duplicate = db.query(Budget).filter(
            Budget.user_id == user_id,
            Budget.month == new_month,
            Budget.id != budget_id
        ).first()

        if duplicate:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="A budget already exists for this month"
            )

    for field, value in update_data.items():
        setattr(budget, field, value)

    try:
        db.commit()
        db.refresh(budget)
        return budget

    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="A budget already exists for this month"
        )


# ==========================================
# DELETE BUDGET
# DELETE /budgets/{budget_id}
# ==========================================

@router.delete(
    "/{budget_id}",
    status_code=status.HTTP_204_NO_CONTENT
)
def delete_budget(
    budget_id: int,
    db: Session = Depends(get_db),
    user_id: int = Depends(get_current_user_id)
):
    budget = db.query(Budget).filter(
        Budget.id == budget_id,
        Budget.user_id == user_id
    ).first()

    if budget is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Budget not found"
        )

    try:
        db.delete(budget)
        db.commit()

    except Exception:
        db.rollback()
        raise

    return Response(
        status_code=status.HTTP_204_NO_CONTENT
    )
