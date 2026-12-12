"""End-to-end test of the six use cases through the running web application.

Needs: a freshly rebuilt database (sql/01 ... 05), the Flask app running,
and the packages of app/requirements.txt plus `requests`.

    python tests/e2e_test.py                     (app on http://127.0.0.1:5000)
    python tests/e2e_test.py http://127.0.0.1:5057

It changes data (new users, posts, comments, a removed post), so rebuild
the database afterwards. Database counts are read with the limited
application user from app/.env, never with root.
"""
import os
import re
import sys

import mysql.connector
import requests
from dotenv import dotenv_values

BASE = sys.argv[1].rstrip("/") if len(sys.argv) > 1 else "http://127.0.0.1:5000"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENV = dotenv_values(os.path.join(ROOT, "app", ".env"))
PASSWORD = "demo1234"
INJECTION = "' OR '1'='1"

results = []


def check(name, condition, detail=""):
    results.append(bool(condition))
    print(("PASS  " if condition else "FAIL  ") + name + (f"   [{detail}]" if detail else ""))


def sql_value(query, params=()):
    conn = mysql.connector.connect(
        host=ENV["DB_HOST"], port=int(ENV["DB_PORT"]), user=ENV["DB_USER"],
        password=ENV["DB_PASSWORD"], database=ENV["DB_NAME"], use_pure=True)
    cur = conn.cursor()
    cur.execute(query, params)
    value = cur.fetchone()[0]
    conn.close()
    return value


class Browser:
    """A requests session that fills in the hidden CSRF token of each form."""

    def __init__(self):
        self.s = requests.Session()

    def get(self, path):
        return self.s.get(BASE + path)

    def post(self, path, data=None, token_from="/login"):
        page = self.s.get(BASE + token_from).text
        token = re.search(r'name="csrf_token" value="([0-9a-f]+)"', page).group(1)
        payload = {"csrf_token": token}
        payload.update(data or {})
        return self.s.post(BASE + path, data=payload)

    def login(self, username, password=PASSWORD):
        return self.post("/login", {"username": username, "password": password})

    def logged_in(self):
        return "log out" in self.get("/").text


# ------------------------------------------------------------ use case 1
print("\n== use case 1: register and log in as reader, author, administrator")
b = Browser()
r = b.post("/register", {"role": "reader", "username": "test_reader", "display_name": "Test Reader",
                         "email": "test.reader@example.com", "password": "secret-pass-1"},
           token_from="/register")
check("a new reader can register", "you are registered as reader" in r.text)
check("the user row and the reader row exist",
      sql_value("SELECT COUNT(*) FROM user_account u JOIN reader r ON r.user_id = u.user_id "
                "WHERE u.username = %s", ("test_reader",)) == 1)
check("the password is stored as a hash, not as text",
      sql_value("SELECT password_hash FROM user_account WHERE username = %s",
                ("test_reader",)).startswith("pbkdf2:sha256"))

b2 = Browser()
r = b2.post("/register", {"role": "author", "username": "test_reader", "display_name": "Copy",
                          "email": "other@example.com", "password": "secret-pass-1"},
            token_from="/register")
check("a duplicate username is refused", "already taken" in r.text and not b2.logged_in())
check("the failed registration left no half-made account (rollback)",
      sql_value("SELECT COUNT(*) FROM user_account WHERE email = %s", ("other@example.com",)) == 0)

author = Browser()
r = author.post("/register", {"role": "author", "username": "test_author", "display_name": "Test Author",
                              "email": "test.author@example.com", "password": "secret-pass-2"},
                token_from="/register")
check("a new author can register", "you are registered as author" in r.text)

b3 = Browser()
b3.login("ece_turan", "wrong-password")
check("a wrong password is refused", not b3.logged_in())
b3.login("ece_turan")
check("reader ece_turan can log in", b3.logged_in())
reader = b3

admin = Browser()
admin.login("dogukan")
check("administrator dogukan can log in and sees the moderation link",
      "moderation" in admin.get("/").text)
check("a reader gets 403 on the moderation pages", reader.get("/admin/").status_code == 403)

