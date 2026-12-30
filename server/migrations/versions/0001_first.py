from alembic import op

revision = "0001"
down_revision = None

def upgrade():
    op.execute("CREATE TABLE items(id serial PRIMARY KEY, name text NOT NULL, batch text NOT NULL, expiry date NOT NULL, price numeric(12,2) NOT NULL CHECK(price>=0), qty int NOT NULL CHECK(qty>=0))")
    op.execute("CREATE TABLE sales(id serial PRIMARY KEY, ref text UNIQUE NOT NULL, at timestamptz DEFAULT now(), pay text NOT NULL, total numeric(12,2))")
    op.execute("CREATE TABLE lines(sale int REFERENCES sales, item int REFERENCES items, qty int NOT NULL, price numeric(12,2) NOT NULL)")
