SELECT user_id FROM post_like    WHERE post_id = 34
UNION
SELECT user_id FROM post_comment WHERE post_id = 34
ORDER BY user_id;
