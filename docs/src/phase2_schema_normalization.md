# Phase 2: Relational Schema and Normalization

<div class="meta" markdown="1">
SE 2230 Database Systems · 2026–2027 Fall · Term project<br>
Doğukan Mete Ürker · 24070006082 · Section 2 · working alone with the instructor's written approval<br>
Project 9.1 (Silberschatz, Chapter 9): a blogging platform · MySQL 8.0.46
</div>

**Files that belong to this phase:** `sql/01_schema.sql` (DDL), `sql/02_data.sql` (sample data),
`sql/06_normalization_case_study.sql` (the case study as a runnable script).
All outputs shown in this document were captured from a clean MySQL 8.0.46 server.

## 1. Requirements and ER design (summary of Phase 1)

The platform has six core use cases, approved by the instructor:

1. A user registers and logs in as a reader, author or administrator.
2. An author creates, edits and publishes posts, assigning a category and multiple tags.
3. A reader comments on a post and replies to other comments.
4. A user follows authors and sees a feed of posts from the authors they follow.
5. A user likes and bookmarks posts, and views the most liked posts and author statistics.
6. An administrator moderates content by removing posts or comments and suspending users, with every action recorded in an audit log.

The ER model has 9 entity sets and 12 relationship sets. It is drawn twice on the next two pages: diagram A in the Visual Paradigm look (UML class diagram notation), diagram B in the E-R notation of the course book.
**comment** is the weak entity set (discriminator comment_no, identifying relationship *has*).
**user** is specialized into reader, author and administrator (disjoint, total).
**tagged** and **follows** are the two required many-to-many relationships, and **follows** carries
the relationship attribute followed_at.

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

## 2. Mapping the ER diagram to tables

| ER element | Mapping rule | Result |
|---|---|---|
| Strong entity sets user, post, category, tag, audit_log | one table each, the key becomes the primary key | `user_account`, `post`, `category`, `tag`, `audit_log` |
| Specialization of user (disjoint, total) | one table for the superclass with a type attribute `role`, and one table per subclass whose primary key is also a foreign key to the superclass | `user_account.role`, `reader`, `author`, `administrator` |
| Weak entity set comment | key of the owner + discriminator form the primary key | `post_comment` with primary key (post_id, comment_no) |
| Many-to-many: tagged, follows, likes, bookmarks | one table each; the primary key is the pair of foreign keys; relationship attributes become columns | `post_tag`, `follows` (followed_at), `post_like` (liked_at), `bookmark` (saved_at) |
| One-to-many: writes, filed_in, written_by, prefers, performed_by, concerns | a foreign key on the "many" side; NOT NULL when participation is total | `post.author_id`, `post.category_id`, `post_comment.user_id`, `reader.favorite_category_id`, `audit_log.admin_id`, `audit_log.target_user_id` |
| Recursive relationship reply_to | a nullable column on the reply, as a composite foreign key to the same table | `post_comment (post_id, parent_comment_no)` → `post_comment (post_id, comment_no)` |

Two names differ from the diagram because `user` and `comment` are keywords in MySQL:
the entity set user became the table `user_account`, and comment became `post_comment`.

### 2.1 The relational schema

Primary keys are underlined. FK means foreign key.

<div class="small" markdown="1">

- **user_account** (<u>user_id</u>, username, email, password_hash, display_name, role, status, created_at)
- **reader** (<u>user_id</u>, favorite_category_id, weekly_digest) · FK user_id → user_account, FK favorite_category_id → category
- **author** (<u>user_id</u>, bio, website_url) · FK user_id → user_account
- **administrator** (<u>user_id</u>, staff_title, appointed_on) · FK user_id → user_account
- **category** (<u>category_id</u>, name, description)
- **tag** (<u>tag_id</u>, name)
- **post** (<u>post_id</u>, author_id, category_id, title, body, status, created_at, updated_at, published_at) · FK author_id → author, FK category_id → category
- **post_tag** (<u>post_id, tag_id</u>) · FK post_id → post, FK tag_id → tag
- **post_comment** (<u>post_id, comment_no</u>, user_id, parent_comment_no, body, created_at) · FK post_id → post, FK user_id → user_account, FK (post_id, parent_comment_no) → post_comment
- **follows** (<u>follower_id, author_id</u>, followed_at) · FK follower_id → user_account, FK author_id → author
- **post_like** (<u>user_id, post_id</u>, liked_at) · FK user_id → user_account, FK post_id → post
- **bookmark** (<u>user_id, post_id</u>, saved_at) · FK user_id → user_account, FK post_id → post
- **audit_log** (<u>log_id</u>, logged_at, admin_id, action, target_user_id, post_id, comment_no, reason, snapshot, db_user) · FK admin_id → administrator, FK target_user_id → user_account

