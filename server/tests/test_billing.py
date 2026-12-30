import os
import pytest
from fastapi import HTTPException
from sqlalchemy import create_engine
from app import db
from app.features import billing, stock

@pytest.mark.skipif("TEST_DB_URL" not in os.environ, reason="needs an empty test database")
def test_bill_rules():
    db.migrate(os.environ["TEST_DB_URL"])
    db._engine = create_engine(os.environ["TEST_DB_URL"])
    stock.add(stock.Item(name="A", batch="1", expiry="2099-01-01", price="10", qty=5))
    item = stock.items()[0]["id"]
    bill = billing.Bill(ref="test-ref-1", pay="Cash", lines=[{"id": item, "qty": 2}])
    assert billing.sell(bill) == billing.sell(bill)  # retry makes no second bill
    with pytest.raises(HTTPException):
        billing.sell(billing.Bill(ref="test-ref-2", pay="Cash", lines=[{"id": item, "qty": 9}]))
    assert stock.items()[0]["qty"] == 3
