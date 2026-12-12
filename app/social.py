"""Use cases 3, 4 and 5: comments and replies, follows and the feed,
likes and bookmarks."""
import mysql.connector
from flask import Blueprint, abort, flash, g, redirect, render_template, request, url_for

import db
from auth import active_required, login_required
from posts import list_posts

bp = Blueprint("social", __name__)


def published_post_or_404(post_id):
    post = db.query_one("SELECT post_id FROM post WHERE post_id = %s AND status = 'published'",
                        (post_id,))
    if post is None:
        abort(404)
    return post


# ------------------------------------------------- use case 3: comments
@bp.route("/post/<int:post_id>/comment", methods=("POST",))
@login_required
def add_comment(post_id):
    """Insert a comment or a reply through the stored procedure sp_add_comment.

    The application user has no INSERT privilege on post_comment; the
    procedure is the only way in. The business rule (no suspended users,
    only published posts) is NOT checked here on purpose: the trigger
    trg_comment_before_insert enforces it and its message is shown.
    """
    body = request.form.get("body", "").strip()
    parent_no = request.form.get("parent_no", type=int)  # None for a top-level comment
    if not body or len(body) > 1000:
        flash("a comment needs 1 to 1000 characters.", "error")
        return redirect(url_for("posts.show", post_id=post_id))

    cur = db.get_db().cursor()
    try:
        result = cur.callproc("sp_add_comment",
                              (post_id, g.user["user_id"], parent_no, body, 0))
        flash(f"comment #{int(result[4])} added.")
    except mysql.connector.Error as err:
        if err.sqlstate == "45000":      # raised by SIGNAL in the trigger or procedure
            flash("the database refused the comment: " + err.msg, "error")
        elif err.errno in (1452, 3819):  # foreign key or CHECK: no such parent comment
            flash("the comment you are replying to does not exist any more.", "error")
        else:
            flash("the comment could not be saved.", "error")
    finally:
        cur.close()
    return redirect(url_for("posts.show", post_id=post_id) + "#comments")


# ---------------------------------------- use case 5: likes and bookmarks
def toggle(table, post_id):
    """Insert the (user, post) pair, or delete it when it is already there."""
    user_id = g.user["user_id"]
    # table is one of two fixed names from the code below, never user input
    deleted, _ = db.execute(f"DELETE FROM {table} WHERE user_id = %s AND post_id = %s",
                            (user_id, post_id))
    if not deleted:
        db.execute(f"INSERT INTO {table} (user_id, post_id) VALUES (%s, %s)",
                   (user_id, post_id))
    return not deleted


@bp.route("/post/<int:post_id>/like", methods=("POST",))
@login_required
@active_required
def like(post_id):
    published_post_or_404(post_id)
    flash("liked." if toggle("post_like", post_id) else "like removed.")
    return redirect(url_for("posts.show", post_id=post_id))


@bp.route("/post/<int:post_id>/bookmark", methods=("POST",))
@login_required
@active_required
def bookmark(post_id):
    published_post_or_404(post_id)
    flash("bookmarked." if toggle("bookmark", post_id) else "bookmark removed.")
    return redirect(url_for("posts.show", post_id=post_id))


@bp.route("/bookmarks")
@login_required
def bookmarks():
    posts, page, has_next = list_posts(
        "JOIN bookmark b ON b.post_id = o.post_id WHERE b.user_id = %s",
        (g.user["user_id"],), order="b.saved_at DESC")
    return render_template("post_list.html", heading="bookmarks",
                           note="posts you saved for later", posts=posts,
                           page=page, has_next=has_next)


# ------------------------------------------- use case 4: follows and feed
@bp.route("/author/<int:author_id>/follow", methods=("POST",))
@login_required
@active_required
def follow(author_id):
    user_id = g.user["user_id"]
    if user_id == author_id:
        flash("you can not follow yourself.", "error")
        return redirect(url_for("stats.author", author_id=author_id))
    deleted, _ = db.execute("DELETE FROM follows WHERE follower_id = %s AND author_id = %s",
                            (user_id, author_id))
    if deleted:
        flash("unfollowed.")
    else:
        try:
            db.execute("INSERT INTO follows (follower_id, author_id) VALUES (%s, %s)",
                       (user_id, author_id))
            flash("you now follow this author.")
        except mysql.connector.Error:
            abort(404)  # the foreign key says: this id is not an author
    return redirect(url_for("stats.author", author_id=author_id))


@bp.route("/feed")
@login_required
def feed():
    posts, page, has_next = list_posts(
        "JOIN follows f ON f.author_id = o.author_id WHERE f.follower_id = %s",
        (g.user["user_id"],))
    following = db.query_all(
        "SELECT u.user_id, u.display_name, f.followed_at FROM follows f "
        "JOIN v_user_public u ON u.user_id = f.author_id "
        "WHERE f.follower_id = %s ORDER BY u.display_name", (g.user["user_id"],))
    return render_template("post_list.html", heading="your feed",
                           note="posts from the authors you follow", posts=posts,
                           page=page, has_next=has_next, following=following)
