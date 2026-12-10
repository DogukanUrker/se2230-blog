SELECT p.post_id, p.title, COUNT(*) AS likes
FROM post p
JOIN post_like l ON l.post_id = p.post_id
GROUP BY p.post_id, p.title
HAVING COUNT(*) >= 25
ORDER BY likes DESC, p.post_id;
