-- =====================================================================
-- SE 2230 Term Project - blogging platform
-- 03_queries.sql : 15 queries, numbered, each with the question it answers
--
-- Coverage required by the project file:
--   multi-table joins        Q1, Q2, Q3      (also Q13, Q15)
--   outer joins              Q4, Q5
--   GROUP BY with HAVING     Q6, Q7
--   nested / correlated      Q8 (nested), Q9 (correlated)
--   NOT EXISTS               Q10
--   set operation            Q11 (UNION)
--   WITH (CTE)               Q12 (recursive), Q13
-- Relational algebra is given for Q3, Q10 and Q11.
-- =====================================================================

USE se2230_blog;

-- ---------------------------------------------------------------------
-- Q1 (join of 3 tables)
-- Which posts are published, who wrote them and in which category?
-- ---------------------------------------------------------------------
SELECT p.post_id, p.title, u.display_name AS author, c.name AS category, p.published_at
FROM post p
JOIN user_account u ON u.user_id     = p.author_id
JOIN category c     ON c.category_id = p.category_id
WHERE p.status = 'published'
ORDER BY p.published_at DESC;

-- ---------------------------------------------------------------------
-- Q2 (join of 4 tables)
-- What is in the feed of the user ece_turan, that is, the published posts
-- of the authors she follows, newest first?
-- ---------------------------------------------------------------------
SELECT p.post_id, p.title, a.display_name AS author, f.followed_at, p.published_at
FROM user_account me
JOIN follows f      ON f.follower_id = me.user_id
JOIN post p         ON p.author_id   = f.author_id
JOIN user_account a ON a.user_id     = p.author_id
WHERE me.username = 'ece_turan'
  AND p.status = 'published'
ORDER BY p.published_at DESC;

-- ---------------------------------------------------------------------
-- Q3 (join through the many-to-many table post_tag)
-- Which published posts carry the tag 'sql', and who wrote them?
--
-- Relational algebra:
--   π post_id, title, display_name (
--       σ name = 'sql' (tag)
--       ⋈ post_tag
--       ⋈ σ status = 'published' (post)
--       ⋈ author_id = user_id  user_account )
-- ---------------------------------------------------------------------
SELECT p.post_id, p.title, u.display_name AS author
FROM tag t
JOIN post_tag pt    ON pt.tag_id  = t.tag_id
JOIN post p         ON p.post_id  = pt.post_id
JOIN user_account u ON u.user_id  = p.author_id
WHERE t.name = 'sql'
  AND p.status = 'published'
ORDER BY p.post_id;

-- ---------------------------------------------------------------------
-- Q4 (outer join)
-- How many published posts does every author have, including the authors
-- who have not published anything?
-- ---------------------------------------------------------------------
SELECT u.username, u.display_name, COUNT(p.post_id) AS published_posts
FROM author a
JOIN user_account u ON u.user_id = a.user_id
LEFT JOIN post p    ON p.author_id = a.user_id AND p.status = 'published'
GROUP BY a.user_id, u.username, u.display_name
ORDER BY published_posts DESC, u.username;

-- ---------------------------------------------------------------------
-- Q5 (outer join, rows without a match)
-- Which published posts have no comments yet?
-- ---------------------------------------------------------------------
SELECT p.post_id, p.title, p.published_at
FROM post p
LEFT JOIN post_comment c ON c.post_id = p.post_id
WHERE p.status = 'published'
  AND c.post_id IS NULL
ORDER BY p.post_id;

-- ---------------------------------------------------------------------
-- Q6 (GROUP BY with HAVING)
-- Which categories have at least 3 published posts?
-- ---------------------------------------------------------------------
SELECT c.name AS category, COUNT(*) AS published_posts
FROM category c
JOIN post p ON p.category_id = c.category_id
WHERE p.status = 'published'
GROUP BY c.category_id, c.name
HAVING COUNT(*) >= 3
ORDER BY published_posts DESC, c.name;

-- ---------------------------------------------------------------------
-- Q7 (GROUP BY with HAVING)
-- Which are the most liked posts (25 likes or more)?
-- ---------------------------------------------------------------------
SELECT p.post_id, p.title, COUNT(*) AS likes
FROM post p
JOIN post_like l ON l.post_id = p.post_id
GROUP BY p.post_id, p.title
HAVING COUNT(*) >= 25
ORDER BY likes DESC, p.post_id;

-- ---------------------------------------------------------------------
-- Q8 (nested subqueries)
-- Which users bookmarked at least one post of the category 'Databases'?
-- ---------------------------------------------------------------------
SELECT u.user_id, u.username
FROM user_account u
WHERE u.user_id IN (
        SELECT b.user_id
        FROM bookmark b
        WHERE b.post_id IN (
                SELECT p.post_id
                FROM post p
                WHERE p.category_id = (SELECT category_id
                                       FROM category
                                       WHERE name = 'Databases')))
ORDER BY u.username;

-- ---------------------------------------------------------------------
-- Q9 (correlated subquery)
-- What is the latest published post of each author?
-- ---------------------------------------------------------------------
SELECT u.display_name AS author, p.title, p.published_at
FROM post p
JOIN user_account u ON u.user_id = p.author_id
WHERE p.status = 'published'
  AND p.published_at = (SELECT MAX(p2.published_at)
                        FROM post p2
                        WHERE p2.author_id = p.author_id
                          AND p2.status = 'published')
