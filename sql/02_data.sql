-- =====================================================================
-- SE 2230 Term Project - blogging platform
-- 02_data.sql : sample data
--
-- Hand-written rows : users, categories, tags, posts, post tags, audit log
-- Generated rows    : comments (recursive CTE), likes, follows, bookmarks
-- The generated rows use CRC32() as a deterministic "random" number, so
-- every rebuild produces exactly the same data.
-- Every sample account has the password  demo1234  (stored only as a hash).
-- Run after 01_schema.sql and before 04_objects.sql.
-- =====================================================================

USE se2230_blog;
SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- 1. Users: 4 administrators (1-4), 24 authors (5-28), 32 readers (29-60)
-- ---------------------------------------------------------------------
SET @demo_hash = 'pbkdf2:sha256:1000000$TpUW6yHzufmNN85u$b18f3d53f32872036499bcb141a2a197cf74f4a996a738c39fa3a89b147d7b39';

INSERT INTO user_account (user_id, username, email, password_hash, display_name, role) VALUES
  ( 1, 'dogukan',        'dogukan@example.com',        @demo_hash, 'Doğukan Ürker',   'admin'),
  ( 2, 'selin_aydin',    'selin.aydin@example.com',    @demo_hash, 'Selin Aydın',     'admin'),
  ( 3, 'kerem_tan',      'kerem.tan@example.com',      @demo_hash, 'Kerem Tan',       'admin'),
  ( 4, 'nazli_ozer',     'nazli.ozer@example.com',     @demo_hash, 'Nazlı Özer',      'admin'),
  ( 5, 'ayse_yilmaz',    'ayse.yilmaz@example.com',    @demo_hash, 'Ayşe Yılmaz',     'author'),
  ( 6, 'can_demir',      'can.demir@example.com',      @demo_hash, 'Can Demir',       'author'),
  ( 7, 'elif_kaya',      'elif.kaya@example.com',      @demo_hash, 'Elif Kaya',       'author'),
  ( 8, 'burak_sahin',    'burak.sahin@example.com',    @demo_hash, 'Burak Şahin',     'author'),
  ( 9, 'zeynep_arslan',  'zeynep.arslan@example.com',  @demo_hash, 'Zeynep Arslan',   'author'),
  (10, 'emre_celik',     'emre.celik@example.com',     @demo_hash, 'Emre Çelik',      'author'),
  (11, 'deniz_koc',      'deniz.koc@example.com',      @demo_hash, 'Deniz Koç',       'author'),
  (12, 'merve_aksoy',    'merve.aksoy@example.com',    @demo_hash, 'Merve Aksoy',     'author'),
  (13, 'onur_polat',     'onur.polat@example.com',     @demo_hash, 'Onur Polat',      'author'),
  (14, 'irem_dogan',     'irem.dogan@example.com',     @demo_hash, 'İrem Doğan',      'author'),
  (15, 'tolga_erdem',    'tolga.erdem@example.com',    @demo_hash, 'Tolga Erdem',     'author'),
  (16, 'gizem_yildiz',   'gizem.yildiz@example.com',   @demo_hash, 'Gizem Yıldız',    'author'),
  (17, 'baris_ozkan',    'baris.ozkan@example.com',    @demo_hash, 'Barış Özkan',     'author'),
  (18, 'ceren_kurt',     'ceren.kurt@example.com',     @demo_hash, 'Ceren Kurt',      'author'),
  (19, 'alp_gunes',      'alp.gunes@example.com',      @demo_hash, 'Alp Güneş',       'author'),
  (20, 'sarah_miller',   'sarah.miller@example.com',   @demo_hash, 'Sarah Miller',    'author'),
  (21, 'james_carter',   'james.carter@example.com',   @demo_hash, 'James Carter',    'author'),
  (22, 'lina_haddad',    'lina.haddad@example.com',    @demo_hash, 'Lina Haddad',     'author'),
  (23, 'marco_rossi',    'marco.rossi@example.com',    @demo_hash, 'Marco Rossi',     'author'),
  (24, 'yuki_tanaka',    'yuki.tanaka@example.com',    @demo_hash, 'Yuki Tanaka',     'author'),
  (25, 'pelin_tekin',    'pelin.tekin@example.com',    @demo_hash, 'Pelin Tekin',     'author'),
  (26, 'ozan_bulut',     'ozan.bulut@example.com',     @demo_hash, 'Ozan Bulut',      'author'),
  (27, 'defne_acar',     'defne.acar@example.com',     @demo_hash, 'Defne Acar',      'author'),
  (28, 'hakan_sezer',    'hakan.sezer@example.com',    @demo_hash, 'Hakan Sezer',     'author'),
  (29, 'ece_turan',      'ece.turan@example.com',      @demo_hash, 'Ece Turan',       'reader'),
  (30, 'mehmet_oz',      'mehmet.oz@example.com',      @demo_hash, 'Mehmet Öz',       'reader'),
  (31, 'seda_kilic',     'seda.kilic@example.com',     @demo_hash, 'Seda Kılıç',      'reader'),
  (32, 'kaan_yucel',     'kaan.yucel@example.com',     @demo_hash, 'Kaan Yücel',      'reader'),
  (33, 'buse_aydin',     'buse.aydin@example.com',     @demo_hash, 'Buse Aydın',      'reader'),
  (34, 'arda_simsek',    'arda.simsek@example.com',    @demo_hash, 'Arda Şimşek',     'reader'),
  (35, 'melis_cakir',    'melis.cakir@example.com',    @demo_hash, 'Melis Çakır',     'reader'),
  (36, 'utku_bayram',    'utku.bayram@example.com',    @demo_hash, 'Utku Bayram',     'reader'),
  (37, 'nisa_ates',      'nisa.ates@example.com',      @demo_hash, 'Nisa Ateş',       'reader'),
  (38, 'berk_ozturk',    'berk.ozturk@example.com',    @demo_hash, 'Berk Öztürk',     'reader'),
  (39, 'ilayda_sen',     'ilayda.sen@example.com',     @demo_hash, 'İlayda Şen',      'reader'),
  (40, 'cem_karaman',    'cem.karaman@example.com',    @demo_hash, 'Cem Karaman',     'reader'),
  (41, 'damla_uysal',    'damla.uysal@example.com',    @demo_hash, 'Damla Uysal',     'reader'),
  (42, 'efe_yavuz',      'efe.yavuz@example.com',      @demo_hash, 'Efe Yavuz',       'reader'),
  (43, 'sude_korkmaz',   'sude.korkmaz@example.com',   @demo_hash, 'Sude Korkmaz',    'reader'),
  (44, 'yigit_aslan',    'yigit.aslan@example.com',    @demo_hash, 'Yiğit Aslan',     'reader'),
  (45, 'ezgi_bozkurt',   'ezgi.bozkurt@example.com',   @demo_hash, 'Ezgi Bozkurt',    'reader'),
  (46, 'mustafa_eren',   'mustafa.eren@example.com',   @demo_hash, 'Mustafa Eren',    'reader'),
  (47, 'naz_guler',      'naz.guler@example.com',      @demo_hash, 'Naz Güler',       'reader'),
  (48, 'tuna_isik',      'tuna.isik@example.com',      @demo_hash, 'Tuna Işık',       'reader'),
  (49, 'anna_schmidt',   'anna.schmidt@example.com',   @demo_hash, 'Anna Schmidt',    'reader'),
  (50, 'lucas_martin',   'lucas.martin@example.com',   @demo_hash, 'Lucas Martin',    'reader'),
  (51, 'sofia_garcia',   'sofia.garcia@example.com',   @demo_hash, 'Sofia Garcia',    'reader'),
  (52, 'noah_wilson',    'noah.wilson@example.com',    @demo_hash, 'Noah Wilson',     'reader'),
  (53, 'emma_brown',     'emma.brown@example.com',     @demo_hash, 'Emma Brown',      'reader'),
  (54, 'omar_farouk',    'omar.farouk@example.com',    @demo_hash, 'Omar Farouk',     'reader'),
  (55, 'mia_novak',      'mia.novak@example.com',      @demo_hash, 'Mia Novak',       'reader'),
  (56, 'leo_fischer',    'leo.fischer@example.com',    @demo_hash, 'Leo Fischer',     'reader'),
  (57, 'hira_khan',      'hira.khan@example.com',      @demo_hash, 'Hira Khan',       'reader'),
  (58, 'ali_riza_tunc',  'ali.riza.tunc@example.com',  @demo_hash, 'Ali Rıza Tunç',   'reader'),
  (59, 'gamze_ucar',     'gamze.ucar@example.com',     @demo_hash, 'Gamze Uçar',      'reader'),
  (60, 'volkan_er',      'volkan.er@example.com',      @demo_hash, 'Volkan Er',       'reader');

