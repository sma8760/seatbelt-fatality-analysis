# Does higher seat belt use reduce fatality rates?
# US states and DC, 1983-1997. Run from the repository root:  Rscript R/analysis.R

library(AER)      # data, ivreg (instrumental variables), coeftest
library(sandwich) # clustered standard errors
library(mice)    # multiple imputation
library(lattice) # panel plots

dir.create("figures", showWarnings = FALSE)
save_png <- function(name, width = 1600, height = 1200) {
  png(file.path("figures", name), width = width, height = height, res = 150)
}

data("USSeatBelts", package = "AER")
d <- USSeatBelts
d$yr <- as.numeric(as.character(d$year))

## 1. Explore the data -----------------------------------------------------------
cat("Missing seatbelt values:", sum(is.na(d$seatbelt)), "of", nrow(d), "\n")
save_png("seatbelt_by_state.png")
print(xyplot(seatbelt ~ yr | state, data = d, type = "l", xlab = "Year"))
dev.off()
save_png("fatalities_by_state.png")
print(xyplot(fatalities ~ yr | state, data = d, type = "l", xlab = "Year"))
dev.off()

## 2. Models on observed data ----------------------------------------------------
# Controls are chosen by reasoning (other things that affect road safety).
# enforce is left out of the regressors: it is used as an instrument in step 3.
base <- log(fatalities) ~ seatbelt + speed65 + speed70 + drinkage + alcohol + log(income) + age
obs <- d[!is.na(d$seatbelt), ]

# State-clustered standard errors; df = number of states - 1
clustered <- function(m) coeftest(m, vcov. = vcovCL(m, cluster = obs$state, type = "HC1"), df = 50)
show <- function(title, m) {
  ct <- clustered(m)
  cat("\n---", title, "---\n")
  print(round(ct[!grepl("^state|^year|Intercept", rownames(ct)), ], 4))
}

pooled   <- lm(base, data = obs)
state_fe <- lm(update(base, . ~ . + state), data = obs)
two_way  <- lm(update(base, . ~ . + state + year), data = obs)

## 3. Instrumental variables -----------------------------------------------------
# Enforcement laws shift belt use; assumed to affect fatalities only through use.
iv <- ivreg(log(fatalities) ~ seatbelt + speed65 + speed70 + drinkage + alcohol +
              log(income) + age + state + year |
              enforce + speed65 + speed70 + drinkage + alcohol + log(income) + age + state + year,
            data = obs)

show("Pooled", pooled); show("State fixed effects", state_fe)
show("State + year fixed effects", two_way); show("Instrumental variables", iv)

first <- lm(seatbelt ~ enforce + speed65 + speed70 + drinkage + alcohol + log(income) + age +
              state + year, data = obs)
show("First stage (effect of laws on belt use)", first)
# Cluster-robust test that both instruments are zero in the first stage
z <- grep("^enforce", names(coef(first)))
V <- vcovCL(first, cluster = obs$state, type = "HC1")[z, z]
cat("\nFirst-stage F (clustered):", drop(t(coef(first)[z]) %*% solve(V) %*% coef(first)[z]) / length(z), "\n")
cat("\nDiagnostics (usual, not clustered, errors)\n")
print(summary(iv, diagnostics = TRUE)$diagnostics)

# Sensitivity: main model with enforce added as a control
with_enforce <- lm(update(base, . ~ . + enforce + state + year), data = obs)
show("State + year FE, controlling for enforce", with_enforce)

## 4. Multiple imputation --------------------------------------------
# mice drops predictors with tiny variance, so impute using log(fatalities)
for_imp <- USSeatBelts
for_imp$fatalities <- log(for_imp$fatalities)
imp <- mice(for_imp, m = 20, method = "pmm", seed = 531, printFlag = FALSE)
stopifnot(!"fatalities" %in% imp$loggedEvents$out)

fits <- lapply(1:imp$m, function(i) {
  m <- lm(fatalities ~ seatbelt + speed65 + speed70 + drinkage + alcohol +   # already logged
            log(income) + age + state + year, data = complete(imp, i))
  c(coef(m)["seatbelt"], vcovCL(m, cluster = d$state, type = "HC1")["seatbelt", "seatbelt"])
})
fits <- do.call(rbind, fits)
p <- pool.scalar(fits[, 1], fits[, 2], n = 51, k = 1)
mi <- c(estimate = p$qbar, se = sqrt(p$t),
        p = 2 * pt(-abs(p$qbar / sqrt(p$t)), df = p$df))
cat("\nState + year FE with multiple imputation: seatbelt\n"); print(round(mi, 4))

## 5. Figures --------------------------------------------------------------------
models <- list("Pooled" = pooled, "State FE" = state_fe, "State + year FE + enforce" = with_enforce,
               "State + year FE" = two_way, "IV" = iv)
rows <- t(sapply(models, function(m) clustered(m)["seatbelt", 1:2]))
est <- c(rows[, 1], mi["estimate"]); err <- c(rows[, 2], mi["se"])
labels <- c(names(models), "State + year FE (imputed)")
crit <- qt(0.975, df = 50)

save_png("seatbelt_estimates.png", 1600, 800)
par(mar = c(5, 14, 3, 2))
k <- length(est)
plot(est, k:1, xlim = range(est - crit * err, est + crit * err, 0), pch = 19,
     yaxt = "n", ylab = "", xlab = "Effect of seatbelt on log(fatalities), 95% interval",
     main = "The answer depends on the comparison")
segments(est - crit * err, k:1, est + crit * err, k:1)
abline(v = 0, lty = 2)
axis(2, at = k:1, labels = labels, las = 1)
dev.off()

save_png("residuals.png")
plot(fitted(two_way), resid(two_way), xlab = "Fitted log(fatalities)", ylab = "Residual")
abline(h = 0, lty = 2)
dev.off()

sessionInfo()
