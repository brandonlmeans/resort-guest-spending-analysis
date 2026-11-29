# =============================================================================
# Keeping Guests In-House: What Drives On-Property Spending at a Resort Hotel
# Author: Brandon Means
#
# Questions
#   1. Which guests buy a dining package (half board / full board)?
#   2. Which guests stay longer?
#   3. Who comes back, and what is a repeat guest worth?
#
# Data
#   Hotel Booking Demand (Antonio, Almeida & Nunes, 2019, Data in Brief 22).
#   Real bookings from a resort hotel in the Algarve, Portugal, Jul 2015 - Aug 2017.
#   Downloaded automatically from the TidyTuesday mirror on first run.
#   Keys context: Monroe County TDC visitor profile studies (2024, 2025).
#
# How to run (RStudio): open this file and click "Source" (top right of the editor).
# Outputs: clean/ (tidy tables), charts/ (PNG), results/ (model + summary).
# =============================================================================

suppressPackageStartupMessages({
  library(tidyverse)
  library(broom)
})

# --- Work from the project folder (the folder that contains scripts/) --------
if (requireNamespace("rstudioapi", quietly = TRUE) && rstudioapi::isAvailable()) {
  script_path <- rstudioapi::getSourceEditorContext()$path
  if (nzchar(script_path)) setwd(dirname(dirname(script_path)))
}
for (d in c("raw", "clean", "charts", "results")) dir.create(d, showWarnings = FALSE)
cat("Working folder:", getwd(), "\n")

# --- 1. Get the data ---------------------------------------------------------
data_url  <- "https://raw.githubusercontent.com/rfordatascience/tidytuesday/master/data/2020/2020-02-11/hotels.csv"
data_file <- "raw/hotels.csv"
if (!file.exists(data_file)) {
  cat("Downloading hotel booking data (about 16 MB)...\n")
  download.file(data_url, data_file, mode = "wb")
}
raw <- read_csv(data_file, show_col_types = FALSE)
stopifnot(nrow(raw) == 119390)

# --- 2. Clean ------------------------------------------------------------------
# Keep the resort hotel (closest to a Keys resort) and only stays that happened.
seasons <- c(December = "Winter", January = "Winter", February = "Winter",
             March = "Spring", April = "Spring", May = "Spring",
             June = "Summer", July = "Summer", August = "Summer",
             September = "Fall", October = "Fall", November = "Fall")

stays <- raw %>%
  filter(hotel == "Resort Hotel", is_canceled == 0) %>%
  mutate(
    nights        = stays_in_weekend_nights + stays_in_week_nights,
    children      = replace_na(children, 0),
    kids          = children + babies,
    party         = if_else(kids > 0, "Family with kids", "Adults only"),
    meal          = case_when(meal == "BB" ~ "Breakfast only",
                              meal == "HB" ~ "Half board",
                              meal == "FB" ~ "Full board",
                              TRUE         ~ "Room only"),   # SC and Undefined = no meals
    dining_package = meal %in% c("Half board", "Full board"),
    month         = factor(arrival_date_month, levels = month.name),
    season        = factor(seasons[as.character(arrival_date_month)],
                           levels = c("Winter", "Spring", "Summer", "Fall")),
    stay_length   = cut(nights, breaks = c(0, 2, 4, 7, Inf),
                        labels = c("1-2 nights", "3-4 nights", "5-7 nights", "8+ nights")),
    repeat_guest  = if_else(is_repeated_guest == 1, "Repeat guest", "First-time guest"),
    room_revenue  = adr * nights,
    booked_weeks_ahead = lead_time / 7
  ) %>%
  # Drop zero-night records, free (complimentary) stays and bad rates
  filter(nights >= 1, adults >= 1, adr > 0, market_segment != "Complementary") %>%
  mutate(market_segment = fct_relevel(factor(market_segment), "Online TA"),
         season = fct_relevel(season, "Summer"))

cat("Completed resort stays analyzed:", nrow(stays), "\n")
write_csv(stays %>% select(arrival_date_year, month, season, nights, stay_length, adults, kids, party,
                           meal, dining_package, market_segment, customer_type, repeat_guest,
                           lead_time, total_of_special_requests, adr, room_revenue),
          "clean/resort_stays_clean.csv")

# --- Shared chart style --------------------------------------------------------
BLUE <- "#1F4E79"; GREY <- "#9E9E9E"; LIGHT <- "#C9D6E3"
theme_portfolio <- theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold"),
        plot.caption = element_text(colour = "#666666", size = 8, hjust = 0),
        panel.grid.minor = element_blank(),
        panel.grid.major.x = element_blank())
