-- =====================================================================
-- SE 2230 Term Project - blogging platform
-- 04_objects.sql : function, views, stored procedure, triggers
--
--   Function   fn_author_total_likes
--   Views      v_user_public (hides sensitive columns), v_post_overview,
--              v_author_stats
--   Procedure  sp_add_comment
--   Triggers   business rules : trg_comment_before_insert
--                               trg_reader_before_insert
--                               trg_author_before_insert
--                               trg_administrator_before_insert
--              audit log      : trg_post_after_delete
--                               trg_comment_after_delete
--                               trg_user_after_update
-- Run after 02_data.sql. Re-runnable.
-- =====================================================================

USE se2230_blog;

-- ---------------------------------------------------------------------
-- FUNCTION: total number of likes on the published posts of one author
-- ---------------------------------------------------------------------
DROP FUNCTION IF EXISTS fn_author_total_likes;

DELIMITER $$
CREATE FUNCTION fn_author_total_likes (p_author_id INT)
RETURNS INT
READS SQL DATA
BEGIN
  DECLARE v_total INT;

  SELECT COUNT(*) INTO v_total
  FROM post p
  JOIN post_like l ON l.post_id = p.post_id
  WHERE p.author_id = p_author_id
    AND p.status = 'published';

  RETURN v_total;
END$$
DELIMITER ;

-- ---------------------------------------------------------------------
-- VIEW 1: public user data. Hides email and password_hash.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_user_public AS
SELECT user_id, username, display_name, role, status, created_at
FROM user_account;

-- ---------------------------------------------------------------------
-- VIEW 2: one row per published post with author, category and counters
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_post_overview AS
SELECT p.post_id,
       p.title,
       LEFT(p.body, 180)  AS excerpt,
       p.published_at,
       p.author_id,
       u.username         AS author_username,
       u.display_name     AS author_name,
       c.category_id,
       c.name             AS category_name,
       (SELECT COUNT(*) FROM post_like l     WHERE l.post_id  = p.post_id) AS like_count,
       (SELECT COUNT(*) FROM post_comment pc WHERE pc.post_id = p.post_id) AS comment_count
FROM post p
JOIN user_account u ON u.user_id     = p.author_id
JOIN category c     ON c.category_id = p.category_id
WHERE p.status = 'published';

-- ---------------------------------------------------------------------
-- VIEW 3: statistics per author (use case 5)
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_author_stats AS
SELECT a.user_id       AS author_id,
       u.username,
       u.display_name,
       (SELECT COUNT(*) FROM post p
         WHERE p.author_id = a.user_id AND p.status = 'published') AS published_posts,
       (SELECT COUNT(*) FROM follows f
         WHERE f.author_id = a.user_id)                            AS followers,
       fn_author_total_likes(a.user_id)                            AS total_likes,
       (SELECT COUNT(*) FROM post p
          JOIN post_comment pc ON pc.post_id = p.post_id
         WHERE p.author_id = a.user_id AND p.status = 'published') AS total_comments
FROM author a
JOIN user_account u ON u.user_id = a.user_id;

-- ---------------------------------------------------------------------
-- PROCEDURE: add a comment or a reply to a post.
-- It gives the comment the next discriminator value of its post
-- (1, 2, 3, ...). The post row is locked first, so two people who
-- comment at the same moment get two different numbers.
--   p_parent_no : NULL for a top-level comment, else the comment_no
--                 of the comment that is answered
--   p_comment_no: OUT, the number the new comment received
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_add_comment;

DELIMITER $$
CREATE PROCEDURE sp_add_comment (
  IN  p_post_id    INT,
  IN  p_user_id    INT,
  IN  p_parent_no  INT,
  IN  p_body       VARCHAR(1000),
  OUT p_comment_no INT
)
BEGIN
  DECLARE v_post_id INT DEFAULT NULL;
  DECLARE v_next    INT;

  -- any error: undo everything and pass the error on to the caller
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  SELECT post_id INTO v_post_id
  FROM post
  WHERE post_id = p_post_id
  FOR UPDATE;

  IF v_post_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This post does not exist.';
  END IF;

  SELECT COALESCE(MAX(comment_no), 0) + 1 INTO v_next
  FROM post_comment
  WHERE post_id = p_post_id;

  INSERT INTO post_comment (post_id, comment_no, user_id, parent_comment_no, body)
  VALUES (p_post_id, v_next, p_user_id, p_parent_no, p_body);

  COMMIT;
  SET p_comment_no = v_next;
END$$
DELIMITER ;

