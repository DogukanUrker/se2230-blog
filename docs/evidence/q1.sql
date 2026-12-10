SELECT p.post_id, p.title, u.display_name AS author, c.name AS category, p.published_at
FROM post p
JOIN user_account u ON u.user_id     = p.author_id
JOIN category c     ON c.category_id = p.category_id
WHERE p.status = 'published'
ORDER BY p.published_at DESC;
