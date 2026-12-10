SELECT u.display_name AS administrator, ad.staff_title,
       SUM(al.action = 'REMOVE_POST')     AS posts_removed,
       SUM(al.action = 'REMOVE_COMMENT')  AS comments_removed,
       SUM(al.action = 'SUSPEND_USER')    AS users_suspended,
       SUM(al.action = 'REACTIVATE_USER') AS users_reactivated,
       COUNT(*)                           AS total_actions
FROM audit_log al
JOIN administrator ad ON ad.user_id = al.admin_id
JOIN user_account u   ON u.user_id  = ad.user_id
GROUP BY ad.user_id, u.display_name, ad.staff_title
ORDER BY total_actions DESC;
