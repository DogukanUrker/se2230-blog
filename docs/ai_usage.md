# AI usage

The project rules say: "AI tools may be used only if the report says where and how they were used."
Section 7 of `report.pdf` has the short version. This file is the full list.

I have worked as a full-stack software engineer at an AI company for more than a year and a half,
and designing and querying SQL databases is part of my daily work. Across the software industry,
more and more teams now build software with AI coding assistants. Engineers decide what to build,
the assistant writes most of the code, and the engineers review it, test it and are responsible for
the result. I built this project the same way, on purpose. The decisions listed below are mine, the
assistant did the implementation, and everything was run and checked on a clean MySQL 8 server.
This file lists where and how AI was used, as the course rules require.

**Tool:** Claude Fable 5.2 (Anthropic) at high effort, used inside Claude Code, an AI coding
assistant that can write files and run commands.

## What was decided by me, before the AI was used

- Working alone (approved in writing by the instructor) and the topic: project 9.1, a blogging platform.
- The six core use cases, as approved by the instructor. They were not changed.
- How the use cases cover the course requirements: reader / author / administrator is the
  specialization; post–tag and user-follows-author are the two many-to-many relationships, with
  the follow date as the relationship attribute; comment is the weak entity; use case 6 gives the
  audit-log trigger; the transaction is deleting a post together with its comments, with rollback
  on failure.
- The stack: MySQL 8 and Flask.
- The working rule: everything must really run on a clean MySQL 8 server, and nothing is submitted
  or sent by the AI.

## Where and how the AI was used

| Part | What the AI did |
|---|---|
| Requirements (Phase 1) | Wrote the 12 requirement statements and the list of assumptions from the six use cases. |
| ER design (Phase 1) | Proposed the detailed design from my mapping: the attributes, the entity sets category, tag and audit_log, the relationships likes, bookmarks, prefers, reply_to, performed_by and concerns, and all cardinalities and participation constraints. Drew the model twice. Diagram A (`docs/er_diagram.png`) is made with my own skill vp-class-diagram, which gives the Visual Paradigm look; the AI wrote the model file `docs/src/er_model.json` and added three things to a copy of the skill's renderer (names on lines, a box for the attributes of a relationship, a line from a box to itself). Diagram B is drawn by a Python script that the AI wrote (`docs/src/er_diagram.py`), in the notation of the course book. |
| Schema (Phase 2) | Wrote `sql/01_schema.sql`: tables, keys and the CHECK constraints. Chose RESTRICT instead of CASCADE for the foreign keys and explained why (triggers do not fire for cascaded rows). |
| Normalization (Phase 2) | Built the flat table, the functional dependencies, the closures, the BCNF decomposition and the lossless-join argument, and wrote `sql/06_normalization_case_study.sql`. |
| Sample data (Phase 2) | Wrote `sql/02_data.sql`, including the invented users and post texts and the recursive CTE that generates the comments. |
| SQL layer (Phase 3) | Wrote the 15 queries, the relational algebra, the views, the procedure, the function, the triggers, the roles and the two role test scripts. |
| Application (Phase 4) | Wrote the Flask application (`app/`), the templates and the style sheet, and the end-to-end test (`tests/e2e_test.py`). |
| Bonus | Wrote `sql/07_index_bonus.sql` and the EXPLAIN comparison. |
| Running and checking | Ran all scripts on a clean MySQL 8.0.46 server (and once on 8.4.13) in Docker, ran the role tests and the end-to-end test, and fixed what failed. |
| Documents | Wrote the first complete drafts of the three phase documents, the final report, the README, this file and the study notes. Captured the mysql outputs and the screenshots that are shown in the documents by actually running the scripts and the application. |

## What the outputs in the documents are

Every terminal output and every screenshot in the PDFs comes from a real run: the mysql client
against the database built by `sql/01`–`05`, and a real browser against the running application.
Nothing was typed in by hand or generated as text by the AI. The terminal pictures in the report
are renderings of that captured text, not photos of MySQL Workbench.

## What I did myself

- Made the decisions listed at the top and checked that the result still follows them.
- Read the SQL scripts and the application code, and rebuilt the database on my own machine with the steps in the README.
- Went through the demo with the accounts in the README.
- Prepared for the questions with `docs/study_notes.md`, table by table.

## Things I did not use AI for

- Contact with the instructor (the approval of the solo work and of the use cases).
- Submitting the phases.
