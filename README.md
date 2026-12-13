# defter: a blogging platform (SE 2230 term project)

SE 2230 Database Systems, 2026–2027 Fall. Project 9.1 of Silberschatz, Chapter 9
(a subset of an interactive site: a blog).

**Group members:** Doğukan Mete Ürker, 24070006082, Section 2.
I work alone, with the instructor's written approval.

**Live demo:** https://defter.dogukanurker.com (the accounts are listed under "Demo accounts" below;
every sample account has the password `demo1234`).

**MySQL version:** built and tested on MySQL 8.0.46. The scripts were also run on MySQL 8.4.13.
They need 8.0.16 or later (CHECK constraints, roles, window functions, recursive CTEs).

**Application:** Python 3.10 or later, Flask 3, mysql-connector-python.

## The six core use cases

1. A user registers and logs in as a reader, author or administrator.
2. An author creates, edits and publishes posts, assigning a category and multiple tags.
3. A reader comments on a post and replies to other comments.
4. A user follows authors and sees a feed of posts from the authors they follow.
5. A user likes and bookmarks posts, and views the most liked posts and author statistics.
6. An administrator moderates content by removing posts or comments and suspending users, with every action recorded in an audit log.

## Folders

```
README.md
docker-compose.yml         optional: MySQL 8 with the database already built, and the application, in containers
docs/
  report.pdf               final report (12 pages)
  er_diagram.png           ER diagram in the Visual Paradigm look (UML class diagram notation)
  er_diagram.html          the same diagram as a page; its model is inside the file
  er_diagram_book_notation.png   the same model in the E-R notation of the course book (.svg: vector)
  phase1_proposal_er.pdf   Phase 1: proposal and ER diagram
  phase2_schema_normalization.pdf   Phase 2: schema, normalization, DDL, sample data
  phase3_sql_layer.pdf     Phase 3: queries, relational algebra, objects, roles
  ai_usage.md              where and how AI tools were used
  src/                     Markdown sources of the PDFs, er_model.json (diagram A) and er_diagram.py (diagram B)
  evidence/                captured mysql output and screenshots used in the PDFs
sql/
  01_schema.sql            CREATE DATABASE, CREATE TABLE with all constraints
  02_data.sql              sample data (comments are generated with a recursive CTE)
  03_queries.sql           15 queries, numbered, with relational algebra for 3
  04_objects.sql           function, 3 views, procedure, 7 triggers
  05_roles.sql             2 roles, 2 users, GRANT
  06_normalization_case_study.sql   Phase 2 case study, uses its own database
  07_index_bonus.sql       bonus: EXPLAIN before and after an index
app/                       Flask application (Dockerfile inside)
tests/
  role_test_analyst.sql    run logged in as blog_analyst
  role_test_app.sql        run logged in as blog_app
  e2e_test.py              end-to-end test of the six use cases (61 checks)
tools/
  build_docs.py            builds the PDFs from docs/src
  vp_diagram/              draws er_diagram.png: my vp-class-diagram skill with three additions
```

## 1. Build the database from scratch

Run the five scripts **in order** as root (or another administrator) on a clean MySQL 8 server.
`01_schema.sql` drops and re-creates the database `se2230_blog`, so the scripts can be run again
at any time to get a clean database.

From a terminal, inside this folder:

```
mysql -u root -p --default-character-set=utf8mb4 < sql/01_schema.sql
mysql -u root -p --default-character-set=utf8mb4 < sql/02_data.sql
mysql -u root -p --default-character-set=utf8mb4 --table < sql/03_queries.sql
mysql -u root -p --default-character-set=utf8mb4 < sql/04_objects.sql
mysql -u root -p --default-character-set=utf8mb4 < sql/05_roles.sql
```

In MySQL Workbench: open each file with File > Open SQL Script and run it with the lightning
button (Execute All), in the same order.

`03_queries.sql` only reads. The two extra scripts are independent and optional:

```
mysql -u root -p --table < sql/06_normalization_case_study.sql   (creates the database se2230_normalization)
mysql -u root -p --table < sql/07_index_bonus.sql                (adds one index to post_like)
```

