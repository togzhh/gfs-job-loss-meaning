# Losing a job and a sense of meaning: a two-wave look at 13 countries

## Summary

Using two waves of the Global Flourishing Study, I compared people who were employed in wave 1 and then lost their job with people who stayed employed. Job loss was followed by a drop of about half a point on a 0–10 "my life is worthwhile" scale, over and above the person's own earlier answer. The direction was negative in all 13 countries, but the size differed and in several countries the confidence interval includes zero.

## Data and sample

The GFS follows the same respondents across yearly waves in 23 countries and territories. Kazakhstan is not among them. I kept people who were employed (as an employee or self-employed) at wave 1, aged 18–59, and who answered the employment question at wave 2. That gives 57,457 people: 50,973 stayed employed, 2,634 were unemployed and looking for work, and 3,850 left work for another reason (retired, student, homemaker, other).

Job loss is very uneven across countries. Kenya has 736 cases, India 269, the United States 230. Poland has 9, Israel 9 and the UK 14. Before running any model I set a minimum of 50 job-loss cases for a country to get its own estimate. Thirteen countries pass: Argentina, Brazil, India, Indonesia, Japan, Kenya, Nigeria, the Philippines, South Africa, Spain, Sweden, Tanzania and the United States.

## Results

**Raw averages.** Among people who stayed employed, the average "worthwhile" score slipped from 7.31 to 7.21. Among people who lost a job it fell from 6.93 to 6.46. That is a raw gap of 0.37 points, before any adjustment.

**Adjusted estimate.** In a model for each country that controls for the wave 1 score, age, gender, education, marital status, physical health, income feelings and urban/rural setting, job loss is linked to a lower wave 2 score. Pooled across the 13 countries, the difference is −0.56 points (95% CI −0.76 to −0.36). The adjusted gap is larger than the raw one, probably for two reasons: people who lose jobs start lower, and low scorers tend to drift upward over time, which hides part of the drop in a raw comparison; and the raw figure pools all countries, while the model compares people within each country.

**Differences between countries.** The point estimates run from −1.30 (Sweden) and −0.90 (United States) to −0.08 (Indonesia) and −0.10 (South Africa). Heterogeneity is moderate (I² = 58%, τ = 0.24). A new country would be expected to fall between −1.13 and +0.01. Most individual country intervals are wide and overlap, so I would not rank countries. The small samples matter here: Sweden's estimate rests on 76 cases. I did not look for a link to income, culture or welfare systems, because 13 countries are too few to test one.

**Other groups.** People who left work for other reasons (mostly retirement, study and homemaking) show a small change of −0.14 (CI −0.28 to +0.01). So the drop is specific to job loss, not to any exit from employment.

## Robustness

| Check | Pooled estimate | 95% CI |
|---|---|---|
| Main model | −0.56 | −0.76 to −0.36 |
| Outcome: understanding my purpose in life | −0.27 | −0.46 to −0.09 |
| Survey-weighted | −0.44 | −0.61 to −0.26 |
| Drop self-employed | −0.61 | −0.87 to −0.36 |
| Leave Kenya out | −0.56 | −0.78 to −0.33 |
| Threshold lowered to 30 cases (15 countries) | −0.57 | −0.75 to −0.39 |
| Change score instead of lagged model | −0.46 | −0.64 to −0.29 |

Leaving out any single country moves the pooled estimate only between −0.51 and −0.61.

## Limits

- **This is an association.** Meaning may have been falling before the job was lost. Controlling for the wave 1 score helps but cannot rule this out. Wave 3 would allow a check of whether meaning already declined between waves 1 and 2 for people who lose work between waves 2 and 3.
- **One snapshot of work status.** I only see employment status at two points. A person unemployed at wave 2 may have been out of work for weeks or for months.
- **Country coverage.** The 13 countries are mostly lower- and middle-income. The result says little about countries where job loss is rare, such as Germany, Poland or the UK, because they did not have enough cases.
- **Measurement.** "Worthwhile" is one item, translated into many languages. Differences between countries may partly reflect how people use the scale.
- **Weights.** Survey weights exist for only part of the data, so the headline numbers are unweighted.
- **Overlap with existing work.** GFS research already reports employment as an important predictor of flourishing. What this adds is a within-person comparison separating job loss from other ways of leaving work, with meaning as the outcome and country variation shown explicitly.

## Reproducing

Open `gfs-job-loss-meaning.Rproj`, run `analysis.R`. The data subset, outputs and figures are in the project folders.
