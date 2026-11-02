
from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from database import get_db
from app.models import Account
from app.security import decode_access_token

from fastapi import HTTPException, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials

router = APIRouter(
    prefix="/accounts",
    tags=["Accounts"]
)

security = HTTPBearer()


def get_current_user_id(
    credentials: HTTPAuthorizationCredentials = Depends(security)
):
    try:
        payload = decode_access_token(credentials.credentials)
        user_id = payload.get("sub")

        if not user_id:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid access token"
            )

        return int(user_id)

    except Exception:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired access token"
        )


@router.get("/")
def get_my_accounts(
    db: Session = Depends(get_db),
    user_id: int = Depends(get_current_user_id)
):
    accounts = db.query(Account).filter(
        Account.user_id == user_id
    ).order_by(Account.id).all()

    return [
        {
            "id": account.id,
            "name": account.name,
            "user_id": account.user_id
        }
        for account in accounts
    ]