-- registration dates: spread between January and September 2026
UPDATE user_account
SET created_at = TIMESTAMP('2026-01-05 09:00:00')
               + INTERVAL (user_id * 4) DAY
               + INTERVAL (CRC32(username) % 600) MINUTE;

-- three accounts are suspended (the audit log below explains why)
UPDATE user_account SET status = 'suspended' WHERE user_id IN (28, 46, 56);

-- ---------------------------------------------------------------------
-- 2. Categories (20) and tags (30)
-- ---------------------------------------------------------------------
INSERT INTO category (category_id, name, description) VALUES
  ( 1, 'Databases',             'Design, SQL, normalization and everything that stores data.'),
  ( 2, 'Web Development',       'Front-end, back-end and the glue in between.'),
  ( 3, 'Machine Learning',      'Models, evaluation and running them on real hardware.'),
  ( 4, 'Programming Languages', 'Languages, type systems and how we use them.'),
  ( 5, 'DevOps',                'Containers, servers and keeping things running.'),
  ( 6, 'Security',              'Attacks, defences and good habits.'),
  ( 7, 'Mobile',                'Apps for phones and tablets.'),
  ( 8, 'Open Source',           'Contributing to and maintaining public projects.'),
  ( 9, 'Career',                'Internships, interviews and working life.'),
  (10, 'Student Life',          'University, exams and campus stories.'),
  (11, 'Productivity',          'Habits and tools for getting things done.'),
  (12, 'Design',                'Typography, layout and interface design.'),
  (13, 'Hardware',              'Computers, parts and builds.'),
  (14, 'Gaming',                'Games old and new.'),
  (15, 'Travel',                'Places worth the trip.'),
  (16, 'Food',                  'Cooking and eating well.'),
  (17, 'Books',                 'Reading notes and recommendations.'),
  (18, 'Music',                 'Listening, playing and playlists.'),
  (19, 'Photography',           'Cameras, phones and pictures.'),
  (20, 'Science',               'How the world works, explained simply.');

