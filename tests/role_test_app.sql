-- Role test 2: log in as blog_app (role_blog_app), the user of the web application.
--   mysql -u blog_app -p --force --table -v < tests/role_test_app.sql
-- --force keeps going after an error, so the denied statements are shown.
-- The allowed changes are rolled back or undone, the data stays as it was.
USE se2230_blog;
SELECT CURRENT_USER() AS logged_in_as, CURRENT_ROLE() AS active_role;

-- ALLOWED: read content and accounts (needed for the login check)
SELECT post_id, title, like_count FROM v_post_overview ORDER BY like_count DESC LIMIT 3;
SELECT user_id, username, LEFT(password_hash, 20) AS hash_start FROM user_account WHERE username = 'ece_turan';

-- ALLOWED: like a post, then take the like back
START TRANSACTION;
INSERT INTO post_like (user_id, post_id) VALUES (60, 1);
SELECT ROW_COUNT() AS likes_inserted;
ROLLBACK;

-- ALLOWED: change a display name (column privilege), then change it back
UPDATE user_account SET display_name = 'Volkan E.' WHERE user_id = 60;
UPDATE user_account SET display_name = 'Volkan Er' WHERE user_id = 60;

-- ALLOWED: add a comment through the procedure
CALL sp_add_comment(27, 60, NULL, 'role test comment', @n);
SELECT @n AS new_comment_no;

-- DENIED: other columns of user_account
UPDATE user_account SET password_hash = 'x' WHERE user_id = 60;
UPDATE user_account SET role = 'admin' WHERE user_id = 60;

-- DENIED: a comment without the procedure, and editing a comment
INSERT INTO post_comment (post_id, comment_no, user_id, body) VALUES (27, 99, 60, 'direct insert');
UPDATE post_comment SET body = 'edited' WHERE post_id = 27 AND comment_no = 1;

-- DENIED: writing the audit log
INSERT INTO audit_log (action, target_user_id, reason, db_user) VALUES ('SUSPEND_USER', 60, 'forged row', 'x');
DELETE FROM audit_log;

-- DENIED: structure changes and other databases
DROP TABLE post_tag;
CREATE TABLE hack (id INT);
SELECT user FROM mysql.user;

-- ALLOWED: remove the test comment again; the trigger writes the audit row
SET @app_user_id = 1, @app_reason = 'role test cleanup';
DELETE FROM post_comment WHERE post_id = 27 AND comment_no = @n;
SELECT action, post_id, comment_no, reason, db_user FROM audit_log ORDER BY log_id DESC LIMIT 1;
