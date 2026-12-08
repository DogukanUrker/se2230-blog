<style>body{font-size:9.6pt;line-height:1.36} table{font-size:8.6pt} h2{margin-top:11pt}</style>

# Phase 1: Requirements and ER Design

<div class="meta" markdown="1">
SE 2230 Database Systems · 2026–2027 Fall · Term project<br>
Doğukan Mete Ürker · 24070006082 · Section 2 · working alone with the instructor's written approval<br>
Project 9.1 (Silberschatz, Chapter 9): a subset of an interactive site, **a blogging platform**
</div>

## 1. The project

The project is a small blogging platform called *defter*. Authors write posts, readers
comment on them, everybody can follow authors and like or bookmark posts, and administrators
moderate the content. The database is MySQL 8 and the web application is written in Python (Flask).

## 2. Six core use cases (approved by the instructor)

1. A user registers and logs in as a reader, author or administrator.
2. An author creates, edits and publishes posts, assigning a category and multiple tags.
3. A reader comments on a post and replies to other comments.
4. A user follows authors and sees a feed of posts from the authors they follow.
5. A user likes and bookmarks posts, and views the most liked posts and author statistics.
6. An administrator moderates content by removing posts or comments and suspending users, with every action recorded in an audit log.

## 3. Requirement statements

| # | Requirement |
|---|---|
| R1 | Every user has a unique username and a unique e-mail address, and is exactly one of three kinds: reader, author or administrator. |
| R2 | A reader can store a favourite category and whether they want a weekly digest. An author has a bio and a website. An administrator has a staff title and an appointment date. |
| R3 | A post is written by exactly one author and is filed in exactly one category. It is a draft until its author publishes it. |
| R4 | A post can carry several tags and a tag can be used by many posts. |
| R5 | A comment belongs to exactly one post and is written by exactly one user. Comments are numbered inside their post (1, 2, 3, …). |
| R6 | A comment can be a reply to an earlier comment of the same post, and replies can be nested. |
| R7 | A user can follow many authors and an author can be followed by many users. The date of the follow is stored. Nobody can follow themselves. |
| R8 | The feed of a user shows the published posts of the authors that the user follows, newest first. |
| R9 | A user can like a post once and bookmark a post once. The system shows the most liked posts and, for every author, the number of posts, followers, likes and comments. |
| R10 | An administrator can remove a post together with its comments, remove a comment together with its replies, and suspend or reactivate a user. A reason must be given. |
| R11 | Every moderation action is recorded in an audit log: who did it, when, what was done, to whom and why. The application can not change or delete audit rows. |
| R12 | A suspended user can still log in and read, but can not write. An administrator can not be suspended. |

## 4. The ER design in words

The model is drawn twice, on the last two pages. **Diagram A** has the look of Visual Paradigm and uses UML class diagram notation, which the course book also gives as an alternative notation for E-R models. **Diagram B** is the same model in the E-R notation of the course book (diamonds, a double box for the weak entity).

**Entity sets (9):** user, reader, author, administrator, post, category, tag, comment, audit_log.

| Relationship set | Between | Cardinality | Participation |
|---|---|---|---|
| writes | author – post | one author, many posts | total for post, partial for author |
| filed_in | post – category | many posts, one category | total for post, partial for category |
| tagged | post – tag | **many-to-many** | partial on both sides |
| has (identifying) | comment – post | many comments, one post | total for comment, partial for post |
| written_by | comment – user | many comments, one user | total for comment, partial for user |
| reply_to | comment (reply) – comment (parent) | many replies, one parent | partial on both sides |
| follows | user – author | **many-to-many**, attribute **followed_at** | partial on both sides |
| likes | user – post | many-to-many, attribute liked_at | partial on both sides |
| bookmarks | user – post | many-to-many, attribute saved_at | partial on both sides |
| prefers | reader – category | many readers, one category | partial on both sides |
| performed_by | audit_log – administrator | many log rows, one administrator | partial on both sides |
| concerns | audit_log – user | many log rows, one user | total for audit_log, partial for user |

**How the diagram meets the Phase 1 minimums**

| Minimum | In this design |
|---|---|
| at least 8 entity sets | 9: user, reader, author, administrator, post, category, tag, comment, audit_log |
| 1 weak entity set | **comment**: it has no key of its own. Its discriminator comment_no is unique only inside one post; the identifying relationship is *has*. |
| 2 many-to-many relationships | **tagged** (post – tag) and **follows** (user – author); likes and bookmarks are many-to-many too |
| 1 specialization | **user** is specialized into reader, author and administrator (disjoint and total) |
| 1 relationship with its own attribute | **follows** with **followed_at** (also liked_at and saved_at) |
| cardinality and participation on every relationship | the numbers at the line ends in diagram A, arrows and double lines in diagram B, and the table above |

## 5. Assumptions: rules that the diagram can not show

1. The kind of a user is chosen at registration and never changes. Readers and authors register themselves; an administrator account is created by another administrator.
2. Users are never deleted, only suspended. So a comment, a like or an audit row never loses its user.
3. A reply belongs to the same post as the comment it answers, and it is always newer than that comment.
4. Only published posts can be commented on, liked or bookmarked. A draft is visible only to its author and to administrators.
5. A suspended user can not comment; an administrator can not be suspended.
6. A user can not follow themselves. Only authors can be followed.
7. An author can not have two posts with the same title.
8. Removing a post also removes its comments, likes, bookmarks and tag links. Removing a comment also removes the replies below it.
9. post_id and comment_no in audit_log are plain attributes, not relationships: the post or comment they name has been deleted.
10. *performed_by* is partial for audit_log: a change made directly in the database, not through the application, has no administrator. The log then stores the database account.
11. A comment can not be edited after it is written. Passwords are stored only as salted hashes.

<div class="wide" markdown="1">
<p class="figtitle">Diagram A: the ER model in the Visual Paradigm look (UML class diagram notation)</p>
<div class="figrow" markdown="1">
<img class="tall" src="er_diagram.png" alt="ER diagram, Visual Paradigm look">
<div class="legend" markdown="1">

**How to read diagram A**

- **Box:** an entity set. The underlined attribute is the primary key. The dashed underline is the discriminator of the weak entity.
- **Line:** a relationship set, with its name.
- **Numbers at the ends:** how many entities of that end belong to one entity of the other end. `1` exactly one, `0..1` at most one, `0..*` any number. They give cardinality and participation together. On *writes*: `1` at author means every post has exactly one author (total participation of post); `0..*` at post means an author has any number of posts (partial).
- **Black diamond (composition):** a comment exists only inside its post and is identified by it. This is the weak entity with its identifying relationship *has*.
- **Hollow triangles:** the specialization of user. {disjoint, complete} means disjoint and total.
- **Box on a dashed line:** the attributes of that relationship: followed_at on *follows*, liked_at on *likes*, saved_at on *bookmarks*.

</div>
</div>
</div>

<div class="wide" markdown="1">
<p class="figtitle">Diagram B: the same model in the E-R notation of the course book</p>
<img class="tall" src="er_diagram_book_notation.png" alt="ER diagram, book notation">
</div>
