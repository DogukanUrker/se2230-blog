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
