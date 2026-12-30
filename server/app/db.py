import json, secrets
from pathlib import Path
from alembic import command
from alembic.config import Config
from sqlalchemy import URL, create_engine, text

ROOT = Path(__file__).resolve().parent.parent
CFG = ROOT / "config.json"
_engine = None

def config():
    return json.loads(CFG.read_text()) if CFG.exists() else None

def url(c, database=None):
    return URL.create("postgresql+psycopg", c["user"], c["password"], c["host"], int(c["port"]), database or c["database"])

def migrate(target):
    cfg = Config()
    cfg.set_main_option("script_location", str(ROOT / "migrations"))
    cfg.attributes["url"] = target
    command.upgrade(cfg, "head")

def setup(c):
    global _engine
    if not c["database"].isidentifier():
        raise ValueError("Database name me sirf letters, numbers aur _")
    admin = create_engine(url(c, "postgres"), isolation_level="AUTOCOMMIT")
    with admin.connect() as db:
        if not db.scalar(text("SELECT 1 FROM pg_database WHERE datname=:n"), {"n": c["database"]}):
            db.execute(text(f'CREATE DATABASE "{c["database"]}"'))
    admin.dispose()
    migrate(url(c))
    c["code"] = (config() or {}).get("code") or f"{secrets.randbelow(10**6):06d}"
    CFG.write_text(json.dumps(c))
    _engine = None

def engine():
    global _engine
    if _engine is None:
        _engine = create_engine(url(config()), pool_pre_ping=True)
    return _engine