# -------------------------------------------------- SQL injection test
print("\n== SQL injection test:  ' OR '1'='1")
x = Browser()
r = x.post("/login", {"username": INJECTION, "password": INJECTION})
check("login with the injection string as username and password fails",
      "wrong username or password" in r.text and not x.logged_in())
x = Browser()
r = x.post("/login", {"username": "dogukan", "password": INJECTION})
check("login as a real user with the injection string as password fails",
      "wrong username or password" in r.text and not x.logged_in())
r = x.get("/?q=" + requests.utils.quote(INJECTION))
check("search for the injection string returns 0 posts, not all posts",
      r.status_code == 200 and "0 result(s)" in r.text)
r = x.get("/?q=index")
check("a normal search still works", "Indexes are not magic" in r.text)
r = x.get("/tag/" + requests.utils.quote("sql' OR '1'='1"))
check("the injection string as a tag name gives 404", r.status_code == 404)

# ------------------------------------------------------------ use case 2
print("\n== use case 2: an author creates, edits and publishes a post with category and tags")
r = author.post("/write/new", {"title": "My first test post", "category_id": "1",
                               "tags": "sql, brand new tag, testing", "body": "First paragraph.\n\nSecond.",
                               "action": "save"}, token_from="/write/new")
post_id = int(re.search(r"/post/(\d+)", r.url).group(1))
check("the draft is saved", "post saved" in r.text and "draft, not published" in r.text, f"post {post_id}")
check("the post has 3 tags and the new tag was created",
      sql_value("SELECT COUNT(*) FROM post_tag WHERE post_id = %s", (post_id,)) == 3
      and sql_value("SELECT COUNT(*) FROM tag WHERE name = 'brand-new-tag'") == 1)
check("a draft is hidden from other users", Browser().get(f"/post/{post_id}").status_code == 404)
r = author.post(f"/write/{post_id}/edit", {"title": "My first test post (edited)", "category_id": "2",
                                           "tags": "sql, flask", "body": "Edited text.", "action": "publish"},
                token_from=f"/write/{post_id}/edit")
check("the post is edited and published", "post published" in r.text and "Edited text." in r.text)
check("category and tags were replaced in the same transaction",
      sql_value("SELECT category_id FROM post WHERE post_id = %s", (post_id,)) == 2
      and sql_value("SELECT COUNT(*) FROM post_tag WHERE post_id = %s", (post_id,)) == 2)
check("the published post is visible to everybody", Browser().get(f"/post/{post_id}").status_code == 200)
r = author.post("/write/new", {"title": "My first test post (edited)", "category_id": "1", "tags": "",
                               "body": "Same title again.", "action": "save"}, token_from="/write/new")
check("a second post with the same title by the same author is refused (UNIQUE)",
      "already have a post with this title" in r.text)
check("a reader can not open the writing page", reader.get("/write/new").status_code == 403)

# ------------------------------------------------------------ use case 3
print("\n== use case 3: a reader comments on a post and replies to a comment")
r = reader.post(f"/post/{post_id}/comment", {"body": "Nice first post."}, token_from=f"/post/{post_id}")
check("the comment is added with number 1", "comment #1 added" in r.text)
r = author.post(f"/post/{post_id}/comment", {"body": "Thank you.", "parent_no": "1"},
                token_from=f"/post/{post_id}")
check("the reply is added with number 2", "comment #2 added" in r.text and "reply to #1" in r.text)
r = reader.post(f"/post/{post_id}/comment", {"body": "You are welcome.", "parent_no": "2"},
                token_from=f"/post/{post_id}")
check("a reply to a reply works (thread of depth 2)", "comment #3 added" in r.text)
suspended = Browser()
suspended.login("mustafa_eren")
r = suspended.post("/post/2/comment", {"body": "I am suspended."}, token_from="/post/2")
check("TRIGGER: a suspended user can not comment",
      "A suspended user cannot write comments." in r.text)
r = reader.post("/post/2/comment", {"body": "reply to nothing", "parent_no": "9999"}, token_from="/post/2")
check("a reply to a comment that does not exist is refused", "does not exist any more" in r.text)

