"""Reading posts (everyone) and use case 2: writing posts (authors)."""
import re

import mysql.connector
from flask import (Blueprint, abort, current_app, flash, g, redirect,
                   render_template, request, url_for)

import db
from auth import active_required, role_required

bp = Blueprint("posts", __name__)

TAG_RE = re.compile(r"^[a-z0-9][a-z0-9-]*$")

# the comment thread of one post: replies come right under their parent
THREAD_SQL = """
WITH RECURSIVE thread AS (
  SELECT c.post_id, c.comment_no, c.parent_comment_no, c.user_id, c.body, c.created_at,
         0 AS depth,
         CAST(LPAD(c.comment_no, 5, '0') AS CHAR(300)) AS sort_path
  FROM post_comment c
  WHERE c.post_id = %s AND c.parent_comment_no IS NULL
  UNION ALL
  SELECT c.post_id, c.comment_no, c.parent_comment_no, c.user_id, c.body, c.created_at,
         t.depth + 1,
         CONCAT(t.sort_path, '.', LPAD(c.comment_no, 5, '0'))
  FROM post_comment c
  JOIN thread t ON c.post_id = t.post_id AND c.parent_comment_no = t.comment_no
)
SELECT t.comment_no, t.parent_comment_no, t.body, t.created_at, t.depth,
       u.user_id, u.username, u.display_name, u.role
FROM thread t
JOIN v_user_public u ON u.user_id = t.user_id
ORDER BY t.sort_path
"""


def page_number():
    return max(request.args.get("page", 1, type=int), 1)


def list_posts(where="", params=(), order="o.published_at DESC"):
    """Read one page of published posts from the view v_post_overview."""
    per_page = current_app.config["POSTS_PER_PAGE"]
    page = page_number()
    rows = db.query_all(
        "SELECT o.post_id, o.title, o.excerpt, o.published_at, o.author_id, o.author_name, "
        "       o.category_id, o.category_name, o.like_count, o.comment_count "
        "FROM v_post_overview o " + where +
        " ORDER BY " + order + " LIMIT %s OFFSET %s",
        tuple(params) + (per_page + 1, (page - 1) * per_page),
    )
    return rows[:per_page], page, len(rows) > per_page


# ---------------------------------------------------------------- reading
@bp.route("/")
def index():
    q = request.args.get("q", "").strip()
    if q:
        # search: the text typed by the user is only ever a parameter value
        pattern = "%" + q + "%"
        posts, page, has_next = list_posts(
            "JOIN post p ON p.post_id = o.post_id WHERE o.title LIKE %s OR p.body LIKE %s",
            (pattern, pattern),
        )
    else:
        posts, page, has_next = list_posts()
    categories = db.query_all(
        "SELECT c.category_id, c.name, COUNT(*) AS posts FROM category c "
        "JOIN post p ON p.category_id = c.category_id AND p.status = 'published' "
        "GROUP BY c.category_id, c.name ORDER BY c.name"
    )
    return render_template("index.html", posts=posts, page=page, has_next=has_next,
                           q=q, categories=categories)


@bp.route("/category/<int:category_id>")
def category(category_id):
    cat = db.query_one("SELECT category_id, name, description FROM category "
                       "WHERE category_id = %s", (category_id,))
    if cat is None:
        abort(404)
    posts, page, has_next = list_posts("WHERE o.category_id = %s", (category_id,))
    return render_template("post_list.html", heading=cat["name"].lower(),
                           note=cat["description"], posts=posts, page=page, has_next=has_next)


@bp.route("/tag/<name>")
def tag(name):
    row = db.query_one("SELECT tag_id, name FROM tag WHERE name = %s", (name,))
    if row is None:
        abort(404)
    posts, page, has_next = list_posts(
        "JOIN post_tag pt ON pt.post_id = o.post_id WHERE pt.tag_id = %s", (row["tag_id"],))
    return render_template("post_list.html", heading="#" + row["name"],
                           note="posts with this tag", posts=posts, page=page, has_next=has_next)


@bp.route("/post/<int:post_id>")
def show(post_id):
    post = db.query_one(
        "SELECT p.post_id, p.title, p.body, p.status, p.created_at, p.updated_at, p.published_at, "
        "       p.author_id, u.display_name AS author_name, u.username AS author_username, "
        "       c.category_id, c.name AS category_name "
        "FROM post p "
        "JOIN v_user_public u ON u.user_id = p.author_id "
        "JOIN category c ON c.category_id = p.category_id "
        "WHERE p.post_id = %s",
        (post_id,),
    )
    if post is None:
        abort(404)
    is_owner = g.user is not None and g.user["user_id"] == post["author_id"]
    is_admin = g.user is not None and g.user["role"] == "admin"
    if post["status"] == "draft" and not (is_owner or is_admin):
        abort(404)  # drafts are visible only to their author and to administrators

    tags = db.query_all(
        "SELECT t.name FROM tag t JOIN post_tag pt ON pt.tag_id = t.tag_id "
        "WHERE pt.post_id = %s ORDER BY t.name", (post_id,))
    comments = db.query_all(THREAD_SQL, (post_id,))
    like_count = db.query_one("SELECT COUNT(*) AS n FROM post_like WHERE post_id = %s",
                              (post_id,))["n"]
    liked = bookmarked = False
    if g.user:
        uid = g.user["user_id"]
        liked = db.query_one("SELECT 1 AS x FROM post_like WHERE user_id = %s AND post_id = %s",
                             (uid, post_id)) is not None
        bookmarked = db.query_one("SELECT 1 AS x FROM bookmark WHERE user_id = %s AND post_id = %s",
                                  (uid, post_id)) is not None
    return render_template("post.html", post=post, tags=tags, comments=comments,
                           like_count=like_count, liked=liked, bookmarked=bookmarked,
                           is_owner=is_owner, is_admin=is_admin)


