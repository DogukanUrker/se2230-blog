-- =====================================================================
-- SE 2230 Term Project - blogging platform
-- 06_normalization_case_study.sql  (Phase 2, self-contained)
--
-- A flat, spreadsheet-style table "blog_sheet" (10 attributes, 24 rows)
-- is decomposed into BCNF. The script
--   1. builds and fills the flat table,
--   2. checks that the data agrees with the functional dependencies,
--   3. creates the decomposed tables and loads them with
--      INSERT ... SELECT DISTINCT,
--   4. joins them back and compares the result with the flat table.
-- It uses its own database and does not touch se2230_blog.
-- =====================================================================

DROP DATABASE IF EXISTS se2230_normalization;
CREATE DATABASE se2230_normalization CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE se2230_normalization;
SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- 1. The flat table: one row per comment, everything repeated
-- ---------------------------------------------------------------------
CREATE TABLE blog_sheet (
  post_id             INT           NOT NULL,
  post_title          VARCHAR(150)  NOT NULL,
  author_username     VARCHAR(30)   NOT NULL,
  author_email        VARCHAR(120)  NOT NULL,
  category_name       VARCHAR(40)   NOT NULL,
  category_desc       VARCHAR(200)  NOT NULL,
  comment_no          INT           NOT NULL,
  commenter_username  VARCHAR(30)   NOT NULL,
  comment_text        VARCHAR(1000) NOT NULL,
  commented_on        DATE          NOT NULL,
  PRIMARY KEY (post_id, comment_no)
);

INSERT INTO blog_sheet VALUES
 (1, 'Why every table needs a primary key', 'ayse_yilmaz', 'ayse.yilmaz@example.com', 'Databases', 'Design, SQL, normalization and everything that stores data.', 1, 'ece_turan',  'Great post, thank you for writing this.', '2026-09-02'),
 (1, 'Why every table needs a primary key', 'ayse_yilmaz', 'ayse.yilmaz@example.com', 'Databases', 'Design, SQL, normalization and everything that stores data.', 2, 'kaan_yucel', 'I learned this the hard way.',            '2026-09-02'),
 (1, 'Why every table needs a primary key', 'ayse_yilmaz', 'ayse.yilmaz@example.com', 'Databases', 'Design, SQL, normalization and everything that stores data.', 3, 'can_demir',  'Agreed.',                                 '2026-09-03'),
 (1, 'Why every table needs a primary key', 'ayse_yilmaz', 'ayse.yilmaz@example.com', 'Databases', 'Design, SQL, normalization and everything that stores data.', 4, 'ece_turan',  'Thanks for the reply.',                   '2026-09-03'),
 (2, 'BCNF explained with a blog schema',   'ayse_yilmaz', 'ayse.yilmaz@example.com', 'Databases', 'Design, SQL, normalization and everything that stores data.', 1, 'buse_aydin', 'Finally someone said it.',                '2026-09-09'),
 (2, 'BCNF explained with a blog schema',   'ayse_yilmaz', 'ayse.yilmaz@example.com', 'Databases', 'Design, SQL, normalization and everything that stores data.', 2, 'mehmet_oz',  'Could you write a follow-up?',            '2026-09-09'),
 (2, 'BCNF explained with a blog schema',   'ayse_yilmaz', 'ayse.yilmaz@example.com', 'Databases', 'Design, SQL, normalization and everything that stores data.', 3, 'seda_kilic', 'Bookmarked for the exam.',                '2026-09-10'),
 (2, 'BCNF explained with a blog schema',   'ayse_yilmaz', 'ayse.yilmaz@example.com', 'Databases', 'Design, SQL, normalization and everything that stores data.', 4, 'ece_turan',  'Clear and short.',                        '2026-09-11'),
 (3, 'Building a small blog with Flask',    'can_demir',   'can.demir@example.com',   'Web Development', 'Front-end, back-end and the glue in between.',          1, 'kaan_yucel', 'I tried it and it works.',                '2026-09-10'),
 (3, 'Building a small blog with Flask',    'can_demir',   'can.demir@example.com',   'Web Development', 'Front-end, back-end and the glue in between.',          2, 'ece_turan',  'Simple and useful.',                      '2026-09-10'),
 (3, 'Building a small blog with Flask',    'can_demir',   'can.demir@example.com',   'Web Development', 'Front-end, back-end and the glue in between.',          3, 'ayse_yilmaz','Good point about plain SQL.',             '2026-09-11'),
 (3, 'Building a small blog with Flask',    'can_demir',   'can.demir@example.com',   'Web Development', 'Front-end, back-end and the glue in between.',          4, 'mehmet_oz',  'Same here.',                              '2026-09-12'),
 (4, 'Running language models on a 12 GB graphics card', 'elif_kaya', 'elif.kaya@example.com', 'Machine Learning', 'Models, evaluation and running them on real hardware.', 1, 'arda_simsek', 'Which model did you use?',     '2026-09-12'),
 (4, 'Running language models on a 12 GB graphics card', 'elif_kaya', 'elif.kaya@example.com', 'Machine Learning', 'Models, evaluation and running them on real hardware.', 2, 'elif_kaya',   'A 27B model at 4 bits.',       '2026-09-12'),
 (4, 'Running language models on a 12 GB graphics card', 'elif_kaya', 'elif.kaya@example.com', 'Machine Learning', 'Models, evaluation and running them on real hardware.', 3, 'kaan_yucel',  'Interesting, thank you.',      '2026-09-13'),
 (4, 'Running language models on a 12 GB graphics card', 'elif_kaya', 'elif.kaya@example.com', 'Machine Learning', 'Models, evaluation and running them on real hardware.', 4, 'buse_aydin',  'More posts like this, please.','2026-09-14'),
 (8, 'Indexes are not magic',               'ayse_yilmaz', 'ayse.yilmaz@example.com', 'Databases', 'Design, SQL, normalization and everything that stores data.', 1, 'seda_kilic', 'The EXPLAIN tip is the important one.',  '2026-09-18'),
 (8, 'Indexes are not magic',               'ayse_yilmaz', 'ayse.yilmaz@example.com', 'Databases', 'Design, SQL, normalization and everything that stores data.', 2, 'can_demir',  'True, but it depends on the case.',       '2026-09-18'),
 (8, 'Indexes are not magic',               'ayse_yilmaz', 'ayse.yilmaz@example.com', 'Databases', 'Design, SQL, normalization and everything that stores data.', 3, 'arda_simsek','Do you have an example?',                 '2026-09-19'),
 (8, 'Indexes are not magic',               'ayse_yilmaz', 'ayse.yilmaz@example.com', 'Databases', 'Design, SQL, normalization and everything that stores data.', 4, 'ece_turan',  'Sharing this with my project group.',     '2026-09-20'),
 (12, 'Parameterized queries, or how not to get hacked', 'can_demir', 'can.demir@example.com', 'Web Development', 'Front-end, back-end and the glue in between.', 1, 'mehmet_oz',  'This is the first explanation that made sense to me.', '2026-09-27'),
 (12, 'Parameterized queries, or how not to get hacked', 'can_demir', 'can.demir@example.com', 'Web Development', 'Front-end, back-end and the glue in between.', 2, 'buse_aydin', 'I had exactly this problem last week.',  '2026-09-27'),
 (12, 'Parameterized queries, or how not to get hacked', 'can_demir', 'can.demir@example.com', 'Web Development', 'Front-end, back-end and the glue in between.', 3, 'elif_kaya',  'Exactly this.',                          '2026-09-28'),
 (12, 'Parameterized queries, or how not to get hacked', 'can_demir', 'can.demir@example.com', 'Web Development', 'Front-end, back-end and the glue in between.', 4, 'kaan_yucel', 'Fair enough.',                           '2026-09-29');

