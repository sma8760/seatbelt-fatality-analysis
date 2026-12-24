# Figure 1: state maps of fatality rate and seat belt use (averages, 1983-1997)
# A rebuild: the original code for this figure was not in the report.
# install.packages(c("AER", "ggplot2", "maps", "mapproj", "gridExtra"))
library(ggplot2)
library(gridExtra)
data("USSeatBelts", package = "AER")

# One value per state (seatbelt: observed values only)
avg <- aggregate(cbind(fatalities, seatbelt) ~ state, data = USSeatBelts,
                 FUN = function(v) mean(v, na.rm = TRUE), na.action = na.pass)
avg$region <- tolower(state.name[match(avg$state, state.abb)])
avg$region[avg$state == "DC"] <- "district of columbia"

# Join to map outlines (lower 48 and DC), keeping the drawing order
us <- map_data("state")
m <- merge(us, avg, by = "region", sort = FALSE)
m <- m[order(m$order), ]

state_map <- function(var, low, high) {
  ggplot(m, aes(long, lat, group = group, fill = .data[[var]])) +
    geom_polygon(colour = "white") +
    coord_map("albers", lat0 = 29.5, lat1 = 45.5) +
    scale_fill_gradient(low = low, high = high, name = var)
}

dir.create("figures", showWarnings = FALSE)
g <- arrangeGrob(state_map("fatalities", "white", "#7f2a1d"),
                 state_map("seatbelt", "#dcfc92", "#54843c"), ncol = 2)
ggsave("figures/figure1_maps.png", g, width = 11, height = 3.5, dpi = 150)