# ------------------------------------------------------------ use case 4
print("\n== use case 4: follow an author and see the feed")
author_id = sql_value("SELECT user_id FROM user_account WHERE username = 'test_author'")
check("the new post is not in the reader's feed yet",
      "My first test post (edited)" not in reader.get("/feed").text)
r = reader.post(f"/author/{author_id}/follow", token_from=f"/author/{author_id}")
check("the reader follows the author", "you now follow this author" in r.text)
check("the follow date is stored (relationship attribute)",
      sql_value("SELECT followed_at IS NOT NULL FROM follows WHERE follower_id = 29 AND author_id = %s",
                (author_id,)) == 1)
check("the post now appears in the feed", "My first test post (edited)" in reader.get("/feed").text)
r = author.post(f"/author/{author_id}/follow", token_from=f"/author/{author_id}")
check("an author can not follow himself", "can not follow yourself" in r.text)
r = reader.post("/author/29/follow", token_from="/author/5")
check("a reader can not be followed (foreign key to author)", r.status_code == 404)

# ------------------------------------------------------------ use case 5
print("\n== use case 5: like, bookmark, most liked posts, author statistics")
r = reader.post(f"/post/{post_id}/like", token_from=f"/post/{post_id}")
check("the reader likes the post", "liked · 1" in r.text)
r = reader.post(f"/post/{post_id}/bookmark", token_from=f"/post/{post_id}")
check("the reader bookmarks the post", "My first test post (edited)" in reader.get("/bookmarks").text)
r = reader.post(f"/post/{post_id}/like", token_from=f"/post/{post_id}")
check("a second click removes the like", "like · 0" in r.text)
reader.post(f"/post/{post_id}/like", token_from=f"/post/{post_id}")
top = Browser().get("/top").text
check("the most liked page lists the top post", "Surviving finals week" in top or "Self-hosting" in top)
stats_page = Browser().get(f"/author/{author_id}").text
check("the author page shows the statistics (1 post, 1 follower, 1 like, 3 comments)",
      all(f"<strong>{n}</strong>{label}" in stats_page
          for n, label in ((1, "posts"), (1, "followers"), (1, "likes"), (3, "comments"))))
check("the authors page reads the view v_author_stats", "Ayşe Yılmaz" in Browser().get("/authors").text)

# ------------------------------------------------------------ use case 6
print("\n== use case 6: moderation with audit log, and the transaction")
audit_before = sql_value("SELECT COUNT(*) FROM audit_log")
r = admin.post("/admin/users/60/status", {"status": "suspended", "reason": "e2e test suspension"},
               token_from="/admin/users")
check("the administrator suspends a user", "status changed" in r.text
      and sql_value("SELECT status FROM user_account WHERE user_id = 60") == "suspended")
check("TRIGGER: the suspension is in the audit log with administrator and reason",
      sql_value("SELECT COUNT(*) FROM audit_log WHERE action = 'SUSPEND_USER' AND target_user_id = 60 "
                "AND admin_id = 1 AND reason = 'e2e test suspension'") == 1)
r = admin.post("/admin/users/1/status", {"status": "suspended", "reason": "try to suspend an admin"},
               token_from="/admin/users")
check("an administrator can not be suspended (CHECK)", "can not be suspended" in r.text)

r = admin.post(f"/admin/post/{post_id}/comment/2/remove", {"reason": "e2e test: remove a reply thread"},
               token_from=f"/admin/post/{post_id}/comment/2/remove")
check("removing comment 2 also removes its reply (comment 3)",
      "together with 1 reply" in r.text
      and sql_value("SELECT COUNT(*) FROM post_comment WHERE post_id = %s", (post_id,)) == 1)
check("TRIGGER: both removed comments are in the audit log",
      sql_value("SELECT COUNT(*) FROM audit_log WHERE action = 'REMOVE_COMMENT' AND post_id = %s",
                (post_id,)) == 2)

# the transaction, on a sample post with many comments
target = 6
comments_before = sql_value("SELECT COUNT(*) FROM post_comment WHERE post_id = %s", (target,))
likes_before = sql_value("SELECT COUNT(*) FROM post_like WHERE post_id = %s", (target,))
audit_mid = sql_value("SELECT COUNT(*) FROM audit_log")
r = admin.post(f"/admin/post/{target}/remove", {"reason": "e2e test: forced failure", "simulate_failure": "1"},
               token_from=f"/admin/post/{target}/remove")