SELECT COUNT(*) AS flat_rows FROM blog_sheet;

-- ---------------------------------------------------------------------
-- 2. The functional dependencies, checked against the data.
--    For X -> Y: no value of X may appear with two different values of Y.
--    Every query below must return 0.
--      F1  post_id            -> post_title, author_username, category_name
--      F2  author_username    -> author_email
--      F3  author_email       -> author_username
--      F4  category_name      -> category_desc
--      F5  post_id, comment_no-> commenter_username, comment_text, commented_on
--          (F5 is guaranteed by the primary key of the flat table)
-- ---------------------------------------------------------------------
SELECT 'F1' AS fd, COUNT(*) AS violations FROM (
  SELECT post_id FROM blog_sheet GROUP BY post_id
  HAVING COUNT(DISTINCT post_title, author_username, category_name) > 1) v
UNION ALL
SELECT 'F2', COUNT(*) FROM (
  SELECT author_username FROM blog_sheet GROUP BY author_username
  HAVING COUNT(DISTINCT author_email) > 1) v
UNION ALL
SELECT 'F3', COUNT(*) FROM (
  SELECT author_email FROM blog_sheet GROUP BY author_email
  HAVING COUNT(DISTINCT author_username) > 1) v
UNION ALL
SELECT 'F4', COUNT(*) FROM (
  SELECT category_name FROM blog_sheet GROUP BY category_name
  HAVING COUNT(DISTINCT category_desc) > 1) v;

-- the redundancy that the flat table carries
SELECT COUNT(*)                        AS flat_rows,
       COUNT(DISTINCT post_id)         AS posts,
       COUNT(DISTINCT author_username) AS authors,
       COUNT(DISTINCT category_name)   AS categories