src <- "Source: Hotel Booking Demand dataset (Antonio et al., 2019), resort hotel, completed stays 2015-2017"
pct <- scales::percent_format(accuracy = 1)

# --- 3. Question 1: who buys a dining package? --------------------------------
overall_dining <- mean(stays$dining_package)

dining_by <- function(var) {
  stays %>% group_by(group = .data[[var]]) %>%
    summarise(stays = n(), dining_package_rate = mean(dining_package), .groups = "drop") %>%
    mutate(variable = var, group = as.character(group))
}
dining_table <- map_dfr(c("party", "stay_length", "season", "market_segment",
                          "customer_type", "repeat_guest"), dining_by) %>%
  select(variable, group, stays, dining_package_rate)
write_csv(dining_table, "clean/dining_package_rates.csv")

# Logistic regression: odds of buying a dining package
dining_model <- glm(dining_package ~ nights + party + adults + season + market_segment +
                      repeat_guest + booked_weeks_ahead + total_of_special_requests,
                    data = stays, family = binomial)
model_table <- tidy(dining_model, exponentiate = TRUE, conf.int = TRUE) %>%
  mutate(across(c(estimate, conf.low, conf.high), ~ round(.x, 3)),
         p.value = signif(p.value, 3)) %>%
  rename(odds_ratio = estimate)
write_csv(model_table, "results/dining_package_model.csv")
pseudo_r2 <- 1 - dining_model$deviance / dining_model$null.deviance

# Chart 1: dining package rate by stay length and party type
c1 <- stays %>% group_by(stay_length, party) %>%
  summarise(rate = mean(dining_package), n = n(), .groups = "drop") %>%
  ggplot(aes(stay_length, rate, fill = party)) +
  geom_col(position = position_dodge(width = 0.8), width = 0.75) +
  geom_text(aes(label = pct(rate)), position = position_dodge(width = 0.8), vjust = -0.4, size = 3.5) +
  geom_hline(yintercept = overall_dining, linetype = "dashed", colour = "#C0392B") +
  annotate("text", x = 0.5, y = overall_dining + 0.02, hjust = 0, size = 3.3, colour = "#C0392B",
           label = paste0("All guests: ", pct(overall_dining))) +
  scale_fill_manual(values = c("Adults only" = GREY, "Family with kids" = BLUE)) +
  scale_y_continuous(labels = pct, expand = expansion(mult = c(0, 0.12))) +
  labs(title = "Longer stays and families are far more likely to buy a dining package",
       subtitle = "Share of stays booked with half board or full board",
       x = NULL, y = NULL, fill = NULL, caption = src) +
  theme_portfolio + theme(legend.position = "top")
ggsave("charts/1_dining_package_by_stay_and_party.png", c1, width = 9, height = 5.5, dpi = 160, bg = "white")

# Chart 2: what raises or lowers the odds (model)
label_terms <- c(nights = "Each extra night", `partyFamily with kids` = "Family with kids",
                 adults = "Each extra adult", seasonWinter = "Winter (vs summer)",
                 seasonSpring = "Spring (vs summer)", seasonFall = "Fall (vs summer)",
                 market_segmentCorporate = "Corporate (vs online travel agency)",
                 market_segmentDirect = "Booked direct (vs online travel agency)",
                 market_segmentGroups = "Group booking (vs online travel agency)",
                 `market_segmentOffline TA/TO` = "Tour operator / offline agent (vs online)",
                 `repeat_guestRepeat guest` = "Repeat guest",
                 booked_weeks_ahead = "Each extra week booked ahead",
                 total_of_special_requests = "Each special request")
c2 <- model_table %>% filter(term != "(Intercept)") %>%
  mutate(label = coalesce(label_terms[term], term),
         direction = if_else(odds_ratio >= 1, "Raises the odds", "Lowers the odds"),
         label = fct_reorder(label, odds_ratio)) %>%
  ggplot(aes(odds_ratio, label, colour = direction)) +
  geom_vline(xintercept = 1, colour = "#BBBBBB") +
  geom_linerange(aes(xmin = conf.low, xmax = conf.high), linewidth = 0.8) +
  geom_point(size = 3) +
  scale_x_log10() +
  scale_colour_manual(values = c("Raises the odds" = BLUE, "Lowers the odds" = GREY)) +
  labs(title = "What makes a guest more likely to buy a dining package",
       subtitle = "Logistic regression odds ratios with 95% confidence intervals (log scale; 1 = no effect)",
       x = "Odds ratio", y = NULL, colour = NULL, caption = src) +
  theme_portfolio + theme(legend.position = "top", panel.grid.major.y = element_blank())
