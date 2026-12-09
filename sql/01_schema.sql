-- =====================================================================
-- SE 2230 Database Systems - Term Project (Project 9.1: blogging platform)
-- Dogukan Mete Urker - 24070006082 - Section 2
--
-- 01_schema.sql : database, tables and every declarative constraint
-- Target        : MySQL 8.0.16 or later (CHECK constraints are enforced)
-- Run order     : 01_schema -> 02_data -> 03_queries -> 04_objects -> 05_roles
-- This script is re-runnable: it drops and re-creates the database.
-- =====================================================================

DROP DATABASE IF EXISTS se2230_blog;
CREATE DATABASE se2230_blog
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;
USE se2230_blog;

-- ---------------------------------------------------------------------
-- USER (superclass of the specialization reader / author / administrator)
-- "role" is the type attribute of the disjoint, total specialization.
-- ---------------------------------------------------------------------
CREATE TABLE user_account (
  user_id        INT           NOT NULL AUTO_INCREMENT,
  username       VARCHAR(30)   NOT NULL,
  email          VARCHAR(120)  NOT NULL,
  password_hash  VARCHAR(255)  NOT NULL,
  display_name   VARCHAR(60)   NOT NULL,
  role           ENUM('reader','author','admin') NOT NULL,
  status         ENUM('active','suspended')      NOT NULL DEFAULT 'active',
  created_at     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_user_account PRIMARY KEY (user_id),
  CONSTRAINT uq_user_username UNIQUE (username),
  CONSTRAINT uq_user_email    UNIQUE (email),
  CONSTRAINT ck_user_username CHECK (CHAR_LENGTH(username) >= 3
                                     AND username REGEXP '^[a-z0-9_]+$'),
  CONSTRAINT ck_user_email    CHECK (email LIKE '_%@_%._%'),
  -- an administrator account can never be suspended
  CONSTRAINT ck_user_admin_active CHECK (role <> 'admin' OR status = 'active')
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- CATEGORY and TAG
-- ---------------------------------------------------------------------
CREATE TABLE category (
  category_id  INT           NOT NULL AUTO_INCREMENT,
  name         VARCHAR(40)   NOT NULL,
  description  VARCHAR(200)  NOT NULL,
  CONSTRAINT pk_category PRIMARY KEY (category_id),
  CONSTRAINT uq_category_name UNIQUE (name)
) ENGINE = InnoDB;

CREATE TABLE tag (
  tag_id  INT          NOT NULL AUTO_INCREMENT,
  name    VARCHAR(30)  NOT NULL,
  CONSTRAINT pk_tag PRIMARY KEY (tag_id),
  CONSTRAINT uq_tag_name UNIQUE (name),
  CONSTRAINT ck_tag_name CHECK (name REGEXP '^[a-z0-9][a-z0-9-]*$')
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- Specialization: one table per subclass, primary key = foreign key.
-- ---------------------------------------------------------------------
CREATE TABLE reader (
  user_id               INT      NOT NULL,
  favorite_category_id  INT      NULL,           -- relationship "prefers" (optional)
  weekly_digest         BOOLEAN  NOT NULL DEFAULT FALSE,
  CONSTRAINT pk_reader PRIMARY KEY (user_id),
  CONSTRAINT fk_reader_user FOREIGN KEY (user_id)
    REFERENCES user_account (user_id),
  CONSTRAINT fk_reader_category FOREIGN KEY (favorite_category_id)
    REFERENCES category (category_id)
) ENGINE = InnoDB;

CREATE TABLE author (
  user_id      INT           NOT NULL,
  bio          VARCHAR(500)  NOT NULL DEFAULT '',
  website_url  VARCHAR(200)  NULL,
  CONSTRAINT pk_author PRIMARY KEY (user_id),
  CONSTRAINT fk_author_user FOREIGN KEY (user_id)
    REFERENCES user_account (user_id),
  CONSTRAINT ck_author_website CHECK (website_url IS NULL
                                      OR website_url LIKE 'http://%'
                                      OR website_url LIKE 'https://%')
) ENGINE = InnoDB;

CREATE TABLE administrator (
  user_id       INT          NOT NULL,
  staff_title   VARCHAR(60)  NOT NULL,
  appointed_on  DATE         NOT NULL,
  CONSTRAINT pk_administrator PRIMARY KEY (user_id),
  CONSTRAINT fk_administrator_user FOREIGN KEY (user_id)
    REFERENCES user_account (user_id)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- POST : written by exactly one author, filed under exactly one category
-- ---------------------------------------------------------------------
CREATE TABLE post (
  post_id       INT           NOT NULL AUTO_INCREMENT,
  author_id     INT           NOT NULL,
  category_id   INT           NOT NULL,
  title         VARCHAR(150)  NOT NULL,
  body          TEXT          NOT NULL,
  status        ENUM('draft','published') NOT NULL DEFAULT 'draft',
  created_at    DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  published_at  DATETIME      NULL,
  CONSTRAINT pk_post PRIMARY KEY (post_id),
  CONSTRAINT uq_post_author_title UNIQUE (author_id, title),
  CONSTRAINT fk_post_author FOREIGN KEY (author_id)
    REFERENCES author (user_id),
  CONSTRAINT fk_post_category FOREIGN KEY (category_id)
    REFERENCES category (category_id),
  CONSTRAINT ck_post_title CHECK (CHAR_LENGTH(TRIM(title)) >= 3),
  -- a draft has no publication date, a published post must have one
  CONSTRAINT ck_post_published CHECK (
       (status = 'draft'     AND published_at IS NULL)
    OR (status = 'published' AND published_at IS NOT NULL)),
  CONSTRAINT ck_post_dates CHECK (updated_at >= created_at
    AND (published_at IS NULL OR published_at >= created_at))
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- POST_TAG : many-to-many relationship between post and tag
-- ---------------------------------------------------------------------
CREATE TABLE post_tag (
  post_id  INT  NOT NULL,
  tag_id   INT  NOT NULL,
  CONSTRAINT pk_post_tag PRIMARY KEY (post_id, tag_id),
  CONSTRAINT fk_post_tag_post FOREIGN KEY (post_id) REFERENCES post (post_id),
  CONSTRAINT fk_post_tag_tag  FOREIGN KEY (tag_id)  REFERENCES tag (tag_id)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- COMMENT : weak entity set, identified by its post + a discriminator.
-- A reply points to its parent with (post_id, parent_comment_no), so a
-- reply can only belong to the same post as the comment it answers.
-- No ON DELETE CASCADE on purpose: MySQL does not fire triggers for
-- cascaded rows, so a cascade would bypass the audit log.
-- ---------------------------------------------------------------------
CREATE TABLE post_comment (
  post_id            INT            NOT NULL,
  comment_no         INT            NOT NULL,
  user_id            INT            NOT NULL,
  parent_comment_no  INT            NULL,
  body               VARCHAR(1000)  NOT NULL,
  created_at         DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_post_comment PRIMARY KEY (post_id, comment_no),
  CONSTRAINT fk_comment_post FOREIGN KEY (post_id) REFERENCES post (post_id),
  CONSTRAINT fk_comment_user FOREIGN KEY (user_id) REFERENCES user_account (user_id),
  CONSTRAINT fk_comment_parent FOREIGN KEY (post_id, parent_comment_no)
    REFERENCES post_comment (post_id, comment_no),
  CONSTRAINT ck_comment_no     CHECK (comment_no >= 1),
  CONSTRAINT ck_comment_body   CHECK (CHAR_LENGTH(TRIM(body)) >= 1),
  -- a reply is always newer than the comment it answers
  CONSTRAINT ck_comment_parent CHECK (parent_comment_no IS NULL
                                      OR parent_comment_no < comment_no)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- FOLLOWS : many-to-many relationship user -> author, with its own
-- attribute followed_at.
-- ---------------------------------------------------------------------
CREATE TABLE follows (
  follower_id  INT       NOT NULL,
  author_id    INT       NOT NULL,
  followed_at  DATETIME  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_follows PRIMARY KEY (follower_id, author_id),
  CONSTRAINT fk_follows_follower FOREIGN KEY (follower_id)
    REFERENCES user_account (user_id),
  CONSTRAINT fk_follows_author FOREIGN KEY (author_id)
    REFERENCES author (user_id),
  CONSTRAINT ck_follows_not_self CHECK (follower_id <> author_id)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- POST_LIKE and BOOKMARK : many-to-many relationships user <-> post
-- ---------------------------------------------------------------------
CREATE TABLE post_like (
  user_id   INT       NOT NULL,
  post_id   INT       NOT NULL,
  liked_at  DATETIME  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_post_like PRIMARY KEY (user_id, post_id),
  CONSTRAINT fk_like_user FOREIGN KEY (user_id) REFERENCES user_account (user_id),
  CONSTRAINT fk_like_post FOREIGN KEY (post_id) REFERENCES post (post_id)
) ENGINE = InnoDB;

CREATE TABLE bookmark (
  user_id   INT       NOT NULL,
  post_id   INT       NOT NULL,
  saved_at  DATETIME  NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_bookmark PRIMARY KEY (user_id, post_id),
  CONSTRAINT fk_bookmark_user FOREIGN KEY (user_id) REFERENCES user_account (user_id),
  CONSTRAINT fk_bookmark_post FOREIGN KEY (post_id) REFERENCES post (post_id)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- AUDIT_LOG : one row per moderation action. Rows are written only by
-- the triggers in 04_objects.sql. post_id / comment_no have no foreign
-- key because the post or comment they describe no longer exists.
-- admin_id is NULL when the change was made outside the application
-- (db_user then tells which MySQL account did it).
-- ---------------------------------------------------------------------
CREATE TABLE audit_log (
  log_id          INT           NOT NULL AUTO_INCREMENT,
  logged_at       DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  admin_id        INT           NULL,
  action          ENUM('REMOVE_POST','REMOVE_COMMENT',
                       'SUSPEND_USER','REACTIVATE_USER') NOT NULL,
  target_user_id  INT           NOT NULL,
  post_id         INT           NULL,
  comment_no      INT           NULL,
  reason          VARCHAR(255)  NOT NULL,
  snapshot        VARCHAR(255)  NULL,
  db_user         VARCHAR(120)  NOT NULL,
  CONSTRAINT pk_audit_log PRIMARY KEY (log_id),
  CONSTRAINT fk_audit_admin FOREIGN KEY (admin_id)
    REFERENCES administrator (user_id),
  CONSTRAINT fk_audit_target FOREIGN KEY (target_user_id)
    REFERENCES user_account (user_id),
  CONSTRAINT ck_audit_reason CHECK (CHAR_LENGTH(TRIM(reason)) >= 5),
  CONSTRAINT ck_audit_target CHECK (
       (action = 'REMOVE_POST'    AND post_id IS NOT NULL AND comment_no IS NULL)
    OR (action = 'REMOVE_COMMENT' AND post_id IS NOT NULL AND comment_no IS NOT NULL)
    OR (action IN ('SUSPEND_USER','REACTIVATE_USER')
        AND post_id IS NULL AND comment_no IS NULL))
) ENGINE = InnoDB;
