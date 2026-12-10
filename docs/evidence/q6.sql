SELECT c.name AS category, COUNT(*) AS published_posts
FROM category c
JOIN post p ON p.category_id = c.category_id
WHERE p.status = 'published'
GROUP BY c.category_id, c.name
HAVING COUNT(*) >= 3
ORDER BY published_posts DESC, c.name;
