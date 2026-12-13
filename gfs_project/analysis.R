# =============================================================================
# Does losing work lower a person's sense of meaning, and does it differ by country?
# Global Flourishing Study (GFS), waves 1 and 2
# =============================================================================

library(tidyverse)
library(broom)
library(sandwich)
library(lmtest)
library(metafor)

dir.create("figures", showWarnings = FALSE)
dir.create("data/processed", showWarnings = FALSE, recursive = TRUE)
MIN_CASES <- 50

# ---- 1. Load and clean --------------------------------------------------------
country_names <- c(`1`="Argentina",`2`="Australia",`3`="Brazil",`4`="Egypt",`5`="Germany",
  `6`="India",`7`="Indonesia",`8`="Israel",`9`="Japan",`10`="Kenya",`11`="Mexico",
  `12`="Nigeria",`13`="Philippines",`14`="Poland",`16`="South Africa",`17`="Spain",
  `18`="Tanzania",`19`="Turkiye",`20`="United Kingdom",`22`="United States",
  `23`="Sweden",`24`="Hong Kong",`25`="China")

raw <- read_csv("data/raw/gfs_subset_waves1_2.csv", col_types = cols(.default = "c")) |>
  mutate(across(-ID, ~ suppressWarnings(as.numeric(.x))))

# GFS codes: -98 skipped, 98 don't know, 99 refused. Treat as missing.
clean_code <- function(x, lo, hi) if_else(x >= lo & x <= hi, x, NA_real_)

d <- raw |>
  transmute(
    id = ID,
    country = recode(as.character(COUNTRY), !!!country_names),
    age = AGE_Y1,
    gender = factor(clean_code(GENDER, 1, 4)),
    emp1 = EMPLOYMENT_Y1, emp2 = EMPLOYMENT_Y2,
    worth1 = clean_code(WORTHWHILE_Y1, 0, 10),
    worth2 = clean_code(WORTHWHILE_Y2, 0, 10),
    purpose1 = clean_code(LIFE_PURPOSE_Y1, 0, 10),
    purpose2 = clean_code(LIFE_PURPOSE_Y2, 0, 10),
    weight = ANNUAL_WEIGHT_L2,
    educ = factor(clean_code(EDUCATION_3_Y1, 1, 3)),
    marital = factor(clean_code(MARITAL_STATUS_Y1, 1, 6)),
    health = clean_code(PHYSICAL_HLTH_Y1, 0, 10),
    income_feel = factor(clean_code(INCOME_FEELINGS_Y1, 1, 4)),
    urban = factor(clean_code(URBAN_RURAL_Y1, 1, 4))
  )

cohort <- d |>
  filter(emp1 %in% 1:2, between(age, 18, 59), emp2 %in% 1:8) |>
  mutate(
    group = case_when(
      emp2 %in% 1:2 ~ "Stayed employed",
      emp2 == 6     ~ "Lost job (unemployed)",
      TRUE          ~ "Left work (other)"
    ),
    group = factor(group, levels = c("Stayed employed", "Lost job (unemployed)", "Left work (other)")),
    self_emp1 = emp1 == 2
  )

cat("\n== SAMPLE ==\n")
cat("Employed at wave 1, age 18-59, answered wave 2:", nrow(cohort), "\n")
print(table(cohort$group))

# ---- 2. Job-loss counts per country (decides who gets an estimate) ------------
counts <- cohort |>
  count(country, group) |>
  pivot_wider(names_from = group, values_from = n, values_fill = 0) |>
  mutate(total = rowSums(across(where(is.numeric))),
         pct_lost = round(100 * `Lost job (unemployed)` / total, 1),
         meets_threshold = `Lost job (unemployed)` >= MIN_CASES) |>
  arrange(desc(`Lost job (unemployed)`))
cat("\n== JOB-LOSS CASES PER COUNTRY ==\n"); print(as.data.frame(counts))
write_csv(counts, "data/processed/job_loss_counts_by_country.csv")
keep_countries <- counts$country[counts$meets_threshold]
cat("\nCountries with >=", MIN_CASES, "cases:", length(keep_countries), "\n")

