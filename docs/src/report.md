<style>
body { font-size: 9.3pt; line-height: 1.36; }
h2 { margin-top: 10pt; font-size: 12.5pt; }
h3 { margin-top: 7pt; font-size: 10.2pt; }
table { font-size: 8.2pt; margin-bottom: 6pt; }
td, th { padding: 1.8pt 5pt 1.8pt 0; }
p { margin-bottom: 4.5pt; }
ul, ol { margin-bottom: 4.5pt; }
li { margin-bottom: 0.5pt; }
.code pre, pre { font-size: 7pt; margin-bottom: 5pt; padding: 4pt 6pt; }
figure { margin: 3pt 0 5pt; }
figcaption { font-size: 7.8pt; }
.ra { font-size: 9pt; line-height: 1.5; margin-bottom: 4pt; }
</style>

# defter: a blogging platform on MySQL 8 and Flask

<div class="meta" markdown="1">
SE 2230 Database Systems · 2026–2027 Fall · Term project, final report · Project 9.1 of Silberschatz, Chapter 9<br>
Doğukan Mete Ürker · 24070006082 · Section 2 · I worked alone, with the instructor's written approval
</div>

## 1. Project and requirements

*defter* is a small blogging platform. Authors write posts, readers comment on them, everybody can
follow authors and like or bookmark posts, and administrators moderate the content. The six core
use cases, approved by the instructor:

1. A user registers and logs in as a reader, author or administrator.
2. An author creates, edits and publishes posts, assigning a category and multiple tags.
3. A reader comments on a post and replies to other comments.
4. A user follows authors and sees a feed of posts from the authors they follow.
5. A user likes and bookmarks posts, and views the most liked posts and author statistics.
6. An administrator moderates content by removing posts or comments and suspending users, with every action recorded in an audit log.

**Requirements.** (R1) Every user has a unique username and e-mail address and is exactly one of
reader, author or administrator. (R2) Readers store a favourite category and a digest preference,
authors a bio and a website, administrators a staff title and an appointment date. (R3) A post has
exactly one author and one category and is a draft until it is published. (R4) Posts and tags are
many-to-many. (R5) A comment belongs to one post, is written by one user and is numbered inside its
post. (R6) A comment can be a reply to an earlier comment of the same post; replies can be nested.
(R7) Users follow authors, many-to-many, and the follow date is stored; nobody follows themselves.
(R8) The feed shows the published posts of the followed authors. (R9) A user can like and bookmark
a post once; the system shows the most liked posts and statistics per author. (R10) An administrator
removes posts with their comments, removes comments with their replies, and suspends or reactivates
users, always with a reason. (R11) Every moderation action is written to an audit log that the
application can not change. (R12) A suspended user can read but not write; an administrator can not
be suspended.

**Deliverables.** `sql/01`–`05` rebuild the whole database on a clean MySQL 8 server
(tested on 8.0.46 and 8.4), `sql/06` is the normalization case study, `sql/07` the index bonus,
`app/` the Flask application, `tests/` the role tests and an end-to-end test of all six use cases
(61 checks). Every output and screenshot in this report was produced by running these files.

## 2. ER diagram and assumptions

The model has 9 entity sets and 12 relationship sets. It is drawn twice on the next two pages:
diagram A in the Visual Paradigm look (UML class diagram notation), diagram B in the E-R notation of
the course book. **comment** is the weak entity set: its discriminator comment_no is unique only
inside one post, and *has* is its identifying relationship. **user** is specialized into reader,
author and administrator; the specialization is disjoint and total. **tagged** (post–tag) and
**follows** (user–author) are the two required many-to-many relationships; *follows* carries the
relationship attribute **followed_at** (likes and bookmarks are many-to-many with an attribute too).
Cardinality and participation of every relationship are shown by the numbers at the line ends in
diagram A (explained next to it) and by arrows and double lines in diagram B.

