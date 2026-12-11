"""Configuration: every secret comes from the environment (or the .env file)."""
import os

from dotenv import load_dotenv

# .env sits next to this file and is not part of the source code
load_dotenv(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".env"))


def _required(name: str) -> str:
    value = os.environ.get(name)
    if not value:
        raise RuntimeError(
            f"{name} is not set. Copy app/.env.example to app/.env and fill it in."
        )
    return value


class Config:
    DB_HOST = os.environ.get("DB_HOST", "127.0.0.1")
    DB_PORT = int(os.environ.get("DB_PORT", "3306"))
    DB_NAME = os.environ.get("DB_NAME", "se2230_blog")
    DB_USER = os.environ.get("DB_USER", "blog_app")
    DB_PASSWORD = _required("DB_PASSWORD")
    SECRET_KEY = _required("SECRET_KEY")
    POSTS_PER_PAGE = 10