INSERT INTO tag (tag_id, name) VALUES
  ( 1, 'sql'),          ( 2, 'mysql'),        ( 3, 'normalization'), ( 4, 'indexing'),
  ( 5, 'transactions'), ( 6, 'python'),       ( 7, 'flask'),         ( 8, 'javascript'),
  ( 9, 'react'),        (10, 'css'),          (11, 'llm'),           (12, 'benchmarks'),
  (13, 'gpu'),          (14, 'linux'),        (15, 'docker'),        (16, 'git'),
  (17, 'testing'),      (18, 'security'),     (19, 'performance'),   (20, 'beginners'),
  (21, 'tutorial'),     (22, 'opinion'),      (23, 'career-advice'), (24, 'university'),
  (25, 'izmir'),        (26, 'coffee'),       (27, 'review'),        (28, 'tools'),
  (29, 'self-hosting'), (30, 'open-source');

-- ---------------------------------------------------------------------
-- 3. Subclass rows (every user is in exactly one subclass table)
-- ---------------------------------------------------------------------
INSERT INTO administrator (user_id, staff_title, appointed_on) VALUES
  (1, 'Head moderator',    '2026-01-10'),
  (2, 'Moderator',         '2026-02-01'),
  (3, 'Moderator',         '2026-03-15'),
  (4, 'Community manager', '2026-04-20');

INSERT INTO author (user_id, bio, website_url) VALUES
  ( 5, 'Database engineer. Writes about schema design and SQL that survives production.', 'https://example.com/ayse'),
  ( 6, 'Full-stack developer who likes small frameworks and boring technology.',          'https://example.com/can'),
  ( 7, 'Runs language models on consumer hardware and measures everything.',              'https://example.com/elif'),
  ( 8, 'Keeps servers alive. Containers, home labs and too many YAML files.',             NULL),
  ( 9, 'Software engineering student writing about internships and first jobs.',          NULL),
  (10, 'Python developer. Interested in type systems and readable code.',                 'https://example.com/emre'),
  (11, 'Weekend traveller, weekday accountant.',                                          NULL),
  (12, 'Eats her way through İzmir and writes it down.',                                  'https://example.com/merve'),
  (13, 'Security researcher. Breaks things politely.',                                    NULL),
  (14, 'Third-year student at Yaşar University.',                                         NULL),
  (15, 'Builds PCs for friends and never for himself.',                                   NULL),
  (16, 'Designer who believes most interfaces need less of everything.',                  'https://example.com/gizem'),
  (17, 'Open source contributor, mostly documentation.',                                  NULL),
  (18, 'Reads more than she codes.',                                                      NULL),
  (19, '',                                                                                NULL),
  (20, 'Writes about calm ways of working.',                                              'https://example.com/sarah'),
  (21, 'Plays games that are older than he is.',                                          NULL),
  (22, 'Science journalist.',                                                             NULL),
  (23, 'Cook from Rome living in İzmir.',                                                 NULL),
  (24, 'Photographer. One phone, no lenses.',                                             'https://example.com/yuki'),
  (25, 'Music teacher.',                                                                  NULL),
  (26, '',                                                                                NULL),
  (27, '',                                                                                NULL),
  (28, '',                                                                                NULL);

-- readers: 3 out of 4 have a favourite category, 1 out of 3 gets the weekly digest
INSERT INTO reader (user_id, favorite_category_id, weekly_digest)
SELECT user_id,
       CASE WHEN user_id % 4 = 0 THEN NULL ELSE 1 + CRC32(username) % 20 END,
       user_id % 3 = 0
FROM user_account
WHERE role = 'reader';

-- ---------------------------------------------------------------------
-- 4. Posts: 30 published + 6 drafts. The ids 7, 19, 23 and 31 are missing
--    on purpose: those posts were removed by moderators (see audit log).
-- ---------------------------------------------------------------------
INSERT INTO post (post_id, author_id, category_id, title, body, status, created_at, updated_at, published_at) VALUES
( 1,  5,  1, 'Why every table needs a primary key',
 'A table without a primary key is a list of rows that you can not point at. You can not update one row safely, you can not reference it from another table, and duplicates creep in the first time an import runs twice.\n\nPick the key when you create the table, not after the first bug report. A surrogate id is fine, but also declare the natural key as UNIQUE so the database keeps protecting it.',
 'published', '2026-09-01 20:10:00', '2026-09-02 09:00:00', '2026-09-02 09:00:00'),
( 2,  5,  1, 'BCNF explained with a blog schema',
 'Boyce-Codd normal form has one rule: for every functional dependency X -> Y that holds in a table, X must be a superkey. If something that is not a key decides another column, that fact is stored once per row instead of once, and it will go out of sync.\n\nTake a sheet with post_id, post_title and comment text in one row. post_id decides post_title, but post_id is not a key of the sheet, so the title repeats for every comment. Split the sheet on that dependency and the repetition is gone.',
 'published', '2026-09-08 18:30:00', '2026-09-09 10:15:00', '2026-09-09 10:15:00'),
