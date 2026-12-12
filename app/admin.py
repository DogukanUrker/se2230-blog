"""Use case 6: moderation. Remove posts and comments, suspend users.

Every action sets two session variables first:
    SET @app_user_id = <administrator id>, @app_reason = <text>
The audit triggers read them and write the audit_log rows. The
application itself has no INSERT, UPDATE or DELETE right on audit_log.
"""
import mysql.connector
from flask import Blueprint, abort, flash, g, redirect, render_template, request, url_for

import db
from auth import create_account, duplicate_message, role_required, validate_account_form

bp = Blueprint("admin", __name__, url_prefix="/admin")


class SimulatedFailure(Exception):
    """Raised on purpose in the demo to show that ROLLBACK undoes the work."""


def set_actor(reason):
    db.execute("SET @app_user_id = %s, @app_reason = %s", (g.user["user_id"], reason))


def count_of(number, word):
    """count_of(1, "tag") -> "1 tag", count_of(4, "like") -> "4 likes"."""
    if number == 1:
        return f"1 {word}"
    return f"{number} " + ("replies" if word == "reply" else word + "s")


def explain(err):
    if "ck_audit_reason" in str(err.msg):
        return "the reason must have at least 5 characters (CHECK constraint on audit_log)."
    return f"database error {err.errno}: {err.msg}"


def count_rows(post_id):
    return db.query_one(
        "SELECT (SELECT COUNT(*) FROM post_comment WHERE post_id = %s) AS comments, "
        "       (SELECT COUNT(*) FROM post_like    WHERE post_id = %s) AS likes, "
        "       (SELECT COUNT(*) FROM bookmark     WHERE post_id = %s) AS bookmarks, "
        "       (SELECT COUNT(*) FROM post_tag     WHERE post_id = %s) AS tags",
        (post_id, post_id, post_id, post_id))


@bp.route("/")
@role_required("admin")
def home():
    counts = db.query_one(
        "SELECT (SELECT COUNT(*) FROM v_user_public) AS users, "
        "       (SELECT COUNT(*) FROM v_user_public WHERE status = 'suspended') AS suspended, "
        "       (SELECT COUNT(*) FROM post) AS posts, "
        "       (SELECT COUNT(*) FROM post_comment) AS comments, "
        "       (SELECT COUNT(*) FROM audit_log) AS audit_rows")
    return render_template("admin_home.html", counts=counts)


# ----------------------------------------------------- THE TRANSACTION
def remove_post_with_comments(post_id, reason, fail_midway=False):
    """Delete a post together with its comments, likes, bookmarks and tags.

    All steps are one transaction: COMMIT at the end stores them together,
    any error on the way leads to ROLLBACK and nothing is changed.
    Returns the number of comments that were deleted.
    """
    db.begin()                                    # START TRANSACTION
    try:
        set_actor(reason)
        # 1. lock the post row, so nobody can comment on it while we work
        post = db.query_one("SELECT post_id FROM post WHERE post_id = %s FOR UPDATE",
                            (post_id,))
        if post is None:
            raise LookupError("the post does not exist")
        # 2. comments, newest first: a reply is always deleted before its parent
        comments, _ = db.execute(
            "DELETE FROM post_comment WHERE post_id = %s ORDER BY comment_no DESC", (post_id,))
        # 3. the relationship rows that point to the post
        db.execute("DELETE FROM post_like WHERE post_id = %s", (post_id,))
        db.execute("DELETE FROM bookmark  WHERE post_id = %s", (post_id,))
        db.execute("DELETE FROM post_tag  WHERE post_id = %s", (post_id,))
        if fail_midway:
            raise SimulatedFailure("simulated failure after step 3")
        # 4. the post itself
        db.execute("DELETE FROM post WHERE post_id = %s", (post_id,))
        db.commit()                               # COMMIT
        return comments
    except Exception:
        db.rollback()                             # ROLLBACK
        raise


@bp.route("/post/<int:post_id>/remove", methods=("GET", "POST"))
@role_required("admin")
def remove_post(post_id):
    post = db.query_one(
        "SELECT p.post_id, p.title, p.status, u.display_name AS author_name "
        "FROM post p JOIN v_user_public u ON u.user_id = p.author_id WHERE p.post_id = %s",
        (post_id,))
    if post is None:
        abort(404)

    if request.method == "POST":
        reason = request.form.get("reason", "").strip()
        fail_midway = request.form.get("simulate_failure") == "1"
        before = count_rows(post_id)
        try:
            removed = remove_post_with_comments(post_id, reason, fail_midway)
        except SimulatedFailure:
            after = count_rows(post_id)
            def summary(c):
                return (f"{count_of(c['comments'], 'comment')}, {count_of(c['likes'], 'like')}, "
                        f"{count_of(c['bookmarks'], 'bookmark')} and {count_of(c['tags'], 'tag')}")
            flash(f"ROLLBACK. the simulated failure happened after {summary(before)} were deleted "
                  f"inside the transaction. after the rollback the post still has {summary(after)}, "
                  f"and no audit row was written.", "error")
        except mysql.connector.Error as err:
            flash("ROLLBACK, nothing was changed. " + explain(err), "error")
        except LookupError:
            abort(404)
        else:
            flash(f"COMMIT. post #{post_id} was removed together with {count_of(removed, 'comment')}. "
                  f"the audit log has {count_of(removed + 1, 'new row')}.")
            return redirect(url_for("admin.audit"))
        return redirect(url_for("admin.remove_post", post_id=post_id))

    return render_template("admin_remove_post.html", post=post, counts=count_rows(post_id))


