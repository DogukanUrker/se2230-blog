"""Use case 5: the most liked posts and the author statistics."""
from flask import Blueprint, abort, g, render_template

import db

bp = Blueprint("stats", __name__)


@bp.route("/top")
def top_posts():
    posts = db.query_all(
        "SELECT post_id, title, excerpt, published_at, author_id, author_name, category_id, "
        "       category_name, like_count, comment_count "
        "FROM v_post_overview ORDER BY like_count DESC, post_id LIMIT 10")
    return render_template("post_list.html", heading="most liked",
                           note="the ten posts with the most likes", posts=posts,
                           page=1, has_next=False, ranked=True)


@bp.route("/authors")
def authors():
    rows = db.query_all(
        "SELECT author_id, username, display_name, published_posts, followers, "
        "       total_likes, total_comments "
        "FROM v_author_stats ORDER BY total_likes DESC, display_name")
    return render_template("authors.html", authors=rows)


@bp.route("/author/<int:author_id>")
def author(author_id):
    row = db.query_one(
        "SELECT s.author_id, s.username, s.display_name, s.published_posts, s.followers, "
        "       s.total_likes, s.total_comments, a.bio, a.website_url, u.status, u.created_at "
        "FROM v_author_stats s "
        "JOIN author a ON a.user_id = s.author_id "
        "JOIN v_user_public u ON u.user_id = s.author_id "
        "WHERE s.author_id = %s", (author_id,))
    if row is None:
        abort(404)
    posts = db.query_all(
        "SELECT post_id, title, published_at, category_name, like_count, comment_count "
        "FROM v_post_overview WHERE author_id = %s ORDER BY published_at DESC", (author_id,))
    is_following = False
    if g.user:
        is_following = db.query_one(
            "SELECT followed_at FROM follows WHERE follower_id = %s AND author_id = %s",
            (g.user["user_id"], author_id)) is not None
    return render_template("author.html", author=row, posts=posts, is_following=is_following)