ORDER BY p.published_at DESC;

-- ---------------------------------------------------------------------
-- Q10 (NOT EXISTS, relational division)
-- Which users liked every published post of the author ayse_yilmaz?
-- (there is no post of hers that the user did not like)
--
-- Relational algebra, with
--   A = π post_id ( σ status = 'published' (post)
--                   ⋈ author_id = user_id  σ username = 'ayse_yilmaz' (user_account) ) :
--   π user_id, post_id (post_like) ÷ A
-- which is the same as
--   π user_id (post_like) − π user_id ( (π user_id (post_like) × A) − π user_id, post_id (post_like) )
-- ---------------------------------------------------------------------
SELECT u.user_id, u.username
FROM user_account u
WHERE EXISTS (SELECT 1 FROM post_like l0 WHERE l0.user_id = u.user_id)
  AND NOT EXISTS (
        SELECT 1
        FROM post p
        JOIN user_account a ON a.user_id = p.author_id
        WHERE a.username = 'ayse_yilmaz'
          AND p.status = 'published'
          AND NOT EXISTS (SELECT 1
                          FROM post_like l
                          WHERE l.post_id = p.post_id
                            AND l.user_id = u.user_id))
ORDER BY u.username;

-- ---------------------------------------------------------------------
-- Q11 (set operation: UNION)
-- Who is the audience of post 34: the users who liked it or commented on it?
--
-- Relational algebra:
--   π user_id ( σ post_id = 34 (post_like) )  ∪  π user_id ( σ post_id = 34 (post_comment) )
-- ---------------------------------------------------------------------
SELECT user_id FROM post_like    WHERE post_id = 34
UNION
SELECT user_id FROM post_comment WHERE post_id = 34
ORDER BY user_id;

-- ---------------------------------------------------------------------
-- Q12 (WITH, recursive CTE)
-- What does the comment thread of post 2 look like, replies under the
-- comment they answer, with the nesting depth of every comment?
-- ---------------------------------------------------------------------
WITH RECURSIVE thread AS (
  SELECT c.post_id, c.comment_no, c.parent_comment_no, c.user_id, c.body,
         0 AS depth,
         CAST(LPAD(c.comment_no, 5, '0') AS CHAR(300)) AS sort_path
  FROM post_comment c
  WHERE c.post_id = 2 AND c.parent_comment_no IS NULL
  UNION ALL
  SELECT c.post_id, c.comment_no, c.parent_comment_no, c.user_id, c.body,
         t.depth + 1,
         CONCAT(t.sort_path, '.', LPAD(c.comment_no, 5, '0'))
  FROM post_comment c
  JOIN thread t ON c.post_id = t.post_id
               AND c.parent_comment_no = t.comment_no
)
SELECT t.comment_no, t.parent_comment_no AS reply_to, t.depth,
       CONCAT(REPEAT('    ', t.depth), u.username, ': ', t.body) AS thread_line
FROM thread t
JOIN user_account u ON u.user_id = t.user_id
ORDER BY t.sort_path;

-- ---------------------------------------------------------------------
-- Q13 (WITH + window function)
-- Who are the ten authors with the most likes, and what is their rank?
-- ---------------------------------------------------------------------
WITH author_likes AS (
  SELECT p.author_id, COUNT(*) AS likes
  FROM post p
  JOIN post_like l ON l.post_id = p.post_id
  WHERE p.status = 'published'
  GROUP BY p.author_id
)
SELECT RANK() OVER (ORDER BY al.likes DESC) AS position,
       u.display_name AS author, al.likes
FROM author_likes al
JOIN user_account u ON u.user_id = al.author_id
ORDER BY position, author
LIMIT 10;

-- ---------------------------------------------------------------------
-- Q14 (aggregation by month)
-- How many posts were published in each month, and by how many authors?
-- ---------------------------------------------------------------------
SELECT DATE_FORMAT(published_at, '%Y-%m') AS month,
       COUNT(*)                           AS posts_published,
       COUNT(DISTINCT author_id)          AS different_authors
FROM post
WHERE status = 'published'
GROUP BY DATE_FORMAT(published_at, '%Y-%m')
ORDER BY month;

-- ---------------------------------------------------------------------
-- Q15 (join on the audit log, conditional aggregation)
-- How many moderation actions of each kind did every administrator take?
-- ---------------------------------------------------------------------
SELECT u.display_name AS administrator, ad.staff_title,
       SUM(al.action = 'REMOVE_POST')     AS posts_removed,
       SUM(al.action = 'REMOVE_COMMENT')  AS comments_removed,
       SUM(al.action = 'SUSPEND_USER')    AS users_suspended,
       SUM(al.action = 'REACTIVATE_USER') AS users_reactivated,
       COUNT(*)                           AS total_actions
FROM audit_log al
JOIN administrator ad ON ad.user_id = al.admin_id
JOIN user_account u   ON u.user_id  = ad.user_id
GROUP BY ad.user_id, u.display_name, ad.staff_title
ORDER BY total_actions DESC;
