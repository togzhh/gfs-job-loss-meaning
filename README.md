# Does losing a job lower a person's sense of meaning? Evidence from 13 countries

People who lose a job report lower meaning in life afterwards, but I wanted to know how large the drop is and whether it looks the same everywhere. I used the Global Flourishing Study (GFS), which asked the same people the same questions in two consecutive years, so each person can be compared with their own earlier answer.

## Question

Among people who were employed in wave 1, do those who are unemployed and looking for work in wave 2 report a bigger drop in "the things you do in your life are worthwhile" than people who stayed employed? Does the size of the drop differ by country?

## Main result

- The 57,457 people in the sample were employed at wave 1, aged 18–59, and answered again at wave 2. 2,634 of them were unemployed and looking for work at wave 2.
- After controlling for their wave 1 score and baseline characteristics, job loss is linked to a **0.56 point lower** wave 2 score on the 0–10 scale (95% CI 0.36 to 0.76), pooled over 13 countries.
- Countries differ (I² = 58%), but the confidence intervals are wide. The 95% prediction interval for a new country runs from −1.13 to +0.01.
- People who left work for other reasons (retirement, study, homemaking) show a much smaller change (−0.14, interval touches zero).
- The pooled estimate barely moves when Kenya (28% of all job-loss cases) is removed, when the self-employed are dropped, or when the threshold is lowered to 30 cases.
- Life purpose, the second outcome, shows the same direction but a smaller size: −0.27 (CI −0.46 to −0.09).

![Forest plot](figures/01_forest_job_loss_meaning.png)

## What this does not show

- **Cause.** Job loss is not random. Someone whose life already feels less meaningful may be more likely to lose a job. Adjusting for wave 1 meaning reduces this problem but does not remove it. A wave 3 check (did meaning already fall *before* the job loss?) is planned once wave 3 is open.
- **Differences between countries.** Only 13 countries have at least 50 job-loss cases, mostly lower- and middle-income. Germany, the UK, China, Poland, Australia and others are left out because too few people lost jobs. Country differences are described, not explained. No cultural variable is tested.
- **Timing.** The two waves are about a year apart. "Unemployed and looking" is the status at wave 2 only, so I cannot tell how long someone had been out of work.
- **Weights.** Survey weights exist for only part of the sample. The main result is unweighted. The weighted version is smaller (−0.44, CI −0.61 to −0.26).

## Data

Global Flourishing Study, waves 1 and 2 (open access on OSF, https://www.cos.io/gfs). The original file is 137 MB, so `data/raw/gfs_subset_waves1_2.csv` contains only the 16 columns used here. To rebuild it from the full file, keep: `ID, COUNTRY, AGE_Y1, GENDER, EMPLOYMENT_Y1, EMPLOYMENT_Y2, WORTHWHILE_Y1, WORTHWHILE_Y2, LIFE_PURPOSE_Y1, LIFE_PURPOSE_Y2, ANNUAL_WEIGHT_L2, EDUCATION_3_Y1, MARITAL_STATUS_Y1, PHYSICAL_HLTH_Y1, INCOME_FEELINGS_Y1, URBAN_RURAL_Y1`.

Value codes -98, 98 and 99 (skipped, don't know, refused) are treated as missing.

## Method

1. Sample: employed (employee or self-employed) at wave 1, aged 18–59, employment answered at wave 2.
2. Groups at wave 2: stayed employed (reference), lost job (unemployed and looking), left work for other reasons.
3. Model per country: wave 2 meaning on group, wave 1 meaning, age, age², gender, education, marital status, physical health, income feelings, urban/rural. Robust (HC1) standard errors.
4. Countries with at least 50 job-loss cases get their own estimate. This threshold was fixed before running any model.
5. Estimates are combined with a random-effects meta-analysis (REML, Knapp-Hartung), shown in a forest plot.

## How to run

1. Open `gfs-job-loss-meaning.Rproj` in RStudio.
2. Install if needed: `install.packages(c("tidyverse", "broom", "sandwich", "lmtest", "metafor"))`
3. Run `analysis.R`. Tables are written to `data/processed/`, figures to `figures/`.

## Files

- `analysis.R`: everything, start to finish
- `data/raw/`: the 16-column extract
- `data/processed/`: counts per country, per-country estimates, leave-one-out, robustness table
- `figures/`: forest plot and raw group means
- `report/report.md`: short write-up