# ---- 3. Raw change by group (descriptive, no controls) ------------------------
raw_change <- cohort |>
  filter(!is.na(worth1), !is.na(worth2)) |>
  group_by(group) |>
  summarise(n = n(), mean_w1 = mean(worth1), mean_w2 = mean(worth2),
            mean_change = mean(worth2 - worth1), .groups = "drop")
cat("\n== RAW CHANGE IN 'WORTHWHILE' (0-10), NO CONTROLS ==\n"); print(as.data.frame(raw_change))
write_csv(raw_change, "data/processed/raw_change_by_group.csv")

# ---- 4. Pooled model: lagged outcome + baseline controls + country fixed effects
covars <- "age + I(age^2) + gender + educ + marital + health + income_feel + urban"

fit_pooled <- function(data, outcome, lag, extra = "country", w = NULL) {
  f <- as.formula(paste(outcome, "~ group +", lag, "+", covars, "+", extra))
  m <- if (is.null(w)) lm(f, data = data) else lm(f, data = data, weights = w)
  ct <- coeftest(m, vcov = vcovHC(m, type = "HC1"))
  ci <- coefci(m, vcov = vcovHC(m, type = "HC1"))
  out <- tibble(term = rownames(ct), est = ct[, 1], se = ct[, 2], p = ct[, 4],
                lo = ci[, 1], hi = ci[, 2], n = nobs(m))
  filter(out, str_starts(term, "group"))
}

all_in <- cohort
main <- fit_pooled(all_in, "worth2", "worth1")
cat("\n== MAIN: pooled, all countries, outcome = worthwhile (wave 2) ==\n"); print(as.data.frame(main), digits = 3)

# ---- 5. Per-country estimates + random-effects meta-analysis -------------------
per_country <- function(outcome, lag, data = cohort, countries = keep_countries, group_term = "groupLost job (unemployed)") {
  map_dfr(countries, function(cn) {
    dd <- filter(data, country == cn)
    # drop covariate levels that are missing or constant in a small country
    f <- as.formula(paste(outcome, "~ group +", lag, "+", covars))
    dd <- dd |> mutate(across(where(is.factor), droplevels))
    use_vars <- all.vars(f)
    dd <- dd[complete.cases(dd[, use_vars]), ]
    facs <- names(Filter(is.factor, dd[, use_vars]))
    bad <- facs[map_int(dd[facs], nlevels) < 2]
    if (length(bad)) f <- update(f, as.formula(paste(". ~ . -", paste(bad, collapse = " - "))))
    m <- lm(f, data = dd)
    ct <- coeftest(m, vcov = vcovHC(m, type = "HC1"))
    tibble(country = cn, n = nobs(m),
           n_lost = sum(dd$group == "Lost job (unemployed)"),
           est = ct[group_term, 1], se = ct[group_term, 2])
  })
}

meta_run <- function(est_tbl) {
  rma(yi = est, sei = se, data = est_tbl, method = "REML", test = "knha")
}

pc <- per_country("worth2", "worth1")
meta <- meta_run(pc)
pi_ <- predict(meta)
cat("\n== PER-COUNTRY ESTIMATES (job loss vs stayed employed) ==\n"); print(as.data.frame(pc), digits = 3)
cat("\n== RANDOM-EFFECTS POOLED ESTIMATE ==\n"); print(meta)
cat(sprintf("\nPooled: %.3f (95%% CI %.3f to %.3f); 95%% prediction interval %.3f to %.3f; I2 = %.0f%%; tau = %.3f\n",
            meta$b, meta$ci.lb, meta$ci.ub, pi_$pi.lb, pi_$pi.ub, meta$I2, sqrt(meta$tau2)))
write_csv(pc, "data/processed/per_country_estimates.csv")

