"""Use case 1: register, log in, log out, and the profile page."""
import functools
import re
import secrets

import mysql.connector
from flask import (Blueprint, abort, flash, g, redirect, render_template,
                   request, session, url_for)
from werkzeug.security import check_password_hash, generate_password_hash

import db

bp = Blueprint("auth", __name__)

USERNAME_RE = re.compile(r"^[a-z0-9_]{3,30}$")


# ---------------------------------------------------------------- helpers
@bp.before_app_request
def load_logged_in_user():
    """Load the current user on every request, so a suspension is seen at once."""
    g.user = None
    user_id = session.get("user_id")
    if user_id is not None:
        g.user = db.query_one(
            "SELECT user_id, username, display_name, role, status "
            "FROM v_user_public WHERE user_id = %s",
            (user_id,),
        )
        if g.user is None:
            session.clear()


@bp.before_app_request
def check_csrf_token():
    """Every POST form carries a hidden token that must match the session."""
    if request.method == "POST":
        token = session.get("csrf_token")
        if not token or token != request.form.get("csrf_token"):
            abort(400, "invalid form token, please reload the page")


def csrf_token():
    if "csrf_token" not in session:
        session["csrf_token"] = secrets.token_hex(16)
    return session["csrf_token"]


def login_required(view):
    @functools.wraps(view)
    def wrapped(**kwargs):
        if g.user is None:
            flash("please log in first.", "error")
            return redirect(url_for("auth.login", next=request.path))
        return view(**kwargs)
    return wrapped


def role_required(role):
    def decorator(view):
        @functools.wraps(view)
        def wrapped(**kwargs):
            if g.user is None:
                flash("please log in first.", "error")
                return redirect(url_for("auth.login", next=request.path))
            if g.user["role"] != role:
                abort(403)
            return view(**kwargs)
        return wrapped
    return decorator


def active_required(view):
    """Suspended accounts can read but not write."""
    @functools.wraps(view)
    def wrapped(**kwargs):
        if g.user is not None and g.user["status"] == "suspended":
            flash("your account is suspended, so you can only read.", "error")
            return redirect(request.referrer or url_for("posts.index"))
        return view(**kwargs)
    return wrapped


def create_account(username, email, display_name, password, role, extra=None):
    """Insert the user row and the subclass row in ONE transaction.

    Either both rows are stored or none: a user without a subclass row
    would break the total specialization.
    """
    extra = extra or {}
    db.begin()
    try:
        _, user_id = db.execute(
            "INSERT INTO user_account (username, email, password_hash, display_name, role) "
            "VALUES (%s, %s, %s, %s, %s)",
            (username, email,
             generate_password_hash(password, method="pbkdf2:sha256"),
             display_name, role),
        )
        if role == "reader":
            db.execute("INSERT INTO reader (user_id) VALUES (%s)", (user_id,))
        elif role == "author":
            db.execute("INSERT INTO author (user_id, bio) VALUES (%s, %s)",
                       (user_id, extra.get("bio", "")))
        else:
            db.execute(
                "INSERT INTO administrator (user_id, staff_title, appointed_on) "
                "VALUES (%s, %s, CURRENT_DATE)",
                (user_id, extra.get("staff_title", "Moderator")),
            )
        db.commit()
        return user_id
    except mysql.connector.Error:
        db.rollback()
        raise


def validate_account_form(form):
    """Return (cleaned values, list of error messages)."""
    values = {
        "username": form.get("username", "").strip().lower(),
        "email": form.get("email", "").strip().lower(),
        "display_name": form.get("display_name", "").strip(),
        "password": form.get("password", ""),
    }
    errors = []
    if not USERNAME_RE.match(values["username"]):
        errors.append("username: 3 to 30 characters, only a-z, 0-9 and _.")
    if not re.match(r"^[^@\s]+@[^@\s]+\.[^@\s]+$", values["email"]) or len(values["email"]) > 120:
        errors.append("please enter a valid email address.")
    if not 1 <= len(values["display_name"]) <= 60:
        errors.append("display name: 1 to 60 characters.")
    if len(values["password"]) < 8:
        errors.append("password: at least 8 characters.")
    return values, errors


