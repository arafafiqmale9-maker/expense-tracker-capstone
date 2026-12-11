
import secrets
import hashlib
from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from database import get_db
from app.models import User, Account
from app.schemas import (
    UserRegister,
    UserLogin,
    UserResponse,
    TokenResponse,
    UserProfileUpdate,
    ChangePasswordRequest,
    ForgotPasswordRequest,
    ResetPasswordRequest
)
from app.security import (
    hash_password,
    verify_password,
    create_access_token
)
from app.routers.accounts import get_current_user_id


router = APIRouter(
    prefix="/auth",
    tags=["Authentication"]
)


# ==========================================
# LOCAL PASSWORD RESET STORAGE
# ==========================================

# Local demonstration only.
# Codes are lost when the backend restarts.
# Only hashed codes are stored in memory.

password_reset_codes = {}


def hash_reset_code(code: str) -> str:
    return hashlib.sha256(code.encode("utf-8")).hexdigest()


# ==========================================
# USER REGISTRATION
# ==========================================

@router.post(
    "/register",
    response_model=UserResponse,
    status_code=status.HTTP_201_CREATED
)
def register_user(
    user_data: UserRegister,
    db: Session = Depends(get_db)
):
    existing_user = db.query(User).filter(
        User.email == user_data.email
    ).first()

    if existing_user:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Email is already registered"
        )

    new_user = User(
        full_name=user_data.full_name,
        email=user_data.email,
        password_hash=hash_password(user_data.password)
    )

    try:
        db.add(new_user)
        db.flush()

        for account_name in ["MTN MoMo", "Airtel Money", "Cash"]:
            db.add(
                Account(
                    user_id=new_user.id,
                    name=account_name
                )
            )

        db.commit()
        db.refresh(new_user)
        return new_user

    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Registration failed. Please try again."
        )


# ==========================================
# USER LOGIN
# ==========================================

@router.post("/login", response_model=TokenResponse)
def login_user(
    user_data: UserLogin,
    db: Session = Depends(get_db)
):
    user = db.query(User).filter(
        User.email == user_data.email
    ).first()

    if not user or not verify_password(
        user_data.password,
        user.password_hash
    ):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password",
            headers={"WWW-Authenticate": "Bearer"}
        )

    access_token = create_access_token(
        data={"sub": str(user.id)}
    )

    return {
        "access_token": access_token,
        "token_type": "bearer"
    }


# ==========================================
# GET CURRENT USER PROFILE
# ==========================================

@router.get("/me", response_model=UserResponse)
def get_my_profile(
    user_id: int = Depends(get_current_user_id),
    db: Session = Depends(get_db)
):
    user = db.query(User).filter(
        User.id == user_id
    ).first()

    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found"
        )

    return user


# ==========================================
# UPDATE CURRENT USER PROFILE
# ==========================================

@router.put("/me", response_model=UserResponse)
def update_my_profile(
    profile_data: UserProfileUpdate,
    user_id: int = Depends(get_current_user_id),
    db: Session = Depends(get_db)
):
    user = db.query(User).filter(
        User.id == user_id
    ).first()

    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found"
        )

    updates = profile_data.model_dump(exclude_unset=True)

    if not updates:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Provide at least one profile field to update"
        )

    if "full_name" in updates:
        if updates["full_name"] is None:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail="Full name cannot be empty"
            )
        user.full_name = updates["full_name"]

    if "email" in updates:
        if updates["email"] is None:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail="Email cannot be empty"
            )

        existing_user = db.query(User).filter(
            User.email == updates["email"],
            User.id != user_id
        ).first()

        if existing_user:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Email is already registered"
            )

        user.email = updates["email"]

    try:
        db.commit()
        db.refresh(user)
        return user

    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Profile update failed. Please try again."
        )


# ==========================================
# CHANGE CURRENT USER PASSWORD
# ==========================================

@router.put("/change-password")
def change_password(
    password_data: ChangePasswordRequest,
    user_id: int = Depends(get_current_user_id),
    db: Session = Depends(get_db)
):
    user = db.query(User).filter(
        User.id == user_id
    ).first()

    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found"
        )

    if not verify_password(
        password_data.current_password,
        user.password_hash
    ):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Current password is incorrect"
        )

    if password_data.current_password == password_data.new_password:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="New password must be different from current password"
        )

    try:
        user.password_hash = hash_password(
            password_data.new_password
        )
        db.commit()

        return {"message": "Password changed successfully"}

    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Password change failed. Please try again."
        )


# ==========================================
# FORGOT PASSWORD
# ==========================================

@router.post("/forgot-password")
def forgot_password(
    request: ForgotPasswordRequest,
    db: Session = Depends(get_db)
):
    user = db.query(User).filter(
        User.email == request.email
    ).first()

    # Always return the same public response.
    if user:
        reset_code = f"{secrets.randbelow(1000000):06d}"

        password_reset_codes[user.id] = {
            "code_hash": hash_reset_code(reset_code),
            "expires_at": datetime.now(timezone.utc) + timedelta(minutes=10)
        }

        # Local demonstration only.
        # Never include this code in the API response.
        print(
            f"\nPASSWORD RESET CODE for user ID {user.id}: "
            f"{reset_code}\n",
            flush=True
        )

    return {
        "message": (
            "If an account exists with that email, "
            "password reset instructions have been generated."
        )
    }


# ==========================================
# RESET PASSWORD
# ==========================================

@router.post("/reset-password")
def reset_password(
    request: ResetPasswordRequest,
    db: Session = Depends(get_db)
):
    supplied_code_hash = hash_reset_code(request.reset_token)
    current_time = datetime.now(timezone.utc)

    matching_user_id = None

    for user_id, reset_data in list(password_reset_codes.items()):
        if secrets.compare_digest(
            supplied_code_hash,
            reset_data["code_hash"]
        ):
            matching_user_id = user_id
            break

    if matching_user_id is None:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid or expired reset code"
        )

    reset_data = password_reset_codes[matching_user_id]

    if current_time >= reset_data["expires_at"]:
        password_reset_codes.pop(matching_user_id, None)

        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid or expired reset code"
        )

    user = db.query(User).filter(
        User.id == matching_user_id
    ).first()

    if not user:
        password_reset_codes.pop(matching_user_id, None)

        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid or expired reset code"
        )

    try:
        user.password_hash = hash_password(request.new_password)
        db.commit()

        # Delete the code after successful use.
        password_reset_codes.pop(matching_user_id, None)

        return {
            "message": "Password reset successfully"
        }

    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Password reset failed. Please try again."
        )
