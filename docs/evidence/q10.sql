SELECT u.user_id, u.username
FROM user_account u
WHERE EXISTS (SELECT 1 FROM post_like l0 WHERE l0.user_id = u.user_id)
  AND NOT EXISTS (
        SELECT 1
        FROM post p
        JOIN user_account a ON a.user_id = p.author_id
        WHERE a.username = 'ayse_yilmaz'
          AND p.status = 'published'
          AND NOT EXISTS (SELECT 1
                          FROM post_like l
                          WHERE l.post_id = p.post_id
                            AND l.user_id = u.user_id))
ORDER BY u.username;