**Assumptions (rules the diagram can not show).** (1) The kind of a user is chosen at registration
and never changes; administrators are created by another administrator. (2) Users are never deleted,
only suspended. (3) A reply belongs to the same post as its parent and is newer than it. (4) Only
published posts can be commented on, liked or bookmarked; a draft is visible to its author and to
administrators. (5) Nobody follows themselves and only authors can be followed. (6) An author can
not have two posts with the same title. (7) Removing a post removes its comments, likes, bookmarks
and tag links; removing a comment removes its replies. (8) post_id and comment_no in audit_log are
plain attributes, because the post or comment they name is deleted. (9) *performed_by* is partial
for audit_log: a change made directly in the database has no administrator, and the log stores the
database account. (10) Comments can not be edited. Passwords are stored only as salted hashes.

<div class="wide" markdown="1">
<p class="figtitle">Diagram A: the ER model in the Visual Paradigm look (UML class diagram notation)</p>
<div class="figrow" markdown="1">
<img class="tall" src="er_diagram.png" alt="ER diagram, Visual Paradigm look">
<div class="legend" markdown="1">

**How to read diagram A**

- **Box:** an entity set. The underlined attribute is the primary key. The dashed underline is the discriminator of the weak entity.
- **Line:** a relationship set, with its name.
- **Numbers at the ends:** how many entities of that end belong to one entity of the other end. `1` exactly one, `0..1` at most one, `0..*` any number. They give cardinality and participation together. On *writes*: `1` at author means every post has exactly one author (total participation of post); `0..*` at post means an author has any number of posts (partial).
- **Black diamond (composition):** a comment exists only inside its post and is identified by it. This is the weak entity with its identifying relationship *has*.
- **Hollow triangles:** the specialization of user. {disjoint, complete} means disjoint and total.
- **Box on a dashed line:** the attributes of that relationship: followed_at on *follows*, liked_at on *likes*, saved_at on *bookmarks*.

</div>
</div>
</div>

<div class="wide" markdown="1">
<p class="figtitle">Diagram B: the same model in the E-R notation of the course book</p>
<img class="tall" src="er_diagram_book_notation.png" alt="ER diagram, book notation">
</div>

## 3. Relational schema

Primary keys are underlined; → marks a foreign key. `user` and `comment` are keywords in MySQL, so
those two tables are called `user_account` and `post_comment`.

<div class="small" markdown="1">

- **user_account** (<u>user_id</u>, username, email, password_hash, display_name, role, status, created_at)
- **reader** (<u>user_id</u> → user_account, favorite_category_id → category, weekly_digest) · **author** (<u>user_id</u> → user_account, bio, website_url) · **administrator** (<u>user_id</u> → user_account, staff_title, appointed_on)
- **category** (<u>category_id</u>, name, description) · **tag** (<u>tag_id</u>, name)
- **post** (<u>post_id</u>, author_id → author, category_id → category, title, body, status, created_at, updated_at, published_at)
- **post_tag** (<u>post_id</u> → post, <u>tag_id</u> → tag)
- **post_comment** (<u>post_id</u> → post, <u>comment_no</u>, user_id → user_account, parent_comment_no, body, created_at), with (post_id, parent_comment_no) → post_comment
- **follows** (<u>follower_id</u> → user_account, <u>author_id</u> → author, followed_at)
- **post_like** (<u>user_id</u> → user_account, <u>post_id</u> → post, liked_at) · **bookmark** (<u>user_id</u> → user_account, <u>post_id</u> → post, saved_at)
- **audit_log** (<u>log_id</u>, logged_at, admin_id → administrator, action, target_user_id → user_account, post_id, comment_no, reason, snapshot, db_user)

</div>

| ER element | How it was mapped |
|---|---|
| Specialization | A type attribute `role` in `user_account` and one table per subclass whose primary key is also the foreign key. Triggers accept a subclass row only when the role fits (disjoint). The user row and the subclass row are inserted in one transaction (total). |
| Weak entity comment | Primary key (post_id, comment_no). A reply points to its parent with the composite foreign key (post_id, parent_comment_no), so a reply can only belong to the same post as its parent. |
| Many-to-many | `post_tag`, `follows`, `post_like`, `bookmark`: the key is the pair of foreign keys; followed_at, liked_at and saved_at are the relationship attributes. |
| One-to-many | A foreign key on the "many" side, NOT NULL when participation is total (post.author_id, post.category_id, post_comment.user_id, audit_log.target_user_id). |

