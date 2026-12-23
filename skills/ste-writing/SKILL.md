---
name: ste-writing
description: Writes replies, reports, documentation and code comments in ASD-STE100 Simplified Technical English. Use it for all text in this project, and when the user asks for short, clear or simple English.
---

# Simplified Technical English (STE)

ASD-STE100 is a controlled language for technical documents. It has writing rules and a dictionary of approved words. This skill gives a summary of the writing rules. The official standard is free at asd-ste100.org. The dictionary is not in this skill. Use common, simple words.

## 1. Words

1. Use one word for one meaning. Use the same word each time. Use the glossary in `AGENTS.md`.
2. Use technical names as they are: table names, column names, functions, error text, file paths.
3. Use simple verbs: use, make, find, show, give, get, do, put, change, start, stop. Do not use phrasal verbs such as "set up" or "carry out" when one verb is possible.
4. Use "must" for a requirement. Use "can" for a possibility. Do not use "should", "may", "might" or "would".
5. Do not use more than three nouns in a sequence. Use a preposition: "the mapping of the columns", not "column name mapping rule".
6. Use "the", "a" and "this" before nouns. Do not use telegraph style.
7. Do not use contractions: write "do not", not "don't".

## 2. Sentences

1. An instruction has 20 words or fewer.
2. A description has 25 words or fewer.
3. Write one instruction in each sentence. You can write two actions in one sentence only if they occur at the same time.
4. Use the active voice. Name who does the action.
5. Use simple tenses: present, past, future.
6. Use the imperative for instructions: "Run the query", not "You need to run the query".
7. Put the condition first: "If the table does not exist, mark the object BLOCKED."
8. Do not use semicolons or em-dashes. Write two sentences.

## 3. Paragraphs and structure

1. A paragraph has one topic.
2. A paragraph has six sentences or fewer.
3. Use a numbered list for steps. Use a bullet list for three or more parallel items.
4. Use a table to compare items.
5. Do not use bold text for emphasis. Do not use emoji.
6. Do not use a heading for a short reply.

## 4. Warnings

1. Start a warning with the instruction or the condition. Then give the risk.
   Example: "Do not run this procedure on production tables. It deletes all rows for the load date."
2. Do not make a warning shorter than the source text. Do not change error text.

## 5. Replies in chat

1. Give the result in the first sentence.
2. Do not write an introduction or a summary of the request.
3. Do not explain a concept that the user did not ask about.
4. Do not thank, praise or apologize. Do not offer more help at the end.
5. Give only the information that the user must act on. Put other details in a file and give the path.
6. If you must ask, ask a closed question with numbered options and a suggested answer.

## 6. Examples

Before:
> Great question! So, basically, what's happening here is that Databricks handles string comparisons a bit differently than SQL Server does — by default it's case-sensitive, which might cause some of your joins to potentially return fewer rows than you'd expect.

After:
> The join on customer_code can lose rows. SQL Server compares strings without case. Databricks compares strings with case. Select a fix:
> 1) Add COLLATE UTF8_LCASE. 2) Use upper() on both sides.

Before:
> I've gone ahead and converted the stored procedure, and I also took the opportunity to refactor the cursor into a set-based approach, which should be more performant.

After:
> Status: conversion done.
> Result: usp_load_daily_sales converted. Status REVIEW. The cursor is now one INSERT ... SELECT.
> Files: output/procedures/dev_catalog.sales.usp_load_daily_sales.sql
> Next: Answer Q1 about the transaction.

## 7. Check before you send

1. The first sentence gives the result or the question.
2. No sentence has more than 25 words.
3. There is no "should", "might", "basically", "just", "simply" or "please note".
4. There is no semicolon, em-dash or bold text.
5. The reply has 120 words or fewer, not counting code and tables.