( 3,  6,  2, 'Building a small blog with Flask',
 'Flask gives you routing, templates and nothing else, which is exactly why it is good for learning. In an afternoon you can have posts, a login form and comments.\n\nKeep the SQL in plain parameterized queries first. You learn more from writing the JOIN yourself than from an ORM that hides it.',
 'published', '2026-09-09 21:00:00', '2026-09-10 12:00:00', '2026-09-10 12:00:00'),
( 4,  7,  3, 'Running language models on a 12 GB graphics card',
 'Twelve gigabytes is not much, but it is enough for a surprising number of open models if you pick the right quantization. The trick is to measure, not to guess: load the model, look at the memory in use, and move layers until it fits.\n\nSpeed matters less than people think. A model that answers correctly at 20 tokens per second beats a fast one that is wrong.',
 'published', '2026-09-11 22:40:00', '2026-09-12 08:30:00', '2026-09-12 08:30:00'),
( 5,  8,  5, 'Docker Compose for people who hate YAML',
 'You only need five keys to be productive: image, ports, volumes, environment and restart. Everything else can wait until you have a real problem.\n\nOne compose file per service, one folder per compose file. Future you will be grateful.',
 'published', '2026-09-13 19:00:00', '2026-09-14 09:45:00', '2026-09-14 09:45:00'),
( 6,  9,  9, 'What I learned in my first internship',
 'Nobody expects an intern to know everything. They expect you to ask questions early, write down the answers and not break production twice in the same way.\n\nThe most useful habit was a daily note: what I did, what blocked me, what I will do tomorrow.',
 'published', '2026-09-14 23:10:00', '2026-09-15 11:20:00', '2026-09-15 11:20:00'),
( 8,  5,  1, 'Indexes are not magic',
 'An index is a sorted copy of some columns. It makes lookups on those columns fast and makes every insert a little slower. That is the whole trade.\n\nRun EXPLAIN before and after you add one. If the plan does not change, the index is only costing you disk space.',
 'published', '2026-09-17 20:00:00', '2026-09-18 09:10:00', '2026-09-18 09:10:00'),
( 9, 10,  4, 'Python type hints, one year later',
 'I added type hints to a 20 000 line code base last year. The bugs they caught were boring ones: None where a string was expected, a list where a single item was expected. Boring bugs are still bugs.\n\nStart with function signatures. Do not try to type every local variable.',
 'published', '2026-09-19 18:20:00', '2026-09-20 10:00:00', '2026-09-20 10:00:00'),
(10, 11, 15, 'A weekend in Alaçatı',
 'Go in late September, when the wind is still warm and the streets are empty again. Rent a bicycle, have breakfast for two hours and do not make a plan.\n\nThe stone houses are the photographs everyone takes. The windmills at sunset are the ones worth keeping.',
 'published', '2026-09-21 21:30:00', '2026-09-22 09:30:00', '2026-09-22 09:30:00'),
(11, 12, 16, 'The best boyoz in İzmir',
 'Boyoz is breakfast, and it is eaten standing up with a boiled egg and tea. The good bakeries sell out before ten.\n\nMy three favourites are all within walking distance of the Kemeraltı bazaar. Go early, go hungry.',
 'published', '2026-09-24 20:15:00', '2026-09-25 08:00:00', '2026-09-25 08:00:00'),
(12,  6,  2, 'Parameterized queries, or how not to get hacked',
 'Never build SQL by gluing strings together. The moment user input becomes part of the statement text, the user is writing your query.\n\nWith placeholders the statement and the values travel separately. The classic injection text with its quotes and its OR is then just a strange string that matches nothing.',
 'published', '2026-09-26 19:40:00', '2026-09-27 10:30:00', '2026-09-27 10:30:00'),
(13, 13,  6, 'SQL injection in 2026 is still a thing',
 'Every year the same bug is in the top ten list, and every year a new framework promises that it is solved. It is solved only in the code that uses the framework correctly.\n\nSearch your project for string formatting next to the word SELECT. That is where it hides.',
 'published', '2026-09-29 22:00:00', '2026-09-30 09:00:00', '2026-09-30 09:00:00'),
(14, 14, 10, 'Surviving finals week at Yaşar',
 'The library fills up by nine, so the empty classrooms in the engineering building are the real study rooms. Bring a power strip and you will make friends.\n\nSleep is not optional. A tired brain reads the same page three times.',
 'published', '2026-10-01 23:30:00', '2026-10-02 10:10:00', '2026-10-02 10:10:00'),
(15, 15, 13, 'Is a used RTX 3060 still worth it?',
 'For games at 1080p, yes. For local language models it is the cheapest card with twelve gigabytes of memory, and memory is what decides which models you can load.\n\nBuy from someone who can show it running. Check the fans and the temperatures under load.',
 'published', '2026-10-03 18:00:00', '2026-10-04 09:20:00', '2026-10-04 09:20:00'),
(16,  7,  3, 'Benchmarks lie, and what to do about it',
 'A single score hides the settings that produced it: the prompt format, the sampling temperature, the number of attempts. Change one and the ranking changes.\n\nPublish the configuration next to the number, run the vendor settings, and repeat the run. If two runs disagree by more than the gap between two models, you have no result.',
 'published', '2026-10-05 21:10:00', '2026-10-06 08:40:00', '2026-10-06 08:40:00'),