**Constraints:** 13 primary keys, 19 foreign keys, 5 UNIQUE constraints (username, email, category
name, tag name, and author + title of a post), 14 CHECK constraints (for example: a draft has no
publication date and a published post has one; nobody follows themselves; parent_comment_no <
comment_no; an administrator is never suspended; an audit reason has at least 5 characters), ENUM
columns for role, status and action, and NOT NULL on every column that is not optional.
**No foreign key uses ON DELETE CASCADE.** MySQL does not fire triggers for rows deleted by a
cascade, so a cascade would bypass the audit log; removal is an explicit transaction instead (section 6).

**All 13 tables are in BCNF.** In every table the only non-trivial dependencies have a candidate key
on the left: the surrogate key, and where they exist the natural keys username, email, category
name, tag name and (author_id, title). The relationship tables have their whole key on the left.
Places where a violation could hide were checked: status of a post does not determine published_at;
in `audit_log` the kind of target is not stored next to action (that would add action → target_type).

## 4. Normalization case study

**Flat table.** `blog_sheet` is the blog as one spreadsheet with one row per comment:
10 attributes, 24 rows (6 posts × 4 comments). Short names: P post_id, T post_title,
A author_username, E author_email, C category_name, D category_desc, N comment_no,
U commenter_username, X comment_text, O commented_on. The e-mail address of one author is stored
12 times (update anomaly), a post without comments can not be stored because N is part of the key
(insertion anomaly), and deleting the last comment of a post loses the post (deletion anomaly).

<div class="cols" markdown="1">
<div markdown="1">

| | Functional dependency | Closure of the left side | Superkey? | BCNF |
|---|---|---|---|---|
| F1 | P → T, A, C | {P}⁺ = {P, T, A, C, E, D} | no | violated |
| F2 | A → E | {A}⁺ = {A, E} | no | violated |
| F3 | E → A | {E}⁺ = {E, A} | no | violated |
| F4 | C → D | {C}⁺ = {C, D} | no | violated |
| F5 | P, N → U, X, O | {P, N}⁺ = all 10 attributes | yes | holds |

</div>
</div>

**Candidate key.** {P, N}⁺ = {P, N} → F1 adds T, A, C → F2 adds E → F4 adds D → F5 adds U, X, O,
which is every attribute, so {P, N} is a superkey. Neither {P}⁺ nor {N}⁺ = {N} is the whole table,
so it is minimal. P and N are on no right-hand side, so every key must contain both:
**{P, N} is the only candidate key.** F1 is also a partial dependency, so the table is not even in 2NF.

**Decomposition.** Each step takes a violating dependency X → Y and splits into (X ∪ Y) and (table − Y):

| Step | On | New table (BCNF) | Rest | Lossless because |
|---|---|---|---|---|
| 1 | F2: A → E | R1 `sheet_author` (<u>A</u>, E); E is a key too | (P, T, A, C, D, N, U, X, O) | common attribute A is a key of R1 |
| 2 | F4: C → D | R2 `sheet_category` (<u>C</u>, D) | (P, T, A, C, N, U, X, O) | common attribute C is a key of R2 |
| 3 | F1: P → T, A, C | R3 `sheet_post` (<u>P</u>, T, A, C) | R4 `sheet_comment` (<u>P, N</u>, U, X, O) | common attribute P is a key of R3 |

A split into S1 and S2 is lossless when S1 ∩ S2 → S1 or S1 ∩ S2 → S2. That holds in all three steps,
so R1 ⋈ R2 ⋈ R3 ⋈ R4 = R. The split also preserves all five dependencies (F2, F3 in R1, F4 in R2,
F1 in R3, F5 in R4). `sql/06_normalization_case_study.sql` loads the four tables with
`INSERT … SELECT DISTINCT`, joins them back in the view `rejoined` and compares in both directions:

{{shot evidence/shot_normalization_full.png Output of the case study script: no dependency is violated by the 24 rows; they become 3 + 3 + 6 + 24 rows; the join gives back the same 24 rows, none lost and none invented.}}

The real schema is this decomposition with surrogate keys: R1 → `user_account`, R2 → `category`,
R3 → `post`, R4 → `post_comment`.