ggsave("charts/2_dining_package_model.png", c2, width = 9, height = 6, dpi = 160, bg = "white")

# --- 4. Question 2: who stays longer? -----------------------------------------
stay_by <- function(var) {
  stays %>% group_by(group = .data[[var]]) %>%
    summarise(stays = n(), avg_nights = mean(nights), median_nights = median(nights),
              avg_room_revenue = mean(room_revenue), .groups = "drop") %>%
    mutate(variable = var, group = as.character(group))
}
stay_table <- map_dfr(c("party", "season", "market_segment", "customer_type", "meal", "repeat_guest"), stay_by) %>%
  select(variable, group, stays, avg_nights, median_nights, avg_room_revenue) %>%
  mutate(across(c(avg_nights, avg_room_revenue), ~ round(.x, 2)))
write_csv(stay_table, "clean/length_of_stay.csv")

monthly <- stays %>% group_by(month) %>%
  summarise(stays = n(), avg_nights = mean(nights), dining_package_rate = mean(dining_package),
            avg_adr = mean(adr), .groups = "drop")
write_csv(monthly %>% mutate(across(where(is.double), ~ round(.x, 3))), "clean/monthly_profile.csv")

# Chart 3: average nights by booking channel
c3 <- stays %>% group_by(market_segment) %>%
  summarise(avg_nights = mean(nights), n = n(), .groups = "drop") %>%
  mutate(market_segment = fct_reorder(market_segment, avg_nights)) %>%
  ggplot(aes(avg_nights, market_segment)) +
  geom_col(fill = BLUE, width = 0.7) +
  geom_text(aes(label = sprintf("%.1f nights", avg_nights)), hjust = -0.1, size = 3.5) +
  scale_x_continuous(expand = expansion(mult = c(0, 0.15))) +
  labs(title = "Tour operator guests stay the longest, over 6 nights on average",
       subtitle = "Average nights per completed stay, by booking channel",
       x = NULL, y = NULL, caption = src) +
  theme_portfolio + theme(panel.grid.major.y = element_blank())
ggsave("charts/3_nights_by_channel.png", c3, width = 9, height = 5, dpi = 160, bg = "white")

# Chart 4: by month, length of stay and dining package rate
c4 <- monthly %>%
  select(month, `Average nights` = avg_nights, `Dining package rate (%)` = dining_package_rate) %>%
  mutate(`Dining package rate (%)` = `Dining package rate (%)` * 100) %>%
  pivot_longer(-month) %>%
  ggplot(aes(month, value, group = name)) +
  geom_line(colour = BLUE, linewidth = 1.2) + geom_point(colour = BLUE, size = 2) +
  facet_wrap(~ name, ncol = 1, scales = "free_y") +
  scale_x_discrete(labels = month.abb) +
  labs(title = "Late summer brings the longest stays and the most dining packages",
       x = NULL, y = NULL, caption = src) +
  theme_portfolio + theme(strip.text = element_text(face = "bold", hjust = 0))
ggsave("charts/4_monthly_nights_and_dining.png", c4, width = 9, height = 6, dpi = 160, bg = "white")

# --- 5. Question 3: who comes back? -------------------------------------------
total_stays <- nrow(stays)
repeat_table <- stays %>% group_by(repeat_guest) %>%
  summarise(stays = n(), share_of_stays = n() / total_stays, avg_nights = mean(nights),
            avg_adr = mean(adr), avg_room_revenue = mean(room_revenue),
            dining_package_rate = mean(dining_package),
            avg_special_requests = mean(total_of_special_requests),
            avg_lead_time_days = mean(lead_time), .groups = "drop") %>%
  mutate(across(where(is.double), ~ round(.x, 3)))
write_csv(repeat_table, "clean/repeat_vs_first_time.csv")

repeat_by_segment <- stays %>% group_by(market_segment) %>%
  summarise(stays = n(), repeat_share = mean(repeat_guest == "Repeat guest"), .groups = "drop") %>%
  arrange(desc(repeat_share))
write_csv(repeat_by_segment %>% mutate(repeat_share = round(repeat_share, 3)), "clean/repeat_share_by_channel.csv")