-- ---------------------------------------------------------------------
-- TRIGGER (business rule): a suspended user cannot comment, and comments
-- are only allowed on published posts. A CHECK constraint cannot express
-- this because the rule depends on rows of two other tables.
-- ---------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_comment_before_insert;

DELIMITER $$
CREATE TRIGGER trg_comment_before_insert
BEFORE INSERT ON post_comment
FOR EACH ROW
BEGIN
  DECLARE v_user_status VARCHAR(10);
  DECLARE v_post_status VARCHAR(10);

  SELECT status INTO v_user_status FROM user_account WHERE user_id = NEW.user_id;
  IF v_user_status = 'suspended' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'A suspended user cannot write comments.';
  END IF;

  SELECT status INTO v_post_status FROM post WHERE post_id = NEW.post_id;
  IF v_post_status = 'draft' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Comments are only allowed on published posts.';
  END IF;
END$$
DELIMITER ;

-- ---------------------------------------------------------------------
-- TRIGGERS (business rule): the specialization is disjoint. A row in
-- reader / author / administrator is accepted only when the role of the
-- user says so, therefore a user can be in one subclass table only.
-- ---------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_reader_before_insert;
DROP TRIGGER IF EXISTS trg_author_before_insert;
DROP TRIGGER IF EXISTS trg_administrator_before_insert;

DELIMITER $$
CREATE TRIGGER trg_reader_before_insert
BEFORE INSERT ON reader
FOR EACH ROW
BEGIN
  IF (SELECT role FROM user_account WHERE user_id = NEW.user_id) <> 'reader' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Only a user with the role reader can have a reader row.';
  END IF;
END$$

CREATE TRIGGER trg_author_before_insert
BEFORE INSERT ON author
FOR EACH ROW
BEGIN
  IF (SELECT role FROM user_account WHERE user_id = NEW.user_id) <> 'author' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Only a user with the role author can have an author row.';
  END IF;
END$$

CREATE TRIGGER trg_administrator_before_insert
BEFORE INSERT ON administrator
FOR EACH ROW
BEGIN
  IF (SELECT role FROM user_account WHERE user_id = NEW.user_id) <> 'admin' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Only a user with the role admin can have an administrator row.';
  END IF;
END$$
DELIMITER ;

-- ---------------------------------------------------------------------
-- TRIGGERS (audit log): every moderation action is recorded.
-- The application tells the database who is acting and why with two
-- session variables, set in the same connection before the action:
--     SET @app_user_id = <id of the administrator>, @app_reason = <text>;
-- If they are not set (a change made directly in MySQL), admin_id stays
-- NULL and db_user shows which MySQL account made the change.
-- admin_id is a foreign key to administrator, so a non-administrator id
-- makes the INSERT fail and the DELETE / UPDATE fails with it.
-- ---------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_post_after_delete;
DROP TRIGGER IF EXISTS trg_comment_after_delete;
DROP TRIGGER IF EXISTS trg_user_after_update;

DELIMITER $$
CREATE TRIGGER trg_post_after_delete
AFTER DELETE ON post
FOR EACH ROW
BEGIN
  INSERT INTO audit_log (admin_id, action, target_user_id, post_id, comment_no,
                         reason, snapshot, db_user)
  VALUES (@app_user_id, 'REMOVE_POST', OLD.author_id, OLD.post_id, NULL,
          COALESCE(@app_reason, 'Direct database change'),
          OLD.title, USER());
END$$

CREATE TRIGGER trg_comment_after_delete
AFTER DELETE ON post_comment
FOR EACH ROW
BEGIN
  INSERT INTO audit_log (admin_id, action, target_user_id, post_id, comment_no,
                         reason, snapshot, db_user)
  VALUES (@app_user_id, 'REMOVE_COMMENT', OLD.user_id, OLD.post_id, OLD.comment_no,
          COALESCE(@app_reason, 'Direct database change'),
          LEFT(OLD.body, 255), USER());
END$$

CREATE TRIGGER trg_user_after_update
AFTER UPDATE ON user_account
FOR EACH ROW
BEGIN
  IF NEW.status <> OLD.status THEN
    INSERT INTO audit_log (admin_id, action, target_user_id, post_id, comment_no,
                           reason, snapshot, db_user)
    VALUES (@app_user_id,
            IF(NEW.status = 'suspended', 'SUSPEND_USER', 'REACTIVATE_USER'),
            NEW.user_id, NULL, NULL,
            COALESCE(@app_reason, 'Direct database change'),
            NEW.username, USER());
  END IF;
END$$
DELIMITER ;
