SELECT DATE_FORMAT(published_at, '%Y-%m') AS month,
       COUNT(*)                           AS posts_published,
       COUNT(DISTINCT author_id)          AS different_authors
FROM post
WHERE status = 'published'
GROUP BY DATE_FORMAT(published_at, '%Y-%m')
ORDER BY month;
