from datetime import date
from decimal import Decimal
from fastapi import APIRouter
from pydantic import BaseModel, Field
from sqlalchemy import text
from ..db import engine

router = APIRouter()

class Item(BaseModel):
    name: str = Field(min_length=1)
    batch: str = Field(min_length=1)
    expiry: date
    price: Decimal = Field(ge=0, decimal_places=2)
    qty: int = Field(ge=0)

@router.get("/items")
def items():
    with engine().connect() as db:
        rows = db.execute(text("SELECT id,name,batch,expiry,price::float AS price,qty,expiry-CURRENT_DATE AS days FROM items ORDER BY name,expiry"))
        return [dict(r._mapping) for r in rows]

@router.post("/items")
def add(item: Item):
    with engine().begin() as db:
        db.execute(text("INSERT INTO items(name,batch,expiry,price,qty) VALUES(:name,:batch,:expiry,:price,:qty)"), item.model_dump())
    return {}