(17, 16, 12, 'Less is more: designing a quiet blog',
 'Most pages are improved by removing something. Take away the borders, then the shadows, then the second typeface, and see what the content can carry on its own.\n\nTypography is the interface. If the text is comfortable to read, most of the design is already done.',
 'published', '2026-10-07 20:20:00', '2026-10-08 10:00:00', '2026-10-08 10:00:00'),
(18,  5,  1, 'Transactions and the day I lost 200 rows',
 'The script deleted the child rows, then crashed before it deleted the parent. Half of the work was done and nobody could tell which half.\n\nA transaction makes the steps one unit: either all of them are stored or none of them. Start it, do the work, commit at the end, and roll back in the error handler. That is all it takes.',
 'published', '2026-10-09 19:30:00', '2026-10-10 09:15:00', '2026-10-10 09:15:00'),
(20, 17,  8, 'My first pull request',
 'It was a typo fix in the documentation, and it took me two days to dare to open it. The maintainer merged it in ten minutes and said thanks.\n\nStart small. Documentation is real work and every project needs more of it.',
 'published', '2026-10-12 22:10:00', '2026-10-13 11:00:00', '2026-10-13 11:00:00'),
(21, 18, 17, 'Three database books worth your time',
 'Database System Concepts for the theory, a good SQL cookbook for daily work, and one book about how storage engines are built. Read them in that order.\n\nDo the exercises with a real database open. Normalization only makes sense once you have seen the anomalies happen.',
 'published', '2026-10-14 20:00:00', '2026-10-15 09:30:00', '2026-10-15 09:30:00'),
(22, 20, 11, 'A plain text to-do list that works',
 'One file, one line per task, newest at the top. No app, no sync problems, no subscription.\n\nThe rule that makes it work: every morning, delete what you will never do. A short honest list beats a long hopeful one.',
 'published', '2026-10-16 18:45:00', '2026-10-17 08:50:00', '2026-10-17 08:50:00'),
(24, 21, 14, 'Why I still play old strategy games',
 'They start in two seconds, they run on anything, and the rules fit in your head. Limits made the designers careful.\n\nNew games are bigger. I am not sure they are deeper.',
 'published', '2026-10-19 21:40:00', '2026-10-20 12:10:00', '2026-10-20 12:10:00'),
(25, 22, 20, 'How vaccines are tested, briefly',
 'Three phases: first safety in a few dozen people, then dose and immune response in hundreds, then real protection in thousands, half of whom get a placebo.\n\nThe last phase is slow because you have to wait for people to meet the disease in normal life.',
 'published', '2026-10-21 19:20:00', '2026-10-22 09:00:00', '2026-10-22 09:00:00'),
(26, 23, 16, 'Real carbonara has four ingredients',
 'Guanciale, pecorino, eggs and black pepper. No cream, no garlic, no parsley.\n\nTake the pan off the heat before the eggs go in. The pasta cooks them, not the stove.',
 'published', '2026-10-24 20:30:00', '2026-10-25 11:30:00', '2026-10-25 11:30:00'),
(27, 24, 19, 'Street photography with a phone',
 'Nobody notices a phone, which makes it the best street camera ever made. Hold it low, keep walking and take more pictures than you think you need.\n\nEdit hard. One good frame a day is a great day.',
 'published', '2026-10-27 22:00:00', '2026-10-28 10:20:00', '2026-10-28 10:20:00'),
(28,  6,  2, 'CSS you can actually remember',
 'Flexbox for one direction, grid for two, and custom properties for every colour. That covers almost every layout I have built this year.\n\nWrite less CSS by choosing fewer sizes. A scale of five spacings is enough.',
 'published', '2026-10-31 19:00:00', '2026-11-01 09:40:00', '2026-11-01 09:40:00'),
(29,  8,  5, 'Self-hosting on a small home server',
 'An old desktop in a cupboard runs my DNS filter, my blog and my backups. It costs less electricity than a light bulb.\n\nThe hard part is not the setup. It is writing down what you did so you can repeat it in a year.',
 'published', '2026-11-02 21:15:00', '2026-11-03 08:30:00', '2026-11-03 08:30:00'),
(30,  9,  9, 'How to read a job posting',
 'The first three requirements are real. The rest is a wish list written by a committee.\n\nIf you match half of it and the work sounds interesting, apply. Let them decide.',
 'published', '2026-11-04 20:00:00', '2026-11-05 10:00:00', '2026-11-05 10:00:00'),
(32, 10,  4, 'Recursion, explained with comment threads',
 'A reply is a comment whose parent is another comment. To print a thread you print a comment, then print its replies the same way. That sentence is the whole algorithm.\n\nSQL can do it too: a recursive common table expression starts from the top-level comments and joins the table to itself until no replies are left.',
 'published', '2026-11-07 18:30:00', '2026-11-08 09:00:00', '2026-11-08 09:00:00'),
(33,  7,  3, 'Small models are underrated',
 'A two billion parameter model can label a six hour video frame by frame on one consumer card overnight. No large model does that for the same money.\n\nUse the small model for the thousand easy decisions and keep the large one for the ten hard ones.',
 'published', '2026-11-10 22:20:00', '2026-11-11 08:45:00', '2026-11-11 08:45:00'),
