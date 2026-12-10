SELECT p.post_id, p.title, u.display_name AS author
FROM tag t
JOIN post_tag pt    ON pt.tag_id  = t.tag_id
JOIN post p         ON p.post_id  = pt.post_id
JOIN user_account u ON u.user_id  = p.author_id
WHERE t.name = 'sql'
  AND p.status = 'published'
ORDER BY p.post_id;
