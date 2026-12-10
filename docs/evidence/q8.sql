SELECT u.user_id, u.username
FROM user_account u
WHERE u.user_id IN (
        SELECT b.user_id
        FROM bookmark b
        WHERE b.post_id IN (
                SELECT p.post_id
                FROM post p
                WHERE p.category_id = (SELECT category_id
                                       FROM category
                                       WHERE name = 'Databases')))
ORDER BY u.username;