# ------------------------------------------------- remove one comment
SUBTREE_SQL = """
WITH RECURSIVE thread AS (
  SELECT comment_no FROM post_comment WHERE post_id = %s AND comment_no = %s
  UNION ALL
  SELECT c.comment_no FROM post_comment c
  JOIN thread t ON c.parent_comment_no = t.comment_no
  WHERE c.post_id = %s
)
"""


@bp.route("/post/<int:post_id>/comment/<int:comment_no>/remove", methods=("GET", "POST"))
@role_required("admin")
def remove_comment(post_id, comment_no):
    comment = db.query_one(
        "SELECT c.post_id, c.comment_no, c.body, u.display_name, p.title "
        "FROM post_comment c "
        "JOIN v_user_public u ON u.user_id = c.user_id "
        "JOIN post p ON p.post_id = c.post_id "
        "WHERE c.post_id = %s AND c.comment_no = %s", (post_id, comment_no))
    if comment is None:
        abort(404)
    replies = db.query_one(SUBTREE_SQL + "SELECT COUNT(*) - 1 AS n FROM thread",
                           (post_id, comment_no, post_id))["n"]

    if request.method == "POST":
        reason = request.form.get("reason", "").strip()
        db.begin()
        try:
            set_actor(reason)
            # the comment and all replies below it, deepest (newest) first
            removed, _ = db.execute(
                SUBTREE_SQL +
                "DELETE FROM post_comment WHERE post_id = %s "
                "AND comment_no IN (SELECT comment_no FROM thread) ORDER BY comment_no DESC",
                (post_id, comment_no, post_id, post_id))
            db.commit()
        except mysql.connector.Error as err:
            db.rollback()
            flash("ROLLBACK, nothing was changed. " + explain(err), "error")
            return redirect(url_for("admin.remove_comment", post_id=post_id, comment_no=comment_no))
        flash(f"comment #{comment_no} removed" +
              (f" together with {count_of(removed - 1, 'reply')}." if removed > 1 else "."))
        return redirect(url_for("posts.show", post_id=post_id) + "#comments")

    return render_template("admin_remove_comment.html", comment=comment, replies=replies)


# ------------------------------------------------ users and suspension
@bp.route("/users")
@role_required("admin")
def users():
    rows = db.query_all(
        "SELECT user_id, username, display_name, role, status, created_at "
        "FROM v_user_public ORDER BY status DESC, role, username")
    return render_template("admin_users.html", users=rows)


@bp.route("/users/<int:user_id>/status", methods=("POST",))
@role_required("admin")
def set_status(user_id):
    new_status = request.form.get("status")
    reason = request.form.get("reason", "").strip()
    if new_status not in ("active", "suspended"):
        abort(400)
    db.begin()
    try:
        set_actor(reason)
        count, _ = db.execute(
            "UPDATE user_account SET status = %s WHERE user_id = %s AND status <> %s",
            (new_status, user_id, new_status))
        db.commit()
        flash("status changed, the audit log has a new row." if count else "nothing changed.")
    except mysql.connector.Error as err:
        db.rollback()
        if "ck_user_admin_active" in str(err.msg):
            flash("an administrator can not be suspended (CHECK constraint on user_account).", "error")
        else:
            flash("ROLLBACK, nothing was changed. " + explain(err), "error")
    return redirect(url_for("admin.users"))


@bp.route("/users/new-admin", methods=("GET", "POST"))
@role_required("admin")
def new_admin():
    values = {}
    if request.method == "POST":
        values, errors = validate_account_form(request.form)
        title = request.form.get("staff_title", "").strip() or "Moderator"
        if not errors:
            try:
                create_account(values["username"], values["email"], values["display_name"],
                               values["password"], "admin", {"staff_title": title[:60]})
            except mysql.connector.Error as err:
                errors.append(duplicate_message(err))
            else:
                flash(f"administrator {values['username']} created.")
                return redirect(url_for("admin.users"))
        for message in errors:
            flash(message, "error")
    return render_template("admin_new_admin.html", values=values)


@bp.route("/audit")
@role_required("admin")
def audit():
    rows = db.query_all(
        "SELECT al.log_id, al.logged_at, al.action, al.post_id, al.comment_no, al.reason, "
        "       al.snapshot, al.db_user, adm.display_name AS admin_name, "
        "       tgt.display_name AS target_name "
        "FROM audit_log al "
        "LEFT JOIN v_user_public adm ON adm.user_id = al.admin_id "
        "JOIN v_user_public tgt ON tgt.user_id = al.target_user_id "
        "ORDER BY al.log_id DESC LIMIT 200")
    return render_template("admin_audit.html", rows=rows)