</div>

### 2.2 Constraints

| Kind | Where and why |
|---|---|
| PRIMARY KEY | every table (13). Composite keys in the weak entity table and in the four relationship tables. |
| FOREIGN KEY | 19 foreign keys. All of them use the default ON DELETE RESTRICT. No cascade is used on purpose: MySQL does not fire triggers for rows that a cascade deletes, so a cascade would bypass the audit log. A post is removed by an explicit transaction instead (Phase 4). |
| NOT NULL | every column except the optional ones: reader.favorite_category_id, author.website_url, post.published_at, post_comment.parent_comment_no, and admin_id, post_id, comment_no, snapshot in audit_log. |
| UNIQUE | user_account.username, user_account.email, category.name, tag.name, and post (author_id, title). |
| CHECK | 14 checks, for example: username format; a draft has no publication date and a published post has one; nobody follows themselves; a reply is newer than its parent (parent_comment_no < comment_no); an administrator is never suspended; an audit reason has at least 5 characters; the target columns of an audit row fit its action. |
| ENUM | role, status of a user, status of a post, action of an audit row: a fixed list of allowed values. |

Three rules can not be written as a declarative constraint in MySQL, because they need rows of
other tables. They are enforced by triggers in Phase 3: (1) a suspended user can not comment and
comments go only on published posts, (2) a subclass row is accepted only when `user_account.role`
names that subclass, which keeps the specialization disjoint, (3) the audit log.
The specialization is total because the application inserts the user row and the subclass row in
one transaction.

Number of constraints per table, read from `information_schema` (the last row is the total):

{{term evidence/constraints.txt}}

Each kind of constraint was tested with a statement that must fail:

{{term evidence/constraint_tests.txt}}

## 3. Normalization case study

### 3.1 The flat table

Before the database existed, the blog could have been kept in one spreadsheet with one row per
comment. The table `blog_sheet` has 10 attributes and 24 rows (6 posts with 4 comments each).
The first rows, shortened:

<div class="tiny" markdown="1">

| post_id | post_title | author_username | author_email | category_name | category_desc | comment_no | commenter_username | comment_text | commented_on |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Why every table needs a primary key | ayse_yilmaz | ayse.yilmaz@example.com | Databases | Design, SQL, … | 1 | ece_turan | Great post, thank you … | 2026-09-02 |
| 1 | Why every table needs a primary key | ayse_yilmaz | ayse.yilmaz@example.com | Databases | Design, SQL, … | 2 | kaan_yucel | I learned this the hard way. | 2026-09-02 |
| 1 | Why every table needs a primary key | ayse_yilmaz | ayse.yilmaz@example.com | Databases | Design, SQL, … | 3 | can_demir | Agreed. | 2026-09-03 |
| 2 | BCNF explained with a blog schema | ayse_yilmaz | ayse.yilmaz@example.com | Databases | Design, SQL, … | 1 | buse_aydin | Finally someone said it. | 2026-09-09 |
| 3 | Building a small blog with Flask | can_demir | can.demir@example.com | Web Development | Front-end, … | 1 | kaan_yucel | I tried it and it works. | 2026-09-10 |
| … | | | | | | | | | |

</div>

The problems of this table:

