# PesaPap Growth Memo

## Result

The simplified onboarding group converted at **13.81% (215/1,557)** versus **10.46% (151/1,443)** in control: **+3.34 percentage points**, or **+32.0% relative lift**. The two-sided Pearson chi-square test gives **p = 0.0052**; the 95% Newcombe confidence interval for the absolute difference is **+1.00 to +5.67 percentage points**. The null hypothesis of equal conversion rates is rejected at the 5% level.

## Impact

If the effect transports to production, that is approximately **334 additional conversions per 10,000 eligible signups** (95% interval: **100–567**). The wider growth picture is 3,000 registered users, 8,263 valid post-signup transactions, and **KES 10,956,778** in valid transaction value. Data validation found **3,737 of 12,000 transactions (31.14%)** dated before the associated signup; these were excluded from transaction-based KPIs.

## Recommendation

**Proceed with a monitored, staged rollout of the simplified screen after checking the assignment logs.** Start with a controlled release, track conversion alongside 30-day activation and transaction-value guardrails, and stop or reassess if those guardrails worsen. The estimated conversion gain is statistically significant and commercially meaningful, but the allocation diagnostic must be understood before moving to full exposure.

## Caveats

- Group allocation was 1,443/1,557 (48.1%/51.9%); a 50/50 goodness-of-fit check is significant (**p = 0.0374**). This may occur by chance, but audit assignment and exposure logging for sample-ratio mismatch before treating the estimate as definitive.
- Results come from one synthetic, short-horizon experiment. They do not measure revenue per converted user, long-term retention, or effects by device, county, or channel.
- Transaction history begins on 2026-01-15, after some users signed up. Fully observed 30-day activation excludes signups before that date; January month-0 cohort retention and June retention cells are marked incomplete.
- The experiment uses one binary conversion outcome and an unadjusted chi-square test. Confirm the conversion definition, randomization implementation, and guardrails before a production rollout.
