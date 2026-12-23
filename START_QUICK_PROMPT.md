# Start prompt: quick conversion

Use this prompt to convert all files in `input/` with no questions. Genie Code uses defaults, keeps the source behavior, and writes all questions to `output/98_quick_review.md` at the end. It does not deploy and does not test. No object is executed. Run Phase 4 before you use an object.

The values in this prompt win over `config/target.yaml`. Genie Code updates `config/target.yaml` and `config/decisions.md`.

Open a file in this folder. Open Genie Code in agent mode. Replace the value in `<>`. Then paste the text below.

---

Run a quick conversion of all files in input/. Follow AGENTS.md and skills/tsql-to-databricks-sql/references/quick-conversion.md. Use the skills tsql-to-databricks-sql and ste-writing.

Target schema: <catalog>.<schema>

Do Phases 0 to 3 with no questions. Use the defaults. Keep the source behavior. Write output/98_quick_review.md at the end.

---

Optional: to convert table-valued functions to procedures, add this line to the prompt:

```
Convert table-valued functions to procedures that write a table. Use the pattern in objects-and-procedural.md, section "Table functions as procedures".
```
