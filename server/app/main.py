import secrets, socket, time
import uvicorn
from fastapi import Depends, FastAPI, Header, HTTPException, Request
from pydantic import BaseModel
from sqlalchemy import create_engine
from . import db
from .features import billing, stock

app = FastAPI(title="RT Thunder Retail")
fails: dict[str, tuple[int, float]] = {}

def is_local(r: Request):
    return r.client.host == "127.0.0.1" and r.url.hostname in ("127.0.0.1", "localhost")

def auth(r: Request, x_key: str | None = Header(None)):
    if is_local(r) and x_key is not None:
        return
    ip = r.client.host
    count, until = fails.get(ip, (0, 0))
    if time.time() < until:
        raise HTTPException(429, "1 minute baad try karo")
    c = db.config()
    if not c or not x_key or not secrets.compare_digest(x_key.encode(), c["code"].encode()):
        fails[ip] = (count + 1, time.time() + 60 if count >= 4 else 0)
        raise HTTPException(401, "Pairing code galat hai")
    fails.pop(ip, None)

def ready():
    if not db.config():
        raise HTTPException(409, "PC par database setup karo")

class Setup(BaseModel):
    host: str
    port: int
    database: str
    user: str
    password: str

@app.post("/setup", dependencies=[Depends(auth)])
def do_setup(body: Setup, r: Request):
    if not is_local(r):
        raise HTTPException(403, "Setup sirf shop PC par")
    try:
        db.setup(body.model_dump())
    except Exception as e:
        raise HTTPException(400, str(e))
    return {}

@app.post("/setup/test", dependencies=[Depends(auth)])
def test_setup(body: Setup, r: Request):
    if not is_local(r):
        raise HTTPException(403, "Setup only on the shop PC")
    try:
        e = create_engine(db.url(body.model_dump(), "postgres"))
        with e.connect():
            pass
        e.dispose()
    except Exception as x:
        raise HTTPException(400, str(x))
    return {}

@app.get("/pair", dependencies=[Depends(auth), Depends(ready)])
def pair(r: Request):
    if not is_local(r):
        return {}
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect(("10.255.255.255", 1))
        ip = s.getsockname()[0]
    except OSError:
        ip = "127.0.0.1"
    finally:
        s.close()
    return {"ip": ip, "port": 8080, "code": db.config()["code"]}

for feature in (stock, billing):
    app.include_router(feature.router, dependencies=[Depends(auth), Depends(ready)])

if __name__ == "__main__":
    if db.config():
        db.migrate(db.url(db.config()))
    uvicorn.run(app, host="0.0.0.0", port=8080)
