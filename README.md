# PesaPap Growth Analytics

Growth analytics for the PesaPap digital-payments startup: a reproducible synthetic dataset, SQLite business queries, a KPI/RFM/cohort scorecard, and an onboarding experiment recommendation.

## Project files

- `generate_data.py` creates the deterministic (`seed 77`) user, transaction, and experiment CSVs.
- `sql/queries.sql` contains one data-validation query and business queries (a)–(h). Each query is labeled with the question it answers.
- `pesapap_analysis.ipynb` regenerates/loads the CSVs, builds `pesapap.db`, executes every SQL query with `pandas.read_sql`, and presents the scorecard and experiment analysis.
- `reports/growth_memo.md` summarizes the result, business impact, recommendation, and caveats.

## Data model

| Table | Grain and key columns | Description |
|---|---|---|
| `users` | One row per user. **PK:** `user_id`. | Signup date, county, and acquisition channel. |
| `transactions` | One row per transaction. **PK:** `txn_id`. **FK:** `user_id` → `users.user_id`. | Transaction date, product, and amount in Kenyan shillings (KES). |
| `experiment` | One row per assigned user. **PK:** `user_id`. **FK:** `user_id` → `users.user_id`. | Randomized onboarding group (`A`/`B`) and binary conversion outcome. |

`generate_data.py` writes the CSVs to the current directory. The notebook runs the generator from the project root and loads each CSV into SQLite. CSVs and the generated database are intentionally excluded from version control; the notebook regenerates them.

## Run

From the project root, install the listed libraries and run:

```text
pip install -r requirements.txt
python generate_data.py
jupyter notebook pesapap_analysis.ipynb
```

In the notebook, use **Restart Kernel and Run All**. The first notebook cell also invokes the generator, so it can recreate the ignored CSVs before loading them. The SQL uses SQLite and the analysis uses pandas, NumPy, and SciPy.

## Headline recommendation

**Roll out the simplified screen in a monitored, staged release after auditing the allocation ratio.** In this synthetic run, conversion is 10.46% in A (151/1,443) and 13.81% in B (215/1,557): a +3.34 percentage-point difference (+32.0% relative lift; 95% CI +1.00 to +5.67 points; chi-square p=0.0052). However, the allocation check is also significant (48.1% A / 51.9% B; p=0.0374). Verify assignment instrumentation before broad release, then monitor activation and transaction guardrails during rollout.
