SELECT p.post_id, p.title, a.display_name AS author, f.followed_at, p.published_at
FROM user_account me
JOIN follows f      ON f.follower_id = me.user_id
JOIN post p         ON p.author_id   = f.author_id
JOIN user_account a ON a.user_id     = p.author_id
WHERE me.username = 'ece_turan'
  AND p.status = 'published'
ORDER BY p.published_at DESC;