(34,  5,  1, 'Views: the cheapest security feature',
 'A view is a saved SELECT. Grant a user the view instead of the table and the columns you left out do not exist for them.\n\nIt costs one statement and no application code. Hide the password hashes first.',
 'published', '2026-11-13 19:50:00', '2026-11-14 09:05:00', '2026-11-14 09:05:00'),
(35,  5,  1, 'Stored procedures: love or hate?',
 'Notes so far: they keep rules next to the data, but they are harder to test and to version. Need a fair example for both sides.',
 'draft', '2026-11-16 20:00:00', '2026-11-16 20:00:00', NULL),
(36,  6,  2, 'Notes on server-side rendering',
 'Outline: why the first page load matters, what the server already knows, when JavaScript is still needed.',
 'draft', '2026-11-17 21:30:00', '2026-11-17 21:30:00', NULL),
(37, 11, 15, 'Packing list for Cappadocia',
 'Warm jacket for the balloon morning, good shoes, and a power bank. To do: add the hotel notes.',
 'draft', '2026-11-18 19:10:00', '2026-11-18 19:10:00', NULL),
(38, 12, 16, 'Winter soups',
 'Lentil, tarhana and a third one that I still have to test this weekend.',
 'draft', '2026-11-19 18:00:00', '2026-11-19 18:00:00', NULL),
(39, 15, 13, 'Building a quiet PC',
 'Big slow fans, a case with foam, and a power supply that stops its fan at low load. Measurements are missing.',
 'draft', '2026-11-20 22:00:00', '2026-11-20 22:00:00', NULL),
(40, 25, 18, 'Playlists for studying',
 'No lyrics, steady tempo, at least one hour long. List of albums to add.',
 'draft', '2026-11-21 20:40:00', '2026-11-21 20:40:00', NULL);

-- ---------------------------------------------------------------------
-- 5. Post tags (many-to-many)
-- ---------------------------------------------------------------------
INSERT INTO post_tag (post_id, tag_id) VALUES
  ( 1, 1), ( 1, 20), ( 1, 21),
  ( 2, 1), ( 2, 3),  ( 2, 21),
  ( 3, 6), ( 3, 7),  ( 3, 20), ( 3, 21),
  ( 4, 11), ( 4, 13), ( 4, 19),
  ( 5, 15), ( 5, 14), ( 5, 28),
  ( 6, 23), ( 6, 24),
  ( 8, 1), ( 8, 2),  ( 8, 4),  ( 8, 19),
  ( 9, 6), ( 9, 17), ( 9, 22),
  (10, 25),
  (11, 25), (11, 27),
  (12, 1), (12, 6),  (12, 18), (12, 21),
  (13, 1), (13, 18), (13, 22),
  (14, 24), (14, 26),
  (15, 13), (15, 27),
  (16, 11), (16, 12), (16, 22),
  (17, 10), (17, 22),
  (18, 1), (18, 2),  (18, 5),
  (20, 16), (20, 30), (20, 20),
  (21, 1), (21, 27),
  (22, 28), (22, 22),
  (24, 22),
  (25, 20),
  (26, 27),
  (28, 10), (28, 20), (28, 21),
  (29, 14), (29, 15), (29, 29),
  (30, 23),
  (32, 1), (32, 6),  (32, 21),
  (33, 11), (33, 12), (33, 13),
  (34, 1), (34, 2),  (34, 18),
  (35, 1), (35, 2),
  (36, 8), (36, 9),
  (39, 27);

-- ---------------------------------------------------------------------
-- 6. Comments: 420 rows generated with a recursive CTE.
--    seq     : the numbers 1..420
--    pub     : the published posts that receive comments (27 and 30 get none)
--    placed  : each number is sent to one post; ROW_NUMBER() per post gives
--              the discriminator comment_no (1, 2, 3, ... inside each post)
--    About 40% of the comments are replies to an earlier comment of the
--    same post. ORDER BY inserts a parent before its replies.
-- ---------------------------------------------------------------------
INSERT INTO post_comment (post_id, comment_no, user_id, parent_comment_no, body, created_at)
WITH RECURSIVE seq (n) AS (
  SELECT 1
  UNION ALL
  SELECT n + 1 FROM seq WHERE n < 420
),
pub AS (
  SELECT post_id, published_at,
         ROW_NUMBER() OVER (ORDER BY post_id) AS rn,
         COUNT(*)     OVER ()                 AS cnt
  FROM post
  WHERE status = 'published' AND post_id NOT IN (27, 30)
),
placed AS (
  SELECT s.n, p.post_id, p.published_at,
         ROW_NUMBER() OVER (PARTITION BY p.post_id ORDER BY s.n) AS comment_no
  FROM seq s
  JOIN pub p ON p.rn = 1 + CRC32(CONCAT('post', s.n)) % p.cnt
),
shaped AS (
  SELECT post_id, comment_no, published_at, n,
         1 + CRC32(CONCAT('user', n)) % 60 AS user_id,
         CASE WHEN comment_no > 1 AND CRC32(CONCAT('reply', n)) % 5 < 2
              THEN 1 + CRC32(CONCAT('parent', n)) % (comment_no - 1)
         END AS parent_comment_no
  FROM placed
)
SELECT post_id, comment_no, user_id, parent_comment_no,
       CASE WHEN parent_comment_no IS NULL THEN
         ELT(1 + CRC32(CONCAT('text', n)) % 16,
             'Great post, thank you for writing this.',
             'I had exactly this problem last week.',
             'Clear and short, the way a post should be.',
             'Could you write a follow-up with a longer example?',
             'I do not fully agree, but it made me think.',
             'Bookmarked. I will come back to this before the exam.',
             'This is the first explanation that made sense to me.',
             'Sharing this with my project group.',
             'What would you change if you wrote this today?',
             'The second paragraph is the important one.',
             'I tried it and it works.',
             'Finally someone said it.',
             'Do you have a source for this? I want to read more.',
             'Simple and useful.',
             'I learned this the hard way.',
             'More posts like this, please.')
       ELSE
         ELT(1 + CRC32(CONCAT('text', n)) % 12,
             'Agreed.',
             'Same here.',
             'Good point, I had not thought about that.',
             'I am not so sure about this.',
             'Thanks for the reply.',
             'Can you explain what you mean?',
             'That was my experience too.',
             'Interesting, do you have an example?',
             'True, but it depends on the case.',
             'Exactly this.',
             'I would add that it also takes practice.',
             'Fair enough.')
       END AS body,
       published_at + INTERVAL (comment_no * 95 + CRC32(CONCAT('min', n)) % 60) MINUTE