check("TRANSACTION, failure: the application reports ROLLBACK", "ROLLBACK" in r.text)
check("TRANSACTION, failure: the post, its comments and likes are all still there",
      sql_value("SELECT COUNT(*) FROM post WHERE post_id = %s", (target,)) == 1
      and sql_value("SELECT COUNT(*) FROM post_comment WHERE post_id = %s", (target,)) == comments_before
      and sql_value("SELECT COUNT(*) FROM post_like WHERE post_id = %s", (target,)) == likes_before,
      f"{comments_before} comments, {likes_before} likes")
check("TRANSACTION, failure: no audit row was written",
      sql_value("SELECT COUNT(*) FROM audit_log") == audit_mid)
r = admin.post(f"/admin/post/{target}/remove", {"reason": "abc"},
               token_from=f"/admin/post/{target}/remove")
check("TRANSACTION, real database error (reason too short, CHECK): rolled back as well",
      "ROLLBACK" in r.text
      and sql_value("SELECT COUNT(*) FROM post_comment WHERE post_id = %s", (target,)) == comments_before)
r = admin.post(f"/admin/post/{target}/remove", {"reason": "e2e test: real removal"},
               token_from=f"/admin/post/{target}/remove")
check("TRANSACTION, success: the application reports COMMIT", "COMMIT" in r.text)
check("TRANSACTION, success: post, comments, likes, bookmarks and tags are gone",
      sql_value("SELECT (SELECT COUNT(*) FROM post WHERE post_id = %s) "
                "+ (SELECT COUNT(*) FROM post_comment WHERE post_id = %s) "
                "+ (SELECT COUNT(*) FROM post_like WHERE post_id = %s) "
                "+ (SELECT COUNT(*) FROM bookmark WHERE post_id = %s) "
                "+ (SELECT COUNT(*) FROM post_tag WHERE post_id = %s)", (target,) * 5) == 0)
check("TRIGGER: one audit row per removed comment plus one for the post",
      sql_value("SELECT COUNT(*) FROM audit_log") == audit_mid + comments_before + 1,
      f"{comments_before} + 1 rows")
check("the removed post now gives 404", Browser().get(f"/post/{target}").status_code == 404)
check("a reader can not call the remove page", reader.get("/admin/post/1/remove").status_code == 403)
audit_page = admin.get("/admin/audit").text
check("the audit log page shows the actions", "e2e test: real removal" in audit_page)

r = admin.post("/admin/users/new-admin", {"username": "test_admin", "display_name": "Test Admin",
                                          "email": "test.admin@example.com", "staff_title": "Moderator",
                                          "password": "secret-pass-3"}, token_from="/admin/users/new-admin")
new_admin = Browser()
new_admin.login("test_admin", "secret-pass-3")
check("an administrator creates another administrator, who can log in",
      "moderation" in new_admin.get("/").text)

# -------------------------------------------------- least privilege
print("\n== the application user is limited")
for name, statement in (
        ("INSERT into audit_log", "INSERT INTO audit_log (action, target_user_id, reason, db_user) "
                                  "VALUES ('SUSPEND_USER', 1, 'forged row', 'x')"),
        ("DELETE from audit_log", "DELETE FROM audit_log"),
        ("UPDATE of password_hash", "UPDATE user_account SET password_hash = 'x' WHERE user_id = 1"),
        ("direct INSERT into post_comment", "INSERT INTO post_comment (post_id, comment_no, user_id, body) "
                                            "VALUES (1, 999, 29, 'x')"),
        ("DROP TABLE", "DROP TABLE post_tag")):
    try:
        sql_value(statement)
        check(f"blog_app is denied: {name}", False, "the statement was accepted")
    except mysql.connector.Error as err:
        check(f"blog_app is denied: {name}", err.errno in (1142, 1143), f"error {err.errno}")

print(f"\n{sum(results)} of {len(results)} checks passed")
sys.exit(0 if all(results) else 1)