## 5. SQL objects

### 5.1 The 15 queries (`sql/03_queries.sql`)

| Q | Kind | Question |
|---|---|---|
| 1 | join, 3 tables | Which posts are published, who wrote them and in which category? |
| 2 | join, 4 tables | What is in the feed of ece_turan (posts of the authors she follows)? |
| 3 | join through post_tag | Which published posts carry the tag 'sql', and who wrote them? |
| 4 | outer join | How many published posts does every author have, including authors with none? |
| 5 | outer join, IS NULL | Which published posts have no comments yet? |
| 6 | GROUP BY, HAVING | Which categories have at least 3 published posts? |
| 7 | GROUP BY, HAVING | Which are the most liked posts (25 likes or more)? |
| 8 | nested subqueries | Which users bookmarked at least one post of the category 'Databases'? |
| 9 | correlated subquery | What is the latest published post of each author? |
| 10 | NOT EXISTS (division) | Which users liked every published post of ayse_yilmaz? |
| 11 | UNION | Who is the audience of post 34: users who liked it or commented on it? |
| 12 | WITH RECURSIVE | The comment thread of post 2, replies under their parent, with depth |
| 13 | WITH + RANK() | The ten authors with the most likes, with their rank |
| 14 | aggregation by month | How many posts were published each month, and by how many authors? |
| 15 | join + conditional sum | How many moderation actions of each kind did every administrator take? |

**Relational algebra** for three of them:

<div class="ra">
Q3: π<sub>post_id, title, display_name</sub> ( σ<sub>name = 'sql'</sub>(tag) ⋈ post_tag ⋈ σ<sub>status = 'published'</sub>(post) ⋈<sub>author_id = user_id</sub> user_account )<br>
Q10: A ← π<sub>post_id</sub> ( σ<sub>status = 'published'</sub>(post) ⋈<sub>author_id = user_id</sub> σ<sub>username = 'ayse_yilmaz'</sub>(user_account) ), &nbsp; L ← π<sub>user_id, post_id</sub>(post_like)<br>
&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;Result ← L ÷ A &nbsp;=&nbsp; π<sub>user_id</sub>(L) − π<sub>user_id</sub> ( (π<sub>user_id</sub>(L) × A) − L )<br>
Q11: π<sub>user_id</sub> ( σ<sub>post_id = 34</sub>(post_like) ) ∪ π<sub>user_id</sub> ( σ<sub>post_id = 34</sub>(post_comment) )
</div>

In Q3 the last join is a theta join on purpose: post and user_account share the column names
status and created_at, so a natural join would wrongly compare them. Results of Q10 and Q12:

{{shot evidence/shot_q10.png Q10: two users liked all five published posts of Ayşe.}}

{{shot evidence/shot_q12.png Q12: the thread of post 2 from the recursive CTE (first rows).}}

### 5.2 Views

**v_user_public** hides email and password_hash. **v_post_overview** has one row per published post
with author, category, like and comment counters. **v_author_stats** has the statistics of use case 5.

{{shot evidence/shot_view_user_public.png v_user_public: no e-mail address and no password hash.}}

{{shot evidence/shot_view_post_overview.png v_post_overview: the front page, the feed and the most liked page of the application read this view.}}

{{shot evidence/shot_view_author_stats.png v_author_stats: total_likes comes from the function fn_author_total_likes.}}

### 5.3 Stored procedure and function

**sp_add_comment (p_post_id, p_user_id, p_parent_no, p_body, OUT p_comment_no)** adds a comment or
reply and gives it the next number inside its post, the discriminator of the weak entity. It locks
the post row first (SELECT … FOR UPDATE), so two simultaneous comments get different numbers, and it
rolls back on any error. **fn_author_total_likes (p_author_id)** returns the likes on the published
posts of an author.

{{shot evidence/shot_procedure.png The procedure: a comment on post 27 gets number 1, the reply to it gets number 2.}}

{{shot evidence/shot_function.png The function.}}

### 5.4 Triggers

