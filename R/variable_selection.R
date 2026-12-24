# Exploratory, predictive comparison: which variables help predict fatality rates?
# This does NOT estimate the effect of seat belt use (see analysis.R for that).
# Observed rows only, pooled across states and years.
# Run from the repository root:  Rscript R/variable_selection.R

library(AER)    # USSeatBelts data
library(leaps)  # subset selection (AIC, Cp)
library(glmnet) # ridge and LASSO

data("USSeatBelts", package = "AER")
d <- na.omit(USSeatBelts)
f <- log(fatalities) ~ . - state - year
dir.create("figures", showWarnings = FALSE)

## AIC and Cp --------------------------------------------------------------------
x_all <- model.matrix(f, d)[, -1]
p <- ncol(x_all)
s <- summary(regsubsets(f, data = d, nvmax = p))
aic <- nrow(d) * log(s$rss / nrow(d)) + 2 * (seq_along(s$rss) + 1)
for (crit in list(list("AIC", aic), list("Cp", s$cp))) {
  best <- which.min(crit[[2]])
  cat("\n", crit[[1]], "picks", best, "predictors:", names(which(s$which[best, -1])), "\n")
}
png("figures/aic_cp.png", width = 1800, height = 900, res = 150)
par(mfrow = c(1, 2))
plot(seq_along(aic), aic, type = "b", xlab = "Number of predictors", ylab = "AIC")
plot(seq_along(aic), s$cp, type = "b", xlab = "Number of predictors", ylab = "Cp")
dev.off()

## Ridge and LASSO ---------------------------------------------------------------
x <- scale(x_all)
y <- log(d$fatalities)
set.seed(99)
train <- sample(seq_len(nrow(x)), floor(0.7 * nrow(x)))
for (model in c("Ridge", "LASSO")) {
  a <- if (model == "Ridge") 0 else 1
  set.seed(99)
  cv <- cv.glmnet(x[train, ], y[train], alpha = a, nfolds = 10)
  pred <- predict(cv, newx = x[-train, ], s = "lambda.min")
  cat("\n", model, "test MSE:", mean((y[-train] - pred)^2), "\n")
  print(coef(cv, s = "lambda.min"))
}
cat("\nTest MSE of predicting the training mean:", mean((y[-train] - mean(y[train]))^2), "\n")
