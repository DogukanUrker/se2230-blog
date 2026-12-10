SELECT p.post_id, p.title, p.published_at
FROM post p
LEFT JOIN post_comment c ON c.post_id = p.post_id
WHERE p.status = 'published'
  AND c.post_id IS NULL
ORDER BY p.post_id;
