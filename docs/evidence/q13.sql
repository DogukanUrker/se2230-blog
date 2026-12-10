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