**With Docker instead** (no local MySQL and no Python needed): `docker compose up -d --build`
starts MySQL 8.0 on port 3306, runs the scripts 01 to 05 by itself, and starts the web application
on http://127.0.0.1:8000 (it waits until the database is ready). `docker compose down` followed by
`docker compose up -d` gives a freshly built database again in about half a minute. The root
password of that container is `root-demo-only`. The ports are published on 127.0.0.1 only; the
top of `docker-compose.yml` lists the settings (`BIND_ADDR`, `APP_PORT`, ...) for running it on a
server. The live demo is exactly these two containers on my home server. The web application is published
at https://defter.dogukanurker.com through a Cloudflare Tunnel, so the server has no open port.
MySQL is not public; I reach it over Tailscale, a private network.

What the scripts create: 13 tables, 3 views, 1 procedure, 1 function, 7 triggers, 2 roles and
2 users. Row counts after `02_data.sql`: user_account 60, reader 32, author 24, administrator 4,
category 20, tag 30, post 36, post_tag 78, post_comment 420, follows 205, post_like 599,
bookmark 157, audit_log 24.

## 2. Run the application

```
cd app
python -m venv .venv
source .venv/bin/activate            (Windows: .venv\Scripts\activate)
pip install -r requirements.txt
cp .env.example .env                 (Windows: copy .env.example .env)
```

Edit `app/.env`: set `DB_PASSWORD=BlogApp#2026` (the password of the limited user `blog_app`
from `sql/05_roles.sql`) and set `SECRET_KEY` to any long random text. Then:

```
flask run
```

and open http://127.0.0.1:5000 (on macOS port 5000 can be taken by AirPlay; then use
`flask run --port 5001`). The application connects as `blog_app`, never as root, and reads
the password only from `app/.env` or the environment.

### Demo accounts

Every sample account has the password `demo1234`.

| Username | Kind | Good for |
|---|---|---|
| `dogukan` | administrator | moderation, the transaction, the audit log |
| `ayse_yilmaz` | author | writing and publishing posts (5 published posts, 1 draft) |
| `ece_turan` | reader | comments, replies, follows, feed, likes, bookmarks |
| `mustafa_eren` | reader, suspended | the trigger that stops suspended users from commenting |

### What to look at

| Use case | Where |
|---|---|
| 1 | *register*, *log in*; a new administrator is created under *moderation > users* |
| 2 | *write* (as an author): new post, category, tags, save draft, publish, edit |
| 3 | any post: *comment*, and *reply* under a comment |
| 4 | an author page: *follow*; then *feed* |
| 5 | a post: *like*, *bookmark*; *most liked*; *authors* |
| 6 | as an administrator: *remove post* on a post, *remove* under a comment, *moderation > users*, *moderation > audit log* |
| transaction | *remove post*: once with the box "simulate a failure" (ROLLBACK), once without (COMMIT) |
| injection test | log in with `' OR '1'='1` as username and password; search for `' OR '1'='1` |

## 3. Tests

Role tests, logged in as each limited user (`--force` shows the denied statements too):

```
mysql -u blog_analyst -p --force --table -v < tests/role_test_analyst.sql      (password: Analyst#2026)
mysql -u blog_app     -p --force --table -v < tests/role_test_app.sql          (password: BlogApp#2026)
```

End-to-end test of the six use cases, the injection test, the transaction (rollback and commit)
and the privileges of the application user. It needs a freshly built database and the running
application, and it changes data, so rebuild the database afterwards:

```
pip install requests
python tests/e2e_test.py                      (or: python tests/e2e_test.py http://127.0.0.1:5000)
```

## 4. Rebuild the documents (optional)

```
pip install markdown pygments
python tools/vp_diagram/build.py docs/src/er_model.json docs/er_diagram.html
python docs/src/er_diagram.py docs/er_diagram_book_notation.svg
python tools/build_docs.py
```

The first command draws `docs/er_diagram.png` in the Visual Paradigm look. It is my own skill
[vp-class-diagram](https://github.com/DogukanUrker/vp-class-diagram) (the same renderer and screenshot
script), with three additions that a data model needs: names on the lines, a box tied to a line for
the attributes of a relationship, and a line from a box to itself. The second command draws the
book-notation diagram as SVG; its PNG is a screenshot of that SVG:

```
chrome --headless --hide-scrollbars --force-device-scale-factor=2 --window-size=2000,1350 \
  --screenshot=docs/er_diagram_book_notation.png docs/er_diagram_book_notation.svg
```

All three need Chrome or Chromium (for `build_docs.py` set `CHROME=/path/to/chrome` if it is not found).

## Notes

- The passwords in `sql/05_roles.sql` and the demo password are for the course demo only.
- AI tools were used in this project. `docs/ai_usage.md` and section 7 of the report say where and how.