- **Redundancy.** The e-mail address of ayse_yilmaz is stored 12 times and the description of the category Databases 12 times.
- **Update anomaly.** If Ayşe changes her e-mail address, 12 rows must be changed. If one is missed, the table contradicts itself.
- **Insertion anomaly.** A post without comments can not be stored, because comment_no is part of the key and can not be NULL. A new category without a post can not be stored either.
- **Deletion anomaly.** If the last comment of a post is deleted, the post, its title and possibly the author's e-mail address are lost with it.

### 3.2 Functional dependencies

Short names: P = post_id, T = post_title, A = author_username, E = author_email, C = category_name,
D = category_desc, N = comment_no, U = commenter_username, X = comment_text, O = commented_on.
So R = (P, T, A, E, C, D, N, U, X, O).

| | Functional dependency | Meaning |
|---|---|---|
| F1 | P → T, A, C | a post has one title, one author and one category |
| F2 | A → E | a user has one e-mail address |
| F3 | E → A | an e-mail address belongs to one user |
| F4 | C → D | a category has one description |
| F5 | P, N → U, X, O | a comment (number N of post P) has one writer, one text and one date |

The script checks that the 24 rows do not contradict these dependencies (0 violations for each, see 3.6).

### 3.3 Attribute closures and candidate keys

- {P}⁺ = {P} → with F1: {P, T, A, C} → with F2: {P, T, A, C, E} → with F4: **{P, T, A, C, E, D}**. N, U, X, O are missing, so P is not a superkey.
- {N}⁺ = **{N}**. Not a superkey.
- {A}⁺ = **{A, E}**, {E}⁺ = **{E, A}**, {C}⁺ = **{C, D}**. Not superkeys.
- {P, N}⁺ = {P, N} → with F1: + {T, A, C} → with F2: + {E} → with F4: + {D} → with F5: + {U, X, O} = **all ten attributes**. {P, N} is a superkey.

{P, N} is minimal, because neither {P} nor {N} alone is a superkey. So **{P, N} is a candidate key**.
It is the only one: P and N do not appear on the right-hand side of any dependency, so no other
attributes can produce them and every key must contain both.

### 3.4 Which dependencies violate BCNF

A table is in BCNF when, for every non-trivial dependency X → Y that holds in it, X is a superkey.

| FD | Left side | Superkey of R? | BCNF |
|---|---|---|---|
| F1: P → T, A, C | {P}⁺ = {P, T, A, C, E, D} | no | **violated** |
| F2: A → E | {A}⁺ = {A, E} | no | **violated** |
| F3: E → A | {E}⁺ = {E, A} | no | **violated** |
| F4: C → D | {C}⁺ = {C, D} | no | **violated** |
| F5: P, N → U, X, O | {P, N}⁺ = R | yes | holds |

R is not even in second normal form: F1 is a partial dependency, because T, A and C depend on P, which is only a part of the key {P, N}.

### 3.5 Decomposition into BCNF

The BCNF algorithm takes a violating dependency X → Y and replaces the table by (X ∪ Y) and (table − Y).

| Step | Violating FD | New table | What is left |
|---|---|---|---|
| 1 | F2: A → E | **R1** (A, E) | R′ = (P, T, A, C, D, N, U, X, O) |
| 2 | F4: C → D | **R2** (C, D) | R″ = (P, T, A, C, N, U, X, O) |
| 3 | F1: P → T, A, C | **R3** (P, T, A, C) | **R4** (P, N, U, X, O) |

The result, with the table names used in the script:

| Table | Attributes | Dependencies that hold in it | Key | BCNF |
|---|---|---|---|---|
| R1 `sheet_author` | (<u>author_username</u>, author_email) | A → E, E → A | A (and also E) | yes: both left sides are keys |
| R2 `sheet_category` | (<u>category_name</u>, category_desc) | C → D | C | yes |
| R3 `sheet_post` | (<u>post_id</u>, post_title, author_username, category_name) | P → T, A, C | P | yes |
| R4 `sheet_comment` | (<u>post_id, comment_no</u>, commenter_username, comment_text, commented_on) | P, N → U, X, O | (P, N) | yes |