**Business rule (trg_comment_before_insert):** a suspended user can not comment, and comments are
allowed only on published posts. A CHECK can not express this, because it needs rows of two other
tables. Three more small triggers keep the specialization disjoint.
**Audit log (trg_post_after_delete, trg_comment_after_delete, trg_user_after_update):** every
removal and every change of a user's status writes a row. The application passes the acting
administrator and the reason with `SET @app_user_id = …, @app_reason = …` in the same connection;
the trigger also stores the MySQL account. admin_id is a foreign key to `administrator`, so an id
that is not an administrator makes the whole action fail.

{{shot evidence/shot_trigger_rule.png The rule trigger stops a suspended user, and a comment on a draft.}}

{{shot evidence/shot_trigger_audit_short.png Two removed comments, a suspension and a reactivation, as written by the audit triggers.}}

### 5.5 Roles

**role_blog_app** (user `blog_app`, used by the application) can read the content, write posts,
likes, bookmarks, follows and tags, and delete comments. It can create comments only through the
procedure, update only the columns display_name and status of an account, and only read the audit
log. **role_blog_analyst** (user `blog_analyst`) can only SELECT from the three views.
Both were tested by logging in as each user (`tests/role_test_*.sql`):

{{shot evidence/shot_role_short_analyst.png Logged in as blog_analyst: the view works, the base tables are denied.}}

{{shot evidence/shot_role_short_app.png Logged in as blog_app: the audit log can be read but not changed, password hashes can not be changed, comments can not be inserted directly.}}

### 5.6 Bonus: index on the 200+ row table

`post_like` has 599 rows. The query "likes per post since 10 November" filters on liked_at, which had
no index. `CREATE INDEX idx_like_liked_at ON post_like (liked_at, post_id)` changes the plan from a
scan of the whole index fk_like_post (type index, 599 rows, 33% pass the filter) to a range scan on
the new covering index (type range, 87 rows, Using index). The estimated cost falls from 60.1 to 17.7.

<div class="cols" markdown="1">
<figure><img src="evidence/shot_index_before.png"><figcaption>EXPLAIN before the index.</figcaption></figure>
<figure><img src="evidence/shot_index_after.png"><figcaption>EXPLAIN after the index.</figcaption></figure>
</div>

## 6. Application design and the transaction

The application is plain server-side HTML: Flask with Jinja templates, HTML forms and tables, no
JavaScript. `db.py` opens one MySQL connection per request, `auth.py` has registration, login and
the profile, `posts.py` reading and writing posts, `social.py` comments, likes, bookmarks, follows
and the feed, `stats.py` the most liked posts and author statistics, `admin.py` moderation.

| Function | Kind | Use case | SQL behind it |
|---|---|---|---|
| Front page, search, category and tag pages, feed | read | 2, 4 | SELECT from v_post_overview, joined with follows or post_tag |
| Post page with comment thread; author statistics | read | 3, 5 | recursive CTE on post_comment; v_author_stats |
| Register; write a post; comment; like, bookmark, follow | insert | 1–5 | INSERT (user + subclass in one transaction); CALL sp_add_comment |
| Edit a post, publish, edit the profile, suspend a user | update | 1, 2, 6 | UPDATE post, reader, author, user_account |
| Unlike, unfollow, remove a comment, remove a post | delete | 4, 5, 6 | DELETE; the post removal is the transaction below |

**Limited database user.** The application connects as `blog_app`, never as root. The password is
read from the environment (file `app/.env`, not in the source code and not in the repository).
**Parameterized SQL.** Every statement with user input uses `%s` placeholders and passes the values
separately, for example `cur.execute("SELECT user_id, password_hash FROM user_account WHERE username = %s", (username,))`.
The injection text `' OR '1'='1` is therefore only a strange value:

<div class="cols" markdown="1">
<figure><img src="evidence/app_r_injection_login.png"><figcaption>Login with <code>' OR '1'='1</code> as username and password: refused.</figcaption></figure>
<figure><img src="evidence/app_r_injection_search.png"><figcaption>Search for the same text: 0 results instead of every post.</figcaption></figure>
</div>

**The transaction: removing a post together with its comments.** The foreign keys do not cascade,
so the application deletes the rows itself, in an order that respects them, and all steps form one
transaction (`admin.py`, shortened):