def duplicate_message(err):
    if err.errno == 1062:  # duplicate entry for a UNIQUE key
        if "uq_user_email" in err.msg:
            return "this email address is already registered."
        return "this username is already taken."
    return "the account could not be created."


# ------------------------------------------------------------------ views
@bp.route("/register", methods=("GET", "POST"))
def register():
    values = {}
    if request.method == "POST":
        values, errors = validate_account_form(request.form)
        role = request.form.get("role")
        if role not in ("reader", "author"):
            errors.append("please choose reader or author.")
        if not errors:
            try:
                user_id = create_account(values["username"], values["email"],
                                         values["display_name"], values["password"], role)
            except mysql.connector.Error as err:
                errors.append(duplicate_message(err))
            else:
                session.clear()
                session["user_id"] = user_id
                flash(f"welcome, {values['display_name']}. you are registered as {role}.")
                return redirect(url_for("posts.index"))
        for message in errors:
            flash(message, "error")
        values["role"] = role
    return render_template("register.html", values=values)


@bp.route("/login", methods=("GET", "POST"))
def login():
    if request.method == "POST":
        username = request.form.get("username", "").strip().lower()
        password = request.form.get("password", "")
        # parameterized: the input is a value, it can not change the statement
        user = db.query_one(
            "SELECT user_id, password_hash FROM user_account WHERE username = %s",
            (username,),
        )
        if user is None or not check_password_hash(user["password_hash"], password):
            flash("wrong username or password.", "error")
        else:
            session.clear()
            session["user_id"] = user["user_id"]
            target = request.args.get("next", "")
            if not target.startswith("/") or target.startswith("//"):
                target = url_for("posts.index")
            return redirect(target)
    return render_template("login.html")


@bp.route("/logout", methods=("POST",))
def logout():
    session.clear()
    return redirect(url_for("posts.index"))


@bp.route("/me", methods=("GET", "POST"))
@login_required
def profile():
    user_id = g.user["user_id"]
    role = g.user["role"]

    if request.method == "POST":
        display_name = request.form.get("display_name", "").strip()
        if not 1 <= len(display_name) <= 60:
            flash("display name: 1 to 60 characters.", "error")
            return redirect(url_for("auth.profile"))
        db.begin()
        try:
            db.execute("UPDATE user_account SET display_name = %s WHERE user_id = %s",
                       (display_name, user_id))
            if role == "reader":
                category_id = request.form.get("favorite_category_id", type=int)
                db.execute(
                    "UPDATE reader SET favorite_category_id = %s, weekly_digest = %s "
                    "WHERE user_id = %s",
                    (category_id or None, 1 if request.form.get("weekly_digest") else 0, user_id),
                )
            elif role == "author":
                website = request.form.get("website_url", "").strip() or None
                db.execute("UPDATE author SET bio = %s, website_url = %s WHERE user_id = %s",
                           (request.form.get("bio", "").strip()[:500], website, user_id))
            db.commit()
            flash("profile saved.")
        except mysql.connector.Error as err:
            db.rollback()
            if "ck_author_website" in str(err.msg):
                flash("the website must start with http:// or https://", "error")
            else:
                flash("the profile could not be saved.", "error")
        return redirect(url_for("auth.profile"))

    details = None
    if role == "reader":
        details = db.query_one("SELECT favorite_category_id, weekly_digest FROM reader "
                               "WHERE user_id = %s", (user_id,))
    elif role == "author":
        details = db.query_one("SELECT bio, website_url FROM author WHERE user_id = %s",
                               (user_id,))
    else:
        details = db.query_one("SELECT staff_title, appointed_on FROM administrator "
                               "WHERE user_id = %s", (user_id,))
    categories = db.query_all("SELECT category_id, name FROM category ORDER BY name")
    return render_template("profile.html", details=details, categories=categories)
