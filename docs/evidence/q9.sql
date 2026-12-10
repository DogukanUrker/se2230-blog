SELECT u.display_name AS author, p.title, p.published_at
FROM post p
JOIN user_account u ON u.user_id = p.author_id
WHERE p.status = 'published'
  AND p.published_at = (SELECT MAX(p2.published_at)
                        FROM post p2
                        WHERE p2.author_id = p.author_id
                          AND p2.status = 'published')
ORDER BY p.published_at DESC;