FROM blog_sheet;

-- ---------------------------------------------------------------------
-- 3. The BCNF decomposition
--      R1 sheet_author  (author_username, author_email)        from F2 / F3
--      R2 sheet_category(category_name, category_desc)         from F4
--      R3 sheet_post    (post_id, post_title, author_username, category_name)   from F1
--      R4 sheet_comment (post_id, comment_no, commenter_username, comment_text, commented_on)
-- ---------------------------------------------------------------------
CREATE TABLE sheet_author (
  author_username  VARCHAR(30)   NOT NULL,
  author_email     VARCHAR(120)  NOT NULL,
  PRIMARY KEY (author_username),
  UNIQUE (author_email)
);

CREATE TABLE sheet_category (
  category_name  VARCHAR(40)   NOT NULL,
  category_desc  VARCHAR(200)  NOT NULL,
  PRIMARY KEY (category_name)
);

CREATE TABLE sheet_post (
  post_id          INT           NOT NULL,
  post_title       VARCHAR(150)  NOT NULL,
  author_username  VARCHAR(30)   NOT NULL,
  category_name    VARCHAR(40)   NOT NULL,
  PRIMARY KEY (post_id),
  FOREIGN KEY (author_username) REFERENCES sheet_author (author_username),
  FOREIGN KEY (category_name)   REFERENCES sheet_category (category_name)
);

CREATE TABLE sheet_comment (
  post_id             INT            NOT NULL,
  comment_no          INT            NOT NULL,
  commenter_username  VARCHAR(30)    NOT NULL,
  comment_text        VARCHAR(1000)  NOT NULL,
  commented_on        DATE           NOT NULL,
  PRIMARY KEY (post_id, comment_no),
  FOREIGN KEY (post_id) REFERENCES sheet_post (post_id)
);

INSERT INTO sheet_author
SELECT DISTINCT author_username, author_email FROM blog_sheet;

INSERT INTO sheet_category
SELECT DISTINCT category_name, category_desc FROM blog_sheet;

INSERT INTO sheet_post
SELECT DISTINCT post_id, post_title, author_username, category_name FROM blog_sheet;

INSERT INTO sheet_comment
SELECT DISTINCT post_id, comment_no, commenter_username, comment_text, commented_on FROM blog_sheet;

SELECT 'sheet_author' AS table_name, COUNT(*) AS row_count FROM sheet_author
UNION ALL SELECT 'sheet_category', COUNT(*) FROM sheet_category
UNION ALL SELECT 'sheet_post',     COUNT(*) FROM sheet_post
UNION ALL SELECT 'sheet_comment',  COUNT(*) FROM sheet_comment;

-- ---------------------------------------------------------------------
-- 4. Lossless-join check: join the four tables back and compare.
--    The view has the same columns, in the same order, as blog_sheet.
-- ---------------------------------------------------------------------
CREATE VIEW rejoined AS
SELECT p.post_id, p.post_title, p.author_username, a.author_email,
       p.category_name, c.category_desc,
       m.comment_no, m.commenter_username, m.comment_text, m.commented_on
FROM sheet_comment m
JOIN sheet_post p     ON p.post_id         = m.post_id
JOIN sheet_author a   ON a.author_username = p.author_username
JOIN sheet_category c ON c.category_name   = p.category_name;

-- same number of rows, no row of the flat table is missing from the
-- join, and the join produced no row that is not in the flat table
CREATE VIEW lossless_check AS
SELECT
  (SELECT COUNT(*) FROM blog_sheet) AS flat_rows,
  (SELECT COUNT(*) FROM rejoined)   AS rejoined_rows,
  (SELECT COUNT(*) FROM blog_sheet f
    WHERE NOT EXISTS (SELECT 1 FROM rejoined r
      WHERE (r.post_id, r.post_title, r.author_username, r.author_email, r.category_name,
             r.category_desc, r.comment_no, r.commenter_username, r.comment_text, r.commented_on)
          = (f.post_id, f.post_title, f.author_username, f.author_email, f.category_name,
             f.category_desc, f.comment_no, f.commenter_username, f.comment_text, f.commented_on)))
                                    AS rows_lost,
  (SELECT COUNT(*) FROM rejoined r
    WHERE NOT EXISTS (SELECT 1 FROM blog_sheet f
      WHERE (r.post_id, r.post_title, r.author_username, r.author_email, r.category_name,
             r.category_desc, r.comment_no, r.commenter_username, r.comment_text, r.commented_on)
          = (f.post_id, f.post_title, f.author_username, f.author_email, f.category_name,
             f.category_desc, f.comment_no, f.commenter_username, f.comment_text, f.commented_on)))
                                    AS rows_invented;

SELECT * FROM lossless_check;
