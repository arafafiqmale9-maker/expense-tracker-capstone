
from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from database import get_db
from app.models import Category

router = APIRouter(
    prefix="/categories",
    tags=["Categories"]
)


@router.get("/")
def get_categories(db: Session = Depends(get_db)):
    categories = (
        db.query(Category)
        .order_by(Category.id.asc())
        .all()
    )

    return [
        {
            "id": category.id,
            "name": category.name
        }
        for category in categories
    ]
