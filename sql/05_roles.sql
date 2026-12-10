-- =====================================================================
-- SE 2230 Term Project - blogging platform
-- 05_roles.sql : roles, users and GRANT statements (least privilege)
--
--   role_blog_app      what the web application is allowed to do
--   role_blog_analyst  read-only reporting through the three views
--
--   blog_app      -> role_blog_app      (the Flask application logs in as this user)
--   blog_analyst  -> role_blog_analyst  (a person who only reads statistics)
--
-- The passwords below are for the course demo. Change them on a real
-- server; the application reads its password from app/.env, not from code.
-- Run as root (or another administrator) after 04_objects.sql. Re-runnable.
-- =====================================================================

USE se2230_blog;

DROP USER IF EXISTS 'blog_app'@'%', 'blog_analyst'@'%';
DROP ROLE IF EXISTS 'role_blog_app', 'role_blog_analyst';

CREATE ROLE 'role_blog_app', 'role_blog_analyst';

-- ---------------------------------------------------------------------
-- role_blog_app : only what the application really needs
-- ---------------------------------------------------------------------
-- accounts: register (INSERT), log in (SELECT), and change only the
-- display name and the status. username, email, role and password_hash
-- of an existing account can not be changed by the application.
GRANT SELECT, INSERT                 ON se2230_blog.user_account  TO 'role_blog_app';
GRANT UPDATE (display_name, status)  ON se2230_blog.user_account  TO 'role_blog_app';

-- subclass rows: created at registration, edited on the profile page
GRANT SELECT, INSERT, UPDATE ON se2230_blog.reader        TO 'role_blog_app';
GRANT SELECT, INSERT, UPDATE ON se2230_blog.author        TO 'role_blog_app';
GRANT SELECT, INSERT         ON se2230_blog.administrator TO 'role_blog_app';

-- content
GRANT SELECT                         ON se2230_blog.category TO 'role_blog_app';
GRANT SELECT, INSERT                 ON se2230_blog.tag      TO 'role_blog_app';
GRANT SELECT, INSERT, UPDATE, DELETE ON se2230_blog.post     TO 'role_blog_app';
GRANT SELECT, INSERT, DELETE         ON se2230_blog.post_tag TO 'role_blog_app';

-- comments: no INSERT and no UPDATE. A comment is created only through
-- the procedure sp_add_comment and can never be edited.
GRANT SELECT, DELETE ON se2230_blog.post_comment            TO 'role_blog_app';
GRANT EXECUTE ON PROCEDURE se2230_blog.sp_add_comment       TO 'role_blog_app';

-- relationships
GRANT SELECT, INSERT, DELETE ON se2230_blog.follows   TO 'role_blog_app';
GRANT SELECT, INSERT, DELETE ON se2230_blog.post_like TO 'role_blog_app';
GRANT SELECT, INSERT, DELETE ON se2230_blog.bookmark  TO 'role_blog_app';

-- audit log: read only. The rows are written by the triggers, so even a
-- hacked application can not forge, change or delete audit rows.
GRANT SELECT ON se2230_blog.audit_log TO 'role_blog_app';

-- views and function
GRANT SELECT ON se2230_blog.v_user_public   TO 'role_blog_app';
GRANT SELECT ON se2230_blog.v_post_overview TO 'role_blog_app';
GRANT SELECT ON se2230_blog.v_author_stats  TO 'role_blog_app';
GRANT EXECUTE ON FUNCTION se2230_blog.fn_author_total_likes TO 'role_blog_app';

-- ---------------------------------------------------------------------
-- role_blog_analyst : reads statistics through the views, nothing else.
-- No base table at all: email and password_hash do not exist for it.
-- ---------------------------------------------------------------------
GRANT SELECT ON se2230_blog.v_user_public   TO 'role_blog_analyst';
GRANT SELECT ON se2230_blog.v_post_overview TO 'role_blog_analyst';
GRANT SELECT ON se2230_blog.v_author_stats  TO 'role_blog_analyst';

-- ---------------------------------------------------------------------
-- users: each one gets exactly one role, active as soon as it logs in
-- ---------------------------------------------------------------------
CREATE USER 'blog_app'@'%'     IDENTIFIED BY 'BlogApp#2026';
CREATE USER 'blog_analyst'@'%' IDENTIFIED BY 'Analyst#2026';

GRANT 'role_blog_app'     TO 'blog_app'@'%';
GRANT 'role_blog_analyst' TO 'blog_analyst'@'%';

SET DEFAULT ROLE 'role_blog_app'     TO 'blog_app'@'%';
SET DEFAULT ROLE 'role_blog_analyst' TO 'blog_analyst'@'%';

-- what was granted
SHOW GRANTS FOR 'blog_app'@'%';
SHOW GRANTS FOR 'blog_app'@'%' USING 'role_blog_app';
SHOW GRANTS FOR 'blog_analyst'@'%' USING 'role_blog_analyst';
