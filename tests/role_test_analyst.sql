-- Role test 1: log in as blog_analyst (role_blog_analyst).
--   mysql -u blog_analyst -p --force --table -v < tests/role_test_analyst.sql
-- --force keeps going after an error, so the denied statements are shown.
USE se2230_blog;
SELECT CURRENT_USER() AS logged_in_as, CURRENT_ROLE() AS active_role;

-- ALLOWED: the three views
SELECT author_id, display_name, published_posts, followers, total_likes FROM v_author_stats ORDER BY total_likes DESC LIMIT 3;
SELECT user_id, username, role, status FROM v_user_public LIMIT 3;
SELECT post_id, title, like_count FROM v_post_overview ORDER BY like_count DESC LIMIT 3;

-- DENIED: base tables, so email and password_hash can not be read
SELECT username, email, password_hash FROM user_account LIMIT 3;
SELECT * FROM audit_log LIMIT 3;

-- DENIED: any change
UPDATE v_user_public SET display_name = 'x' WHERE user_id = 1;
DELETE FROM post WHERE post_id = 1;
CALL sp_add_comment(1, 29, NULL, 'not allowed', @n);