# Chart 5: repeat share by booking channel
c5 <- repeat_by_segment %>%
  mutate(market_segment = fct_reorder(as.character(market_segment), repeat_share)) %>%
  ggplot(aes(repeat_share, market_segment)) +
  geom_col(fill = BLUE, width = 0.7) +
  geom_text(aes(label = pct(repeat_share)), hjust = -0.15, size = 3.5) +
  scale_x_continuous(labels = pct, expand = expansion(mult = c(0, 0.15))) +
  labs(title = "Repeat guests come through corporate and direct bookings",
       subtitle = "Share of completed stays by a returning guest, by booking channel",
       x = NULL, y = NULL, caption = src) +
  theme_portfolio + theme(panel.grid.major.y = element_blank())
ggsave("charts/5_repeat_share_by_channel.png", c5, width = 9, height = 5, dpi = 160, bg = "white")

# --- 6. Keys context: how much visitors spend outside the room -----------------
keys <- read_csv("raw/keys_visitor_profile_2024_2025.csv", show_col_types = FALSE) %>%
  mutate(non_lodging_spend_per_person_usd = spend_per_person_usd - lodging_spend_per_person_usd,
         non_lodging_share = non_lodging_spend_per_person_usd / spend_per_person_usd)
write_csv(keys %>% mutate(non_lodging_share = round(non_lodging_share, 3)), "clean/keys_spend_outside_room.csv")

# --- 7. Summary of the numbers used in the README -------------------------------
f <- function(x) sprintf("%.1f%%", 100 * x)
g <- function(df, var, grp, col) df %>% filter(variable == var, group == grp) %>% pull({{ col }})
rv <- function(col, grp) repeat_table[[col]][repeat_table$repeat_guest == grp]
lines <- c(
  sprintf("Completed resort stays analyzed: %d", nrow(stays)),
  sprintf("Dining package rate overall: %s", f(overall_dining)),
  sprintf("Dining package rate, families: %s | adults only: %s",
          f(g(dining_table, "party", "Family with kids", dining_package_rate)),
          f(g(dining_table, "party", "Adults only", dining_package_rate))),
  paste0("Dining package rate by stay length: ",
         paste(sprintf("%s %s", dining_table$group[dining_table$variable == "stay_length"],
                       f(dining_table$dining_package_rate[dining_table$variable == "stay_length"])), collapse = " | ")),
  paste0("Dining package rate by season: ",
         paste(sprintf("%s %s", dining_table$group[dining_table$variable == "season"],
                       f(dining_table$dining_package_rate[dining_table$variable == "season"])), collapse = " | ")),
  paste0("Dining package rate by channel: ",
         paste(sprintf("%s %s", dining_table$group[dining_table$variable == "market_segment"],
                       f(dining_table$dining_package_rate[dining_table$variable == "market_segment"])), collapse = " | ")),
  sprintf("Model McFadden pseudo R-squared: %.3f", pseudo_r2),
  sprintf("Average nights overall: %.2f", mean(stays$nights)),
  paste0("Average nights by channel: ",
         paste(sprintf("%s %.2f", stay_table$group[stay_table$variable == "market_segment"],
                       stay_table$avg_nights[stay_table$variable == "market_segment"]), collapse = " | ")),
  paste0("Average nights by meal plan: ",
         paste(sprintf("%s %.2f", stay_table$group[stay_table$variable == "meal"],
                       stay_table$avg_nights[stay_table$variable == "meal"]), collapse = " | ")),
  sprintf("Repeat guests: %s of stays", f(rv("share_of_stays", "Repeat guest"))),
  sprintf("Repeat vs first-time: nights %.2f vs %.2f | ADR %.2f vs %.2f | room revenue %.0f vs %.0f | lead time %.0f vs %.0f days",
          rv("avg_nights", "Repeat guest"), rv("avg_nights", "First-time guest"),
          rv("avg_adr", "Repeat guest"), rv("avg_adr", "First-time guest"),
          rv("avg_room_revenue", "Repeat guest"), rv("avg_room_revenue", "First-time guest"),
          rv("avg_lead_time_days", "Repeat guest"), rv("avg_lead_time_days", "First-time guest")),
  paste0("Repeat share by channel: ",
         paste(sprintf("%s %s", as.character(repeat_by_segment$market_segment), f(repeat_by_segment$repeat_share)), collapse = " | ")),
  paste0("Keys spend outside the room (share of trip spend): ",
         paste(sprintf("%s %d %s", keys$district, keys$year, f(keys$non_lodging_share)), collapse = " | "))
)
writeLines(lines, "results/summary.txt")
cat("\n", paste(lines, collapse = "\n"), "\n\nDone. Charts are in charts/, tables in clean/, model in results/.\n")
