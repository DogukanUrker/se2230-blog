# Phase 3: SQL Layer

<div class="meta" markdown="1">
SE 2230 Database Systems · 2026–2027 Fall · Term project<br>
Doğukan Mete Ürker · 24070006082 · Section 2 · working alone with the instructor's written approval<br>
Project 9.1 (Silberschatz, Chapter 9): a blogging platform · MySQL 8.0.46
</div>

**Files that belong to this phase:** `sql/03_queries.sql` (15 queries), `sql/04_objects.sql`
(views, procedure, function, triggers), `sql/05_roles.sql` (roles, users, GRANT),
`tests/role_test_analyst.sql` and `tests/role_test_app.sql` (the login tests of the two roles),
`sql/07_index_bonus.sql` (bonus).
Every result in this document is real output of the mysql client on a clean MySQL 8.0.46 server,
after running the scripts 01 to 05 in order. Long results are cut after six rows; the last line
shows the full number of rows.

## 1. What is where

| Required | Delivered |
|---|---|
| 3 multi-table joins | Q1 (3 tables), Q2 (4 tables), Q3 (4 tables, through the many-to-many table); also Q13 and Q15 |
| 2 outer joins | Q4 (LEFT JOIN with a count of 0), Q5 (LEFT JOIN … IS NULL) |
| 2 GROUP BY with HAVING | Q6, Q7 |
| 2 nested or correlated subqueries | Q8 (nested, three levels), Q9 (correlated) |
| 1 NOT EXISTS query | Q10 (relational division with a double NOT EXISTS) |
| 1 set operation | Q11 (UNION) |
| 1 WITH (CTE) query | Q12 (recursive CTE), Q13 (CTE with a window function) |
| relational algebra for 3 queries | Q3, Q10, Q11 (and Q6 as an extra one with grouping) |
| 3 views, one hiding sensitive columns | v_user_public (hides email and password_hash), v_post_overview, v_author_stats |
| 1 stored procedure with parameters | sp_add_comment (4 IN parameters, 1 OUT parameter) |
| 1 function | fn_author_total_likes |
| 2 triggers: audit log, business rule | audit log: trg_post_after_delete, trg_comment_after_delete, trg_user_after_update · business rule: trg_comment_before_insert, and three small triggers that keep the specialization disjoint |
| 2 roles with least privilege, tested by logging in | role_blog_app (user blog_app), role_blog_analyst (user blog_analyst) |
| bonus: index and EXPLAIN | idx_like_liked_at on post_like, section 8 |

## 2. The 15 queries

### Q1: join of 3 tables

**Question:** Which posts are published, who wrote them and in which category?

{{sql evidence/q1.sql}}

{{term evidence/q1.txt}}

### Q2: join of 4 tables

**Question:** What is in the feed of the user ece_turan, that is, the published posts of the authors she follows, newest first?

{{sql evidence/q2.sql}}

{{term evidence/q2.txt}}

### Q3: join through the many-to-many table post_tag

**Question:** Which published posts carry the tag 'sql', and who wrote them?

{{sql evidence/q3.sql}}

{{term evidence/q3.txt}}

### Q4: outer join

**Question:** How many published posts does every author have, including the authors who have not published anything?

{{sql evidence/q4.sql}}

{{term evidence/q4.txt}}

### Q5: outer join, rows without a match

**Question:** Which published posts have no comments yet?

{{sql evidence/q5.sql}}

{{term evidence/q5.txt}}

### Q6: GROUP BY with HAVING

**Question:** Which categories have at least 3 published posts?

{{sql evidence/q6.sql}}

{{term evidence/q6.txt}}

### Q7: GROUP BY with HAVING

**Question:** Which are the most liked posts (25 likes or more)?

{{sql evidence/q7.sql}}

{{term evidence/q7.txt}}

### Q8: nested subqueries

**Question:** Which users bookmarked at least one post of the category 'Databases'?

{{sql evidence/q8.sql}}

{{term evidence/q8.txt}}

### Q9: correlated subquery

**Question:** What is the latest published post of each author?

{{sql evidence/q9.sql}}

{{term evidence/q9.txt}}

### Q10: NOT EXISTS, relational division

**Question:** Which users liked every published post of the author ayse_yilmaz? (there is no post of hers that the user did not like)

{{sql evidence/q10.sql}}

{{term evidence/q10.txt}}

### Q11: set operation: UNION

**Question:** Who is the audience of post 34: the users who liked it or commented on it?

{{sql evidence/q11.sql}}

{{term evidence/q11.txt}}

