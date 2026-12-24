# Does Higher Seat Belt Use Reduce Fatality Rates?

Evidence from 50 US states and DC, 1983-1997.

## Answer
The evidence suggests **yes, modestly**. Comparing each state with itself and removing national year
effects, a 10 percentage point rise in belt use goes with about **1.6% fewer fatalities per mile**
(p = 0.03). The instrumental variable estimate is similar in direction and larger (about 2.1%),
but too imprecise to be conclusive (p = 0.12).

![Seat belt estimates across models](figures/seatbelt_estimates.png)

## Data
`USSeatBelts` from the R package `AER` (Cohen and Einav, 2003): 765 state-year observations.

| Variable | Role |
|---|---|
| `fatalities` (per million traffic miles) | Outcome, logged |
| `seatbelt` (self-reported use rate) | Variable of interest |
| `enforce` (none, primary, secondary) | Instrument |
| `speed65`, `speed70`, `drinkage`, `alcohol`, `income`, `age` | Controls |

`seatbelt` is missing in 209 rows, all in 1983-1989. The main models use the 556 observed rows.

## Method
1. **Pooled regression**, as a baseline.
2. **State fixed effects**, which remove lasting differences between states.
3. **State and year fixed effects** (main model), which also remove national changes over time.
4. **Instrumental variables**: enforcement laws predict belt use, isolating variation linked to the laws.
5. **Multiple imputation** (20 data sets) as a check on the missing values.

Standard errors are clustered by state. Controls were chosen by reasoning, not automated selection.

## Results
Effect of `seatbelt` (0 to 1 scale) on `log(fatalities)`:

| Model | Estimate | Std. error | p |
|---|---|---|---|
| Pooled | 0.285 | 0.134 | 0.038 |
| State fixed effects | -0.276 | 0.079 | 0.001 |
| **State + year fixed effects** | **-0.159** | **0.071** | **0.030** |
| Instrumental variables | -0.210 | 0.131 | 0.116 |
| State + year FE, imputed | -0.169 | 0.074 | 0.028 |

**The sign flips** from positive to negative once each state is compared with itself. The pooled
result mixes the effect of belts with differences between states and between years.

**Instrument strength.** Primary laws go with about 21 points more belt use and secondary laws with
about 11 points (first-stage F of about 51, clustered), so the instruments are not weak.
The overidentification test does not reject (p = 0.43), and the Wu-Hausman test does not show a clear
difference from ordinary fixed effects (p = 0.61). Both tests use unclustered errors.

## Exploratory: predicting fatality rates
`R/variable_selection.R` asks a different question: which variables help **predict** `log(fatalities)`?
It uses the 556 observed rows, pooled, without state or year effects.

- AIC and Cp both pick five predictors: `speed70`, `alcohol`, `income`, primary and secondary enforcement.
- LASSO drops `seatbelt`, `drinkage` and `age`. `income` has the largest coefficient.
- Test MSE is 0.035 for both ridge and LASSO, against 0.064 for predicting the average.

These coefficients are not effects. A variable can add little to prediction in pooled data and still
matter in the within-state comparison above.

## Limitations
- **Specification matters.** Adding `enforce` as a control weakens the main estimate to -0.14 (p = 0.11), so it is no longer significant.
- The instrument assumes laws affect fatalities only through belt use. A law passed alongside other
  safety campaigns would break this.
- Factors that change within a state over time may be omitted.
- Belt use is self-reported.
- Control coefficients should not be read as causal effects.
- The data end in 1997.

## Next steps
An event study around law adoption, and a check of whether laws were introduced alongside other safety measures.

## Run it
```r
install.packages(c("AER", "sandwich", "mice", "lattice", "leaps", "glmnet"))
```
```bash
Rscript R/analysis.R
Rscript R/variable_selection.R
```
Run from the repository root. Figures are saved to `figures/`.

## Files
- `R/analysis.R`: the main analysis.
- `R/variable_selection.R`: AIC, Cp, ridge and LASSO (predictive only).
- `R/figure1.R`: state maps.
- `report/seatbelt_report.pdf`: the original 2020 course report (MATH 531, Group 05). Its question and results differ.

## Reference
Cohen, A. and Einav, L. (2003). The effects of mandatory seat belt laws on driving behavior and
traffic fatalities. *The Review of Economics and Statistics*, 85(4), 828-843.
