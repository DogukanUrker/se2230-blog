"""Database access: one MySQL connection per request.

Every statement that contains user input uses %s placeholders. The values
are passed separately in a tuple and are never glued into the SQL text.

The connection runs in autocommit mode: a single statement is stored at
once. Operations with several steps call begin() and then commit() or
rollback(), so the steps are stored together or not at all.
"""
import mysql.connector
from flask import current_app, g


def get_db():
    if "db" not in g:
        cfg = current_app.config
        g.db = mysql.connector.connect(
            host=cfg["DB_HOST"],
            port=cfg["DB_PORT"],
            user=cfg["DB_USER"],          # the limited user blog_app, never root
            password=cfg["DB_PASSWORD"],  # read from the environment
            database=cfg["DB_NAME"],
            charset="utf8mb4",
            autocommit=True,
            use_pure=True,
        )
    return g.db


def close_db(_exc=None):
    db = g.pop("db", None)
    if db is not None and db.is_connected():
        if db.in_transaction:
            db.rollback()
        db.close()


def query_all(sql, params=()):
    cur = get_db().cursor(dictionary=True)
    cur.execute(sql, params)
    rows = cur.fetchall()
    cur.close()
    return rows


def query_one(sql, params=()):
    rows = query_all(sql, params)
    return rows[0] if rows else None


def execute(sql, params=()):
    """Run INSERT / UPDATE / DELETE. Returns (affected rows, last insert id)."""
    cur = get_db().cursor()
    cur.execute(sql, params)
    result = (cur.rowcount, cur.lastrowid)
    cur.close()
    return result


def begin():
    get_db().start_transaction()


def commit():
    get_db().commit()


def rollback():
    get_db().rollback()
