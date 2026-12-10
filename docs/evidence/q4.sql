SELECT u.username, u.display_name, COUNT(p.post_id) AS published_posts
FROM author a
JOIN user_account u ON u.user_id = a.user_id
LEFT JOIN post p    ON p.author_id = a.user_id AND p.status = 'published'
GROUP BY a.user_id, u.username, u.display_name
ORDER BY published_posts DESC, u.username;
