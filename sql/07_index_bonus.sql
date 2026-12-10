-- =====================================================================
-- SE 2230 Term Project - blogging platform
-- 07_index_bonus.sql  (bonus: index on the 200+ row table)
--
-- Table : post_like (about 600 rows)
-- Query : "how many likes did each post get since 10 November 2026?"
--         (the trending list of use case 5)
-- liked_at has no index: the primary key is (user_id, post_id) and the
-- foreign key index is on post_id, so MySQL has to read the whole table.
-- The script shows EXPLAIN before and after adding an index.
-- Run after 02_data.sql. Re-runnable.
-- =====================================================================

USE se2230_blog;

SET @old_index := (SELECT COUNT(*) FROM information_schema.statistics
                   WHERE table_schema = 'se2230_blog' AND table_name = 'post_like'
                     AND index_name = 'idx_like_liked_at');
SET @drop_sql := IF(@old_index > 0, 'DROP INDEX idx_like_liked_at ON post_like', 'DO 0');
PREPARE stmt FROM @drop_sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
ANALYZE TABLE post_like;

-- ---- BEFORE ---------------------------------------------------------
EXPLAIN
SELECT post_id, COUNT(*) AS recent_likes
FROM post_like
WHERE liked_at >= '2026-11-10'
GROUP BY post_id;

EXPLAIN FORMAT=TREE
SELECT post_id, COUNT(*) AS recent_likes
FROM post_like
WHERE liked_at >= '2026-11-10'
GROUP BY post_id;

-- ---- the index ------------------------------------------------------
-- liked_at first (the range condition), post_id second: the query can be
-- answered from the index alone ("covering index").
CREATE INDEX idx_like_liked_at ON post_like (liked_at, post_id);
ANALYZE TABLE post_like;

-- ---- AFTER ----------------------------------------------------------
EXPLAIN
SELECT post_id, COUNT(*) AS recent_likes
FROM post_like
WHERE liked_at >= '2026-11-10'
GROUP BY post_id;

EXPLAIN FORMAT=TREE
SELECT post_id, COUNT(*) AS recent_likes
FROM post_like
WHERE liked_at >= '2026-11-10'
GROUP BY post_id;

-- the result itself (the same before and after)
SELECT post_id, COUNT(*) AS recent_likes
FROM post_like
WHERE liked_at >= '2026-11-10'
GROUP BY post_id
ORDER BY recent_likes DESC, post_id;