# Leave-one-country-out (Kenya contributes 28% of all job-loss cases)
loo <- map_dfr(pc$country, function(cn) {
  m <- meta_run(filter(pc, country != cn))
  tibble(left_out = cn, pooled = as.numeric(m$b), lo = m$ci.lb, hi = m$ci.ub, I2 = m$I2)
})
cat("\n== LEAVE-ONE-COUNTRY-OUT ==\n"); print(as.data.frame(loo), digits = 3)
write_csv(loo, "data/processed/leave_one_out.csv")

# ---- 6. Forest plot -----------------------------------------------------------
fp <- pc |>
  mutate(lo = est - 1.96 * se, hi = est + 1.96 * se,
         label = sprintf("%s (n lost = %d)", country, n_lost)) |>
  arrange(est) |>
  mutate(label = factor(label, levels = label))
pooled_row <- tibble(label = factor("Pooled (random effects)", levels = c("Pooled (random effects)", levels(fp$label))),
                     est = as.numeric(meta$b), lo = meta$ci.lb, hi = meta$ci.ub)
fp$label <- factor(fp$label, levels = levels(pooled_row$label))

p_forest <- ggplot(fp, aes(est, label)) +
  geom_vline(xintercept = 0, colour = "grey50", linetype = 2) +
  geom_errorbarh(aes(xmin = lo, xmax = hi), height = 0.25, colour = "grey30") +
  geom_point(size = 2.4, colour = "#2b6a99") +
  geom_errorbarh(data = pooled_row, aes(xmin = lo, xmax = hi), height = 0.3, linewidth = 0.9, colour = "#b5482a") +
  geom_point(data = pooled_row, shape = 18, size = 4.5, colour = "#b5482a") +
  labs(x = "Change in 'my life is worthwhile' (0-10 points) vs. people who stayed employed",
       y = NULL,
       title = "Losing a job and sense of meaning, by country",
       subtitle = "Within-person change, wave 1 to wave 2. Adjusted for baseline meaning and baseline characteristics.",
       caption = "Source: Global Flourishing Study waves 1-2. Countries with 50+ job-loss cases. Bars are 95% CIs (HC1).") +
  theme_minimal(base_size = 11) +
  theme(panel.grid.minor = element_blank(), plot.title.position = "plot")
ggsave("figures/01_forest_job_loss_meaning.png", p_forest, width = 9, height = 6.2, dpi = 200, bg = "white")

# Raw means figure
p_raw <- cohort |>
  filter(!is.na(worth1), !is.na(worth2)) |>
  group_by(group) |>
  summarise(`Wave 1` = mean(worth1), `Wave 2` = mean(worth2), .groups = "drop") |>
  pivot_longer(-group, names_to = "wave", values_to = "mean") |>
  ggplot(aes(wave, mean, group = group, colour = group)) +
  geom_line(linewidth = 1) + geom_point(size = 3) +
  scale_colour_manual(values = c("#7a8b99", "#b5482a", "#d9a441")) +
  labs(x = NULL, y = "Mean 'worthwhile' (0-10)", colour = NULL,
       title = "Raw averages, before any adjustment",
       subtitle = "All people employed at wave 1, grouped by their wave 2 situation") +
  theme_minimal(base_size = 11) + theme(panel.grid.minor = element_blank(), plot.title.position = "plot")
ggsave("figures/02_raw_means_by_group.png", p_raw, width = 7, height = 4.5, dpi = 200, bg = "white")

# ---- 7. Robustness ------------------------------------------------------------
cat("\n==== ROBUSTNESS ====\n")
rob <- list()

# (a) second outcome: understanding purpose in life
pc_pur <- per_country("purpose2", "purpose1"); m_pur <- meta_run(pc_pur)
rob$purpose <- tibble(check = "Outcome = life purpose", est = as.numeric(m_pur$b), lo = m_pur$ci.lb, hi = m_pur$ci.ub, I2 = m_pur$I2)

