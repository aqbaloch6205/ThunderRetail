from typing import Literal
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import text
from ..db import engine

router = APIRouter()

class Line(BaseModel):
    id: int
    qty: int = Field(gt=0)

class Bill(BaseModel):
    ref: str = Field(min_length=8)
    pay: Literal["Cash", "UPI", "Card"]
    lines: list[Line] = Field(min_length=1)

@router.post("/sales")
def sell(bill: Bill):
    with engine().begin() as db:  # any error rolls the whole bill back
        sale = db.scalar(text("INSERT INTO sales(ref,pay) VALUES(:ref,:pay) ON CONFLICT(ref) DO NOTHING RETURNING id"), {"ref": bill.ref, "pay": bill.pay})
        if sale is None:  # already saved: a retry after a lost reply
            row = db.execute(text("SELECT id,total::float FROM sales WHERE ref=:ref"), {"ref": bill.ref}).one()
            return {"bill": row[0], "total": row[1]}
        for line in sorted(bill.lines, key=lambda x: x.id):
            price = db.scalar(text("UPDATE items SET qty=qty-:qty WHERE id=:id AND qty>=:qty AND expiry>=CURRENT_DATE RETURNING price"), line.model_dump())
            if price is None:
                raise HTTPException(400, "Stock kam hai ya medicine expire hai")
            db.execute(text("INSERT INTO lines(sale,item,qty,price) VALUES(:s,:i,:q,:p)"), {"s": sale, "i": line.id, "q": line.qty, "p": price})
        total = db.scalar(text("UPDATE sales SET total=(SELECT sum(qty*price) FROM lines WHERE sale=:s) WHERE id=:s RETURNING total"), {"s": sale})
    return {"bill": sale, "total": float(total)}

@router.get("/today")
def today():
    with engine().connect() as db:
        total, bills = db.execute(text("SELECT coalesce(sum(total),0)::float,count(*) FROM sales WHERE at::date=CURRENT_DATE")).one()
    return {"total": total, "bills": bills}