### Q12: WITH, recursive CTE

**Question:** What does the comment thread of post 2 look like, replies under the comment they answer, with the nesting depth of every comment?

{{sql evidence/q12.sql}}

{{term evidence/q12.txt}}

### Q13: WITH + window function

**Question:** Who are the ten authors with the most likes, and what is their rank?

{{sql evidence/q13.sql}}

{{term evidence/q13.txt}}

### Q14: aggregation by month

**Question:** How many posts were published in each month, and by how many authors?

{{sql evidence/q14.sql}}

{{term evidence/q14.txt}}

### Q15: join on the audit log, conditional aggregation

**Question:** How many moderation actions of each kind did every administrator take?

{{sql evidence/q15.sql}}

{{term evidence/q15.txt}}

## 3. Relational algebra

### Q3: posts with the tag 'sql'

<div class="ra">
π<sub>post_id, title, display_name</sub> ( σ<sub>name = 'sql'</sub>(tag) ⋈ post_tag ⋈ σ<sub>status = 'published'</sub>(post) ⋈<sub>author_id = user_id</sub> user_account )
</div>

The first two joins are natural joins (on tag_id, then on post_id). The last one is written as a
theta join on purpose: post and user_account also share the column names status and created_at,
so a natural join would compare those columns too and give a wrong result.

### Q10: users who liked every published post of ayse_yilmaz (division)

<div class="ra">
A ← π<sub>post_id</sub> ( σ<sub>status = 'published'</sub>(post) ⋈<sub>author_id = user_id</sub> σ<sub>username = 'ayse_yilmaz'</sub>(user_account) )<br>
L ← π<sub>user_id, post_id</sub>(post_like)<br>
Result ← π<sub>user_id, username</sub> ( user_account ⋈ (L ÷ A) )
</div>

Division written with the basic operators, which is exactly what the double NOT EXISTS does:

<div class="ra">
L ÷ A = π<sub>user_id</sub>(L) − π<sub>user_id</sub> ( (π<sub>user_id</sub>(L) × A) − L )
</div>

(π<sub>user_id</sub>(L) × A) is every pair "user, post of Ayşe" that would have to exist. Subtracting L
leaves the pairs that are missing. The users who have a missing pair are subtracted from all users who like something.

### Q11: the audience of post 34 (union)

<div class="ra">
π<sub>user_id</sub> ( σ<sub>post_id = 34</sub>(post_like) ) ∪ π<sub>user_id</sub> ( σ<sub>post_id = 34</sub>(post_comment) )
</div>

Both sides have the same single attribute, so they are union-compatible. Like UNION in SQL, the
union of relational algebra removes duplicates: a user who liked and commented appears once.

### Extra, Q6: categories with at least 3 published posts (grouping)

<div class="ra">
σ<sub>n ≥ 3</sub> ( <sub>category_id, name</sub> γ <sub>count(*) → n</sub> ( category ⋈ σ<sub>status = 'published'</sub>(post) ) )
</div>

γ is the grouping operator of the extended relational algebra. HAVING is a selection that is applied after the grouping.

## 4. Views

The full definitions are in Appendix A.

**v_user_public (hides sensitive columns).** It shows every column of `user_account` except email and
password_hash. The application reads users through this view everywhere except in the login check,
and the analyst role can read only the view, never the table (see section 7).

{{term evidence/view_user_public.txt}}

**v_post_overview.** One row per published post with the author, the category and the two counters.
The front page, the feed and the most liked page of the application read it.

{{term evidence/view_post_overview.txt}}

**v_author_stats.** One row per author with the statistics of use case 5. It calls the function
fn_author_total_likes.

{{term evidence/view_author_stats.txt}}

## 5. Stored procedure and function

**sp_add_comment (p_post_id, p_user_id, p_parent_no, p_body, OUT p_comment_no)** adds a comment or a
reply. It gives the comment the next number of its post, which is the discriminator of the weak
entity. It first locks the post row with SELECT … FOR UPDATE, so two people who comment at the same
moment get two different numbers. The procedure runs in its own transaction and rolls back on any
error. The application user has no INSERT privilege on `post_comment`: this procedure is the only way in.

{{term evidence/procedure.txt}}

**fn_author_total_likes (p_author_id)** returns the number of likes on the published posts of one author.

{{term evidence/function.txt}}

## 6. Triggers

### 6.1 Business rule: trg_comment_before_insert

