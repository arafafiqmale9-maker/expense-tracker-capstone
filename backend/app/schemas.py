
from datetime import date
from decimal import Decimal

from pydantic import BaseModel, EmailStr, Field, ConfigDict


# ==========================================
# USER AUTHENTICATION SCHEMAS
# ==========================================

class UserRegister(BaseModel):
    full_name: str = Field(min_length=2, max_length=100)
    email: EmailStr
    password: str = Field(min_length=6, max_length=128)


class UserLogin(BaseModel):
    email: EmailStr
    password: str


# ==========================================
# USER PROFILE SCHEMAS
# ==========================================

class UserProfileUpdate(BaseModel):
    full_name: str | None = Field(
        default=None,
        min_length=2,
        max_length=100
    )
    email: EmailStr | None = None


# ==========================================
# PASSWORD MANAGEMENT SCHEMAS
# ==========================================

class ChangePasswordRequest(BaseModel):
    current_password: str
    new_password: str = Field(
        min_length=6,
        max_length=128
    )


class ForgotPasswordRequest(BaseModel):
    email: EmailStr


class ResetPasswordRequest(BaseModel):
    reset_token: str = Field(
        min_length=6,
        max_length=6
    )
    new_password: str = Field(
        min_length=6,
        max_length=128
    )


# ==========================================
# USER RESPONSE SCHEMAS
# ==========================================

class UserResponse(BaseModel):
    id: int
    full_name: str
    email: EmailStr

    model_config = ConfigDict(from_attributes=True)


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"


# ==========================================
# EXPENSE SCHEMAS
# ==========================================

class ExpenseCreate(BaseModel):
    account_id: int
    category_id: int
    amount: Decimal = Field(
        gt=0,
        max_digits=12,
        decimal_places=2
    )
    expense_date: date
    description: str | None = Field(
        default=None,
        max_length=255
    )


class ExpenseUpdate(BaseModel):
    account_id: int | None = None
    category_id: int | None = None
    amount: Decimal | None = Field(
        default=None,
        gt=0,
        max_digits=12,
        decimal_places=2
    )
    expense_date: date | None = None
    description: str | None = Field(
        default=None,
        max_length=255
    )


class ExpenseResponse(BaseModel):
    id: int
    account_id: int
    category_id: int
    amount: Decimal
    expense_date: date
    description: str | None

    model_config = ConfigDict(from_attributes=True)


# ==========================================
# MONTHLY BUDGET SCHEMAS
# ==========================================

class BudgetCreate(BaseModel):
    month: str = Field(
        pattern=r"^\d{4}-(0[1-9]|1[0-2])$"
    )
    amount: Decimal = Field(
        gt=0,
        max_digits=12,
        decimal_places=2
    )


class BudgetUpdate(BaseModel):
    month: str | None = Field(
        default=None,
        pattern=r"^\d{4}-(0[1-9]|1[0-2])$"
    )
    amount: Decimal | None = Field(
        default=None,
        gt=0,
        max_digits=12,
        decimal_places=2
    )


class BudgetResponse(BaseModel):
    id: int
    user_id: int
    month: str
    amount: Decimal

    model_config = ConfigDict(from_attributes=True)


# ==========================================
# MONTHLY SPENDING SUMMARY SCHEMA
# ==========================================

class MonthlySummaryResponse(BaseModel):
    month: str
    budget_set: bool
    budget_amount: Decimal
    total_spent: Decimal
    remaining: Decimal
    percentage_used: Decimal | None


# ==========================================
# CATEGORY SPENDING REPORT SCHEMAS
# ==========================================

class CategorySpendingItem(BaseModel):
    category_id: int
    category_name: str
    total_spent: Decimal
    percentage: Decimal


class CategorySpendingReportResponse(BaseModel):
    month: str
    total_spent: Decimal
    categories: list[CategorySpendingItem]