**The split is lossless.** A decomposition of a table into two tables S1 and S2 is lossless when the
common attributes S1 ∩ S2 functionally determine all of S1 or all of S2, that is, when they are a
key of one of the two tables.

- Step 1: R1 ∩ R′ = {A}, and A → A, E, which is all of R1. A is a key of R1. Lossless.
- Step 2: R2 ∩ R″ = {C}, and C → C, D, which is all of R2. C is a key of R2. Lossless.
- Step 3: R3 ∩ R4 = {P}, and P → P, T, A, C, which is all of R3. P is a key of R3. Lossless.

Every step is lossless, so the natural join R1 ⋈ R2 ⋈ R3 ⋈ R4 gives back exactly R.

**The split also preserves the dependencies:** F2 and F3 can be checked inside R1, F4 inside R2,
F1 inside R3 and F5 inside R4. No dependency needs a join to be checked.

### 3.6 Loading the tables and checking the join

The decomposed tables are loaded with `INSERT … SELECT DISTINCT`:

```sql
INSERT INTO sheet_author   SELECT DISTINCT author_username, author_email FROM blog_sheet;
INSERT INTO sheet_category SELECT DISTINCT category_name, category_desc FROM blog_sheet;
INSERT INTO sheet_post     SELECT DISTINCT post_id, post_title, author_username, category_name FROM blog_sheet;
INSERT INTO sheet_comment  SELECT DISTINCT post_id, comment_no, commenter_username, comment_text, commented_on
                           FROM blog_sheet;
```

The view `rejoined` joins the four tables back. The check compares it with the flat table in both
directions. Output of the script on MySQL 8.0.46: no dependency is violated by the data, the 24 flat
rows became 3 + 3 + 6 + 24 rows, and the join returns the same 24 rows, with no row lost and no row invented.

{{term evidence/normalization_full.txt}}

The e-mail address of Ayşe is now stored once instead of 12 times, a post can exist without comments,
and deleting a comment can not delete a post.

### 3.7 From the case study to the real schema

The real schema is the same decomposition with surrogate keys: R1 is `user_account` (user_id as key,
username and email both UNIQUE), R2 is `category`, R3 is `post`, and R4 is `post_comment`, where the
commenter is referenced by user_id.

## 4. Every table of the final schema is in BCNF

For each table, the non-trivial functional dependencies that hold are listed. In every one of them the left side is a superkey.

<div class="small" markdown="1">

| Table | Candidate keys | Functional dependencies | BCNF |
|---|---|---|---|
| user_account | user_id; username; email | each of the three keys → all other columns | yes |
| reader | user_id | user_id → favorite_category_id, weekly_digest | yes |
| author | user_id | user_id → bio, website_url | yes |
| administrator | user_id | user_id → staff_title, appointed_on | yes |
| category | category_id; name | category_id → name, description; name → category_id, description | yes |
| tag | tag_id; name | tag_id → name; name → tag_id | yes |
| post | post_id; (author_id, title) | post_id → all other columns; author_id, title → all other columns | yes |
| post_tag | (post_id, tag_id) | only trivial dependencies (all-key table) | yes |
| post_comment | (post_id, comment_no) | post_id, comment_no → user_id, parent_comment_no, body, created_at | yes |
| follows | (follower_id, author_id) | follower_id, author_id → followed_at | yes |
| post_like | (user_id, post_id) | user_id, post_id → liked_at | yes |
| bookmark | (user_id, post_id) | user_id, post_id → saved_at | yes |
| audit_log | log_id | log_id → all other columns | yes |

</div>

Notes on the places where a violation could hide:

- `user_account.role` could be derived from the subclass table that holds the user, but this is not a functional dependency between columns of one table. Inside `user_account`, role depends only on the key.
- In `post`, published_at is not determined by status (two published posts have different dates), so status → published_at does not hold. The CHECK only says that the date is present exactly when the post is published.
- In `audit_log`, the action does not determine post_id or comment_no, it only decides whether they are NULL. The kind of target is not stored a second time; storing a column target_type next to action would add the dependency action → target_type and break BCNF, so it was left out.
- A first idea for the specialization was a composite foreign key (user_id, role) with a constant role column in each subclass table. A constant column means the dependency ∅ → role holds, and the empty set is not a superkey, so that design would not be in BCNF in the strict sense. Triggers are used instead (Phase 3).