Rule: *a suspended user can not write comments, and comments are only allowed on published posts.*
A CHECK constraint can not express this, because a CHECK sees only the row that is inserted, and
this rule needs the status of a row in `user_account` and of a row in `post`. The trigger reads both
and stops the INSERT with SIGNAL.

{{term evidence/trigger_rule.txt}}

### 6.2 Business rule: the specialization is disjoint

Three small BEFORE INSERT triggers (on `reader`, `author` and `administrator`) accept a subclass row
only when `user_account.role` names that subclass. So a user can never be in two subclass tables.

{{term evidence/trigger_specialization.txt}}

### 6.3 Audit log: three AFTER triggers

Every moderation action writes a row to `audit_log`: removing a post (trg_post_after_delete),
removing a comment (trg_comment_after_delete) and suspending or reactivating a user
(trg_user_after_update, only when the status really changes). The application says who is acting
and why with two session variables, set in the same connection:
`SET @app_user_id = …, @app_reason = …`. The trigger also stores the MySQL account (`USER()`).
If the variables are not set, because somebody changed the data directly in MySQL, admin_id stays
NULL and the row still tells which database account did it. admin_id is a foreign key to
`administrator`, so an id that is not an administrator makes the trigger fail, and the DELETE or
UPDATE fails with it.

{{term evidence/trigger_audit.txt}}

Because of these triggers the foreign keys do not use ON DELETE CASCADE: MySQL does not run triggers
for rows that are deleted by a cascade, so a cascade would remove comments without a trace.
The triggers are part of the surrounding transaction. When the transaction is rolled back, the audit
rows disappear with the deleted rows coming back:

{{term evidence/transaction_sql.txt}}

## 7. Roles and least privilege

| Role | User | What it may do |
|---|---|---|
| role_blog_app | blog_app (the Flask application) | Read the content. Insert and delete likes, bookmarks, follows and post tags. Insert, update and delete posts. Delete comments, but create them only through sp_add_comment and never update them. Insert accounts, but update only the columns display_name and status. Read the audit log, never write it. |
| role_blog_analyst | blog_analyst (a person who reads statistics) | SELECT on the three views. No base table at all, no change of any kind. |

The interesting decisions:

- **Column privilege.** `GRANT UPDATE (display_name, status) ON user_account`: the application can not change the username, e-mail address, role or password hash of an existing account.
- **The audit log is read-only for the application.** Only the triggers write it. A trigger runs with the rights of the account that created it, not with the rights of the application, so even a hacked application can not forge or delete audit rows.
- **Comments only through the procedure.** No INSERT and no UPDATE on `post_comment`, but EXECUTE on sp_add_comment.
- **The analyst sees no e-mail address and no password hash,** because it has no privilege on `user_account`, only on the view.

The privileges of the two users, through their roles:

{{term evidence/grants.txt}}

### 7.1 Test: logged in as blog_analyst

`mysql -u blog_analyst -p --force --table -v < tests/role_test_analyst.sql`

{{term evidence/role_analyst.txt}}

### 7.2 Test: logged in as blog_app

`mysql -u blog_app -p --force --table -v < tests/role_test_app.sql`

{{term evidence/role_app.txt}}

## 8. Bonus: an index on the 200+ row table

`post_like` has 599 rows. The query "how many likes did each post get since 10 November 2026" filters
on liked_at, which has no index: the primary key is (user_id, post_id) and the foreign key index is
on post_id. Script: `sql/07_index_bonus.sql`.

```sql
CREATE INDEX idx_like_liked_at ON post_like (liked_at, post_id);
```

<div class="cols" markdown="1">
<div markdown="1">
**Before**
{{term evidence/index_before.txt half}}
</div>
<div markdown="1">
**After**
{{term evidence/index_after.txt half}}
</div>
</div>

| | Before | After |
|---|---|---|
| type | index: the whole index fk_like_post is scanned | range: only the part of the new index from 10 November on |
| rows examined (estimate) | 599, of which 33% are expected to pass the filter | 87, and 100% of them pass |
| Extra | Using where | Using where; Using index: the query is answered from the index alone, the table is not read |
| cost in EXPLAIN FORMAT=TREE | 60.1 | 17.7 |

liked_at comes first in the index because it carries the range condition. post_id is added as the
second column so that the index contains everything the query needs (a covering index). The price
is a temporary table for the grouping, because the index is no longer sorted by post_id first; with
87 rows that is cheap.

{{pagebreak}}

## Appendix A: `sql/04_objects.sql`

{{sql ../sql/04_objects.sql}}

## Appendix B: `sql/05_roles.sql`

{{sql ../sql/05_roles.sql}}