# ---------------------------------------------------------------- writing
def parse_tags(text):
    """'SQL, My Tag' -> ['sql', 'my-tag'] ; raises ValueError for a bad tag."""
    names = []
    for raw in text.split(","):
        name = re.sub(r"\s+", "-", raw.strip().lower())
        if not name:
            continue
        if not TAG_RE.match(name) or len(name) > 30:
            raise ValueError(f"'{raw.strip()}' is not a valid tag (use a-z, 0-9 and -).")
        if name not in names:
            names.append(name)
    if len(names) > 8:
        raise ValueError("a post can have at most 8 tags.")
    return names


def save_post(post_id, author_id, title, body, category_id, tag_names, publish):
    """Create or edit a post with its tags in ONE transaction."""
    db.begin()
    try:
        if post_id is None:
            _, post_id = db.execute(
                "INSERT INTO post (author_id, category_id, title, body) VALUES (%s, %s, %s, %s)",
                (author_id, category_id, title, body),
            )
        else:
            db.execute(
                "UPDATE post SET title = %s, body = %s, category_id = %s, updated_at = NOW() "
                "WHERE post_id = %s AND author_id = %s",
                (title, body, category_id, post_id, author_id),
            )
        if publish:
            db.execute(
                "UPDATE post SET status = 'published', published_at = NOW(), updated_at = NOW() "
                "WHERE post_id = %s AND author_id = %s AND status = 'draft'",
                (post_id, author_id),
            )
        # replace the tag set of the post
        db.execute("DELETE FROM post_tag WHERE post_id = %s", (post_id,))
        for name in tag_names:
            db.execute("INSERT IGNORE INTO tag (name) VALUES (%s)", (name,))
            tag_row = db.query_one("SELECT tag_id FROM tag WHERE name = %s", (name,))
            db.execute("INSERT INTO post_tag (post_id, tag_id) VALUES (%s, %s)",
                       (post_id, tag_row["tag_id"]))
        db.commit()
        return post_id
    except mysql.connector.Error:
        db.rollback()
        raise


@bp.route("/write")
@role_required("author")
def my_posts():
    posts = db.query_all(
        "SELECT p.post_id, p.title, p.status, p.updated_at, p.published_at, c.name AS category_name, "
        "       (SELECT COUNT(*) FROM post_like l WHERE l.post_id = p.post_id) AS like_count, "
        "       (SELECT COUNT(*) FROM post_comment pc WHERE pc.post_id = p.post_id) AS comment_count "
        "FROM post p JOIN category c ON c.category_id = p.category_id "
        "WHERE p.author_id = %s ORDER BY p.updated_at DESC",
        (g.user["user_id"],),
    )
    return render_template("write_list.html", posts=posts)


@bp.route("/write/new", methods=("GET", "POST"))
@bp.route("/write/<int:post_id>/edit", methods=("GET", "POST"))
@role_required("author")
@active_required
def edit(post_id=None):
    author_id = g.user["user_id"]
    post = None
    if post_id is not None:
        post = db.query_one(
            "SELECT post_id, title, body, category_id, status FROM post "
            "WHERE post_id = %s AND author_id = %s", (post_id, author_id))
        if post is None:
            abort(404)  # not found, or it belongs to another author

    form = {
        "title": post["title"] if post else "",
        "body": post["body"] if post else "",
        "category_id": post["category_id"] if post else None,
        "tags": "",
    }
    if post:
        rows = db.query_all("SELECT t.name FROM tag t JOIN post_tag pt ON pt.tag_id = t.tag_id "
                            "WHERE pt.post_id = %s ORDER BY t.name", (post_id,))
        form["tags"] = ", ".join(r["name"] for r in rows)

    if request.method == "POST":
        form = {
            "title": request.form.get("title", "").strip(),
            "body": request.form.get("body", "").strip(),
            "category_id": request.form.get("category_id", type=int),
            "tags": request.form.get("tags", ""),
        }
        publish = request.form.get("action") == "publish"
        errors = []
        if not 3 <= len(form["title"]) <= 150:
            errors.append("title: 3 to 150 characters.")
        if not form["body"]:
            errors.append("the post has no text.")
        if not form["category_id"]:
            errors.append("please choose a category.")
        try:
            tag_names = parse_tags(form["tags"])
        except ValueError as exc:
            errors.append(str(exc))
        if not errors:
            try:
                new_id = save_post(post_id, author_id, form["title"], form["body"],
                                   form["category_id"], tag_names, publish)
            except mysql.connector.Error as err:
                if err.errno == 1062:
                    errors.append("you already have a post with this title.")
                elif err.errno == 1452:
                    errors.append("this category does not exist.")
                else:
                    errors.append("the post could not be saved.")
            else:
                flash("post published." if publish else "post saved.")
                return redirect(url_for("posts.show", post_id=new_id))
        for message in errors:
            flash(message, "error")

    categories = db.query_all("SELECT category_id, name FROM category ORDER BY name")
    return render_template("write_form.html", post=post, form=form, categories=categories)


@bp.route("/write/<int:post_id>/unpublish", methods=("POST",))
@role_required("author")
@active_required
def unpublish(post_id):
    count, _ = db.execute(
        "UPDATE post SET status = 'draft', published_at = NULL, updated_at = NOW() "
        "WHERE post_id = %s AND author_id = %s AND status = 'published'",
        (post_id, g.user["user_id"]),
    )
    flash("post moved back to drafts." if count else "nothing changed.")
    return redirect(url_for("posts.my_posts"))