# (b) survey weights (weights exist for only part of the sample)
cw <- cohort |> filter(!is.na(weight))
pc_w <- map_dfr(keep_countries, function(cn) {
  dd <- cw |> filter(country == cn) |> mutate(across(where(is.factor), droplevels))
  f <- as.formula(paste("worth2 ~ group + worth1 +", covars))
  dd <- dd[complete.cases(dd[, all.vars(f)]), ]
  if (sum(dd$group == "Lost job (unemployed)") < 10) return(NULL)
  facs <- names(Filter(is.factor, dd[, all.vars(f)])); bad <- facs[map_int(dd[facs], nlevels) < 2]
  if (length(bad)) f <- update(f, as.formula(paste(". ~ . -", paste(bad, collapse = " - "))))
  m <- lm(f, data = dd, weights = weight); ct <- coeftest(m, vcov = vcovHC(m, type = "HC1"))
  tibble(country = cn, est = ct["groupLost job (unemployed)", 1], se = ct["groupLost job (unemployed)", 2])
})
m_w <- meta_run(pc_w)
rob$weights <- tibble(check = sprintf("Survey-weighted (%d countries with weights and 10+ cases)", nrow(pc_w)),
                      est = as.numeric(m_w$b), lo = m_w$ci.lb, hi = m_w$ci.ub, I2 = m_w$I2)

# (c) drop self-employed at wave 1
pc_se <- per_country("worth2", "worth1", data = filter(cohort, !self_emp1)); m_se <- meta_run(pc_se)
rob$no_selfemp <- tibble(check = "Drop self-employed at wave 1", est = as.numeric(m_se$b), lo = m_se$ci.lb, hi = m_se$ci.ub, I2 = m_se$I2)

# (d) leave Kenya out
m_nk <- meta_run(filter(pc, country != "Kenya"))
rob$no_kenya <- tibble(check = "Leave Kenya out", est = as.numeric(m_nk$b), lo = m_nk$ci.lb, hi = m_nk$ci.ub, I2 = m_nk$I2)

# (e) lower threshold: 30+ cases
keep30 <- counts$country[counts$`Lost job (unemployed)` >= 30]
pc30 <- per_country("worth2", "worth1", countries = keep30); m30 <- meta_run(pc30)
rob$thr30 <- tibble(check = sprintf("Threshold 30+ cases (%d countries)", length(keep30)), est = as.numeric(m30$b), lo = m30$ci.lb, hi = m30$ci.ub, I2 = m30$I2)

# (f) people who left work for other reasons (same countries), for contrast
pc_oth <- per_country("worth2", "worth1", group_term = "groupLeft work (other)"); m_oth <- meta_run(pc_oth)
rob$left_other <- tibble(check = "Contrast: left work for other reasons", est = as.numeric(m_oth$b), lo = m_oth$ci.lb, hi = m_oth$ci.ub, I2 = m_oth$I2)

# (g) no baseline control for the lagged outcome (change-score style)
cohort_cs <- cohort |> mutate(change = worth2 - worth1)
pc_cs <- per_country("change", "1", data = cohort_cs)  # "1" = intercept only, no lag term
m_cs <- meta_run(pc_cs)
rob$change <- tibble(check = "Outcome = change score (wave 2 minus wave 1)", est = as.numeric(m_cs$b), lo = m_cs$ci.lb, hi = m_cs$ci.ub, I2 = m_cs$I2)

rob_tbl <- bind_rows(tibble(check = "MAIN: worthwhile, 13 countries", est = as.numeric(meta$b), lo = meta$ci.lb, hi = meta$ci.ub, I2 = meta$I2), bind_rows(rob))
print(as.data.frame(rob_tbl), digits = 3)
write_csv(rob_tbl, "data/processed/robustness_summary.csv")

# ---- 8. What this analysis cannot do -----------------------------------------
cat("\nNOTES\n",
    "- Job loss is not random. Falling meaning before the job loss would bias these numbers.\n",
    "  A wave 3 placebo test (meaning change BEFORE job loss) needs wave 3, which is not open yet.\n",
    "- Only about 13 countries meet the case threshold, mostly lower- and middle-income.\n",
    "- Country differences are descriptive. No cultural variable is tested.\n")