So no table needs a justification for staying below BCNF.

## 5. Sample data

`sql/02_data.sql` fills every table. Users, categories, tags, posts, post tags and the audit history are
hand-written rows. Comments, likes, follows and bookmarks are generated inside the script, so the
script has no other dependency and every rebuild gives exactly the same rows.

{{term evidence/row_counts.txt}}

Every main table has at least 20 rows (administrator is the only small one, 4 moderators are enough),
and two tables have more than 200 rows: `post_like` (599) and `post_comment` (420).

The 420 comments are generated with a **recursive CTE**. `seq` produces the numbers 1 to 420, every
number is sent to one published post, and `ROW_NUMBER()` per post gives the discriminator comment_no.
`CRC32()` of a text is used as a repeatable "random" number. About 40% of the comments become replies
to an earlier comment of the same post:

```sql
INSERT INTO post_comment (post_id, comment_no, user_id, parent_comment_no, body, created_at)
WITH RECURSIVE seq (n) AS (
  SELECT 1
  UNION ALL
  SELECT n + 1 FROM seq WHERE n < 420
),
pub AS (
  SELECT post_id, published_at,
         ROW_NUMBER() OVER (ORDER BY post_id) AS rn,
         COUNT(*)     OVER ()                 AS cnt
  FROM post
  WHERE status = 'published' AND post_id NOT IN (27, 30)
),
placed AS (
  SELECT s.n, p.post_id, p.published_at,
         ROW_NUMBER() OVER (PARTITION BY p.post_id ORDER BY s.n) AS comment_no
  FROM seq s
  JOIN pub p ON p.rn = 1 + CRC32(CONCAT('post', s.n)) % p.cnt
),
shaped AS (
  SELECT post_id, comment_no, published_at, n,
         1 + CRC32(CONCAT('user', n)) % 60 AS user_id,
         CASE WHEN comment_no > 1 AND CRC32(CONCAT('reply', n)) % 5 < 2
              THEN 1 + CRC32(CONCAT('parent', n)) % (comment_no - 1)
         END AS parent_comment_no
  FROM placed
)
SELECT post_id, comment_no, user_id, parent_comment_no,
       /* one of 28 fixed sentences, chosen with CRC32 */ ... AS body,
       published_at + INTERVAL (comment_no * 95 + CRC32(CONCAT('min', n)) % 60) MINUTE
FROM shaped
ORDER BY post_id, comment_no;   -- a parent is inserted before its replies
```

Likes, follows and bookmarks are generated with a cross join that keeps a pair with a fixed
probability, for example for likes:

```sql
INSERT INTO post_like (user_id, post_id, liked_at)
SELECT u.user_id, p.post_id,
       p.published_at + INTERVAL (1 + CRC32(CONCAT('when', u.user_id, ':', p.post_id)) % 14400) MINUTE
FROM user_account u
CROSS JOIN post p
WHERE p.status = 'published'
  AND CRC32(CONCAT('like', u.user_id, ':', p.post_id)) % 100 < 20 + (p.post_id * 7) % 35;
```

The post ids 7, 19, 23 and 31 are missing on purpose. Those posts were removed by moderators, and the
24 hand-written rows of `audit_log` tell that history. Three users are suspended and two published
posts have no comments, so the outer-join and NOT EXISTS queries of Phase 3 have something to find.
All sample accounts have the same demo password, stored only as a PBKDF2 hash.

{{pagebreak}}

## Appendix A: DDL (`sql/01_schema.sql`)

{{sql ../sql/01_schema.sql}}

## Appendix B: the case study script (`sql/06_normalization_case_study.sql`)

The 24 INSERT rows of the flat table are left out here; the full file is in the `sql` folder.

{{sql evidence/case_study_listing.sql}}