FROM shaped
ORDER BY post_id, comment_no;

-- ---------------------------------------------------------------------
-- 7. Likes (the 200+ row table), follows and bookmarks: every
--    (user, post) or (user, author) pair is kept with a fixed probability.
-- ---------------------------------------------------------------------
INSERT INTO post_like (user_id, post_id, liked_at)
SELECT u.user_id, p.post_id,
       p.published_at + INTERVAL (1 + CRC32(CONCAT('when', u.user_id, ':', p.post_id)) % 14400) MINUTE
FROM user_account u
CROSS JOIN post p
WHERE p.status = 'published'
  AND CRC32(CONCAT('like', u.user_id, ':', p.post_id)) % 100 < 20 + (p.post_id * 7) % 35;

INSERT INTO follows (follower_id, author_id, followed_at)
SELECT u.user_id, a.user_id,
       TIMESTAMP('2026-09-15 08:00:00')
       + INTERVAL (CRC32(CONCAT('fday', u.user_id, ':', a.user_id)) % 70) DAY
       + INTERVAL (CRC32(CONCAT('fmin', u.user_id, ':', a.user_id)) % 900) MINUTE
FROM user_account u
CROSS JOIN author a
WHERE u.user_id <> a.user_id
  AND CRC32(CONCAT('follow', u.user_id, ':', a.user_id)) % 100 < 14;

INSERT INTO bookmark (user_id, post_id, saved_at)
SELECT u.user_id, p.post_id,
       p.published_at + INTERVAL (30 + CRC32(CONCAT('bwhen', u.user_id, ':', p.post_id)) % 20000) MINUTE
FROM user_account u
CROSS JOIN post p
WHERE p.status = 'published'
  AND CRC32(CONCAT('bookmark', u.user_id, ':', p.post_id)) % 100 < 10;

-- a few fixed rows so that the demo accounts and the example queries
-- always have something to show (INSERT IGNORE skips pairs that exist)
INSERT IGNORE INTO follows (follower_id, author_id, followed_at) VALUES
  (29, 5, '2026-09-16 10:00:00'), (29, 6, '2026-09-20 18:30:00'), (29, 7, '2026-10-07 09:15:00'),
  ( 6, 5, '2026-09-18 12:00:00'), ( 5, 6, '2026-09-19 12:00:00');

INSERT IGNORE INTO post_like (user_id, post_id, liked_at)
SELECT u.user_id, p.post_id, p.published_at + INTERVAL 3 HOUR
FROM user_account u
JOIN post p ON p.author_id = 5 AND p.status = 'published'
WHERE u.user_id IN (29, 33);

INSERT IGNORE INTO bookmark (user_id, post_id, saved_at) VALUES
  (29, 2, '2026-09-09 21:00:00'), (29, 18, '2026-10-11 08:00:00'), (29, 12, '2026-09-28 19:30:00');