```python
db.begin()                                    # START TRANSACTION
try:
    db.execute("SET @app_user_id = %s, @app_reason = %s", (admin_id, reason))
    db.query_one("SELECT post_id FROM post WHERE post_id = %s FOR UPDATE", (post_id,))   # lock the post
    db.execute("DELETE FROM post_comment WHERE post_id = %s ORDER BY comment_no DESC", (post_id,))
    db.execute("DELETE FROM post_like WHERE post_id = %s", (post_id,))
    db.execute("DELETE FROM bookmark  WHERE post_id = %s", (post_id,))
    db.execute("DELETE FROM post_tag  WHERE post_id = %s", (post_id,))
    if fail_midway:
        raise SimulatedFailure("simulated failure after step 3")      # demo switch
    db.execute("DELETE FROM post WHERE post_id = %s", (post_id,))
    db.commit()                               # COMMIT: everything is stored together
except Exception:
    db.rollback()                             # ROLLBACK: nothing is changed
    raise
```

Comments are deleted newest first (`ORDER BY comment_no DESC`), because InnoDB checks the
self-reference row by row and a reply must go before its parent. Each deleted row fires an audit
trigger inside the same transaction, so after a rollback there are no audit rows for an action that
did not happen. Both outcomes are shown in the application; the failure can be forced with a
checkbox, and a real database error (for example a reason shorter than 5 characters, refused by a
CHECK) takes the same rollback path.

<div class="cols" markdown="1">
<figure><img src="evidence/app_r_tx_rollback.png"><figcaption>ROLLBACK: after the forced failure the post still has its 13 comments, 12 likes, 4 bookmarks and its tag.</figcaption></figure>
<figure><img src="evidence/app_r_tx_commit.png"><figcaption>COMMIT: the post is gone and the audit log has 14 new rows (13 comments + the post).</figcaption></figure>
</div>

## 7. What each member did, and the use of AI tools

I worked alone, so every part is my responsibility. My own decisions were the topic, the six use
cases agreed with the instructor, the mapping of the use cases to the course requirements (the
specialization, the two many-to-many relationships, the weak entity, the audit trigger, the
transaction), the stack (MySQL 8 and Flask), and the rule that everything must actually run on a
clean server before it is handed in.

**AI disclosure.** I used an AI coding assistant (Claude, by Anthropic, through Claude Code) for
most of the implementation work, under these decisions. It wrote the first complete version of the
SQL scripts, the sample data, the Flask application, the test scripts, both drawings of the ER
model (diagram A with my own Visual Paradigm style diagram skill, diagram B with a Python script), and the drafts of the phase documents and of this report. It also ran the scripts on a
clean MySQL 8 server and captured the outputs and screenshots that are shown here. I reviewed the
files, rebuilt the database myself and prepared for the demo with my own notes on every table and
object. The detailed list of where and how AI was used is in `docs/ai_usage.md`.

## 8. Problems met and what I would change

- **Cascades skip triggers.** The usual design for a weak entity is ON DELETE CASCADE. MySQL does not fire triggers for cascaded rows, so comments removed with their post would leave no audit rows. All foreign keys therefore use RESTRICT and removal is an explicit transaction.
- **Deleting a thread in one statement failed.** InnoDB checks the self-referencing foreign key row by row, so a parent could be deleted before its reply. The fix is `ORDER BY comment_no DESC`, which is safe because of the CHECK parent_comment_no < comment_no.
- **Keeping the specialization disjoint.** The first idea was a composite foreign key (user_id, role) with a constant role column in each subclass table. A constant column means ∅ → role, which is not BCNF in the strict sense, so three small triggers are used instead.
- **Who did it?** A trigger does not know the application user. Session variables set in the same connection solved this, and the MySQL account is stored as well.
- **A test that failed for a good reason.** The search test with `' OR '1'='1` found one post, because a sample post about SQL injection contained exactly that text. The query was safe; the sample text was changed so that the demo shows 0 results.
- **What I would change.** Keep removed posts in an archive table so that a removal can be appealed; add a full-text index for the search; let a reader become an author; number comments so that a removed number is never reused; store all times in UTC and show them in the reader's time zone.