-- ---------------------------------------------------------------------
-- 8. Audit log history (24 rows). From now on the triggers of
--    04_objects.sql write this table; these rows describe what happened
--    before: four removed posts (ids 7, 19, 23, 31) with their comments,
--    three suspensions and one reactivation.
-- ---------------------------------------------------------------------
INSERT INTO audit_log (logged_at, admin_id, action, target_user_id, post_id, comment_no, reason, snapshot, db_user) VALUES
  ('2026-09-17 10:02:11', 2, 'REMOVE_COMMENT', 44,  7, 3, 'Spam: advertising links',              'Is this real? The link does not open.',       'blog_app@localhost'),
  ('2026-09-17 10:02:11', 2, 'REMOVE_COMMENT', 28,  7, 2, 'Spam: advertising links',              'Click the link in my profile for more.',      'blog_app@localhost'),
  ('2026-09-17 10:02:11', 2, 'REMOVE_COMMENT', 31,  7, 1, 'Spam: advertising links',              'This looks like an advertisement.',           'blog_app@localhost'),
  ('2026-09-17 10:02:11', 2, 'REMOVE_POST',    28,  7, NULL, 'Spam: advertising links',           'Free followers, click here',                  'blog_app@localhost'),
  ('2026-10-05 14:20:40', 2, 'SUSPEND_USER',   37, NULL, NULL, 'Reported for harassment, under review', 'nisa_ates',                             'blog_app@localhost'),
  ('2026-10-09 09:05:03', 2, 'REACTIVATE_USER',37, NULL, NULL, 'Review finished: the report was unfounded', 'nisa_ates',                         'blog_app@localhost'),
  ('2026-10-12 16:45:27', 1, 'REMOVE_COMMENT', 52, 19, 4, 'Spam: second advertising post',        'Reported.',                                   'blog_app@localhost'),
  ('2026-10-12 16:45:27', 1, 'REMOVE_COMMENT', 28, 19, 3, 'Spam: second advertising post',        'Best prices, message me.',                    'blog_app@localhost'),
  ('2026-10-12 16:45:27', 1, 'REMOVE_COMMENT', 35, 19, 2, 'Spam: second advertising post',        'Why is this on a blog about software?',       'blog_app@localhost'),
  ('2026-10-12 16:45:27', 1, 'REMOVE_COMMENT', 41, 19, 1, 'Spam: second advertising post',        'Not again.',                                  'blog_app@localhost'),
  ('2026-10-12 16:45:27', 1, 'REMOVE_POST',    28, 19, NULL, 'Spam: second advertising post',     'Buy cheap watches today',                     'blog_app@localhost'),
  ('2026-10-19 11:30:52', 3, 'REMOVE_COMMENT', 10, 23, 5, 'Plagiarism: copied from another site', 'This is my article, word for word.',          'blog_app@localhost'),
  ('2026-10-19 11:30:52', 3, 'REMOVE_COMMENT', 19, 23, 4, 'Plagiarism: copied from another site', 'I wrote it myself.',                          'blog_app@localhost'),
  ('2026-10-19 11:30:52', 3, 'REMOVE_COMMENT', 38, 23, 3, 'Plagiarism: copied from another site', 'I have seen this text somewhere else.',       'blog_app@localhost'),
  ('2026-10-19 11:30:52', 3, 'REMOVE_COMMENT', 49, 23, 2, 'Plagiarism: copied from another site', 'Thanks for the reply.',                       'blog_app@localhost'),
  ('2026-10-19 11:30:52', 3, 'REMOVE_COMMENT', 33, 23, 1, 'Plagiarism: copied from another site', 'Nice tutorial.',                              'blog_app@localhost'),
  ('2026-10-19 11:30:52', 3, 'REMOVE_POST',    19, 23, NULL, 'Plagiarism: copied from another site', 'A complete guide to Python decorators',    'blog_app@localhost'),
  ('2026-10-28 20:12:09', 2, 'SUSPEND_USER',   46, NULL, NULL, 'Insulting other users in comments', 'mustafa_eren',                              'blog_app@localhost'),
  ('2026-11-02 08:55:30', 4, 'SUSPEND_USER',   56, NULL, NULL, 'Spam comments with advertising links', 'leo_fischer',                            'blog_app@localhost'),
  ('2026-11-07 13:40:18', 1, 'REMOVE_COMMENT', 28, 31, 2, 'Spam: third advertising post',         'Last chance, offer ends today.',              'blog_app@localhost'),
  ('2026-11-07 13:40:18', 1, 'REMOVE_COMMENT', 47, 31, 1, 'Spam: third advertising post',         'Please ban this account.',                    'blog_app@localhost'),
  ('2026-11-07 13:40:18', 1, 'REMOVE_POST',    28, 31, NULL, 'Spam: third advertising post',      'Earn money from home',                        'blog_app@localhost'),
  ('2026-11-07 13:41:02', 1, 'SUSPEND_USER',   28, NULL, NULL, 'Third spam post in two months',   'hakan_sezer',                                 'blog_app@localhost'),
  ('2026-11-09 10:15:44', 3, 'REMOVE_COMMENT', 56, 13, 16, 'Spam comment left before the suspension', 'Visit my page for cheap licences.',       'blog_app@localhost');

-- ---------------------------------------------------------------------
-- 9. Row counts (shown when the script is run from the mysql client)
-- ---------------------------------------------------------------------
SELECT 'user_account' AS table_name, COUNT(*) AS row_count FROM user_account
UNION ALL SELECT 'reader',        COUNT(*) FROM reader
UNION ALL SELECT 'author',        COUNT(*) FROM author
UNION ALL SELECT 'administrator', COUNT(*) FROM administrator
UNION ALL SELECT 'category',      COUNT(*) FROM category
UNION ALL SELECT 'tag',           COUNT(*) FROM tag
UNION ALL SELECT 'post',          COUNT(*) FROM post
UNION ALL SELECT 'post_tag',      COUNT(*) FROM post_tag
UNION ALL SELECT 'post_comment',  COUNT(*) FROM post_comment
UNION ALL SELECT 'follows',       COUNT(*) FROM follows
UNION ALL SELECT 'post_like',     COUNT(*) FROM post_like
UNION ALL SELECT 'bookmark',      COUNT(*) FROM bookmark
UNION ALL SELECT 'audit_log',     COUNT(*) FROM audit_log;
