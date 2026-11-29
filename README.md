# Keeping Guests In-House
### What drives on-property spending at a resort hotel, and what it means for Keys resorts

**Tools:** R (tidyverse, ggplot2, broom) · logistic regression · Tableau Public · public hotel booking data

**[View the interactive dashboard on Tableau Public](https://public.tableau.com/app/profile/brandon.means/viz/KeepingGuestsIn-HouseResortGuestSpendingAnalysis/KeepingGuestsIn-HouseWhatDrivesResortDiningPackagesandRepeatStays)**

## The question
A resort earns more when guests eat, drink and stay on property instead of spending that money elsewhere. In the Florida Keys, that money is a big share of every trip: in 2025, Islamorada visitors spent **$560 of their $1,120 per-person trip spend (50%) outside their lodging**, and Keys-wide it was 53%.

So which guests buy dining packages, which stay longer, and which come back?

## Data
| Source | What it gives |
|---|---|
| Hotel Booking Demand dataset (Antonio, Almeida & Nunes, 2019, *Data in Brief* 22) | Real bookings from a resort hotel in the Algarve, Portugal, July 2015 to August 2017: meal plan, nights, party size, booking channel, repeat guest flag, daily rate |
| Monroe County TDC visitor profile studies (2024, 2025), from my [Florida Keys tourism project](https://github.com/brandonlmeans/florida-keys-tourism-analysis) | Keys visitor spending per person, total vs lodging |

US hotels don't publish guest-level booking data, so this public resort dataset is the closest real substitute. The analysis covers **28,242 completed stays** (cancellations, zero-night records and complimentary stays removed).

A **dining package** means the guest booked half board (breakfast + dinner) or full board (all meals) instead of breakfast only or room only.

## Findings

### 1. Who buys a dining package?
**About 1 in 5 stays (20%) include a dining package, and the length of the stay matters most.** Only 12% of 1–2 night stays buy one, against 31% of 5–7 night stays and 33% of 8+ night stays. Families with kids buy more often than adults-only guests at every stay length (39% vs 30% for 5–7 nights).

![Dining package by stay length](charts/1_dining_package_by_stay_and_party.png)

A logistic regression that holds the other factors constant shows what changes the odds:
- **Group bookings: 4.3×** the odds of an online travel agency booking. **Tour operators / offline agents: 2.0×**
- **Families with kids: 1.7×**. **Each extra adult: 1.4×**
- **Each extra night: +10%** in the odds. **Each special request: +14%**
- **Summer is the peak.** Winter, spring and fall have about a third lower odds
- **Corporate bookings: 0.55×** and **repeat guests: 0.63×**, so both are less likely to buy

![Dining package model](charts/2_dining_package_model.png)

### 2. Who stays longer?
The average stay is **4.2 nights**. Tour operator guests stay the longest (6.2 nights) and corporate guests the shortest (2.2). Summer stays average 5.3 nights, compared with 3.0 in winter. Half-board guests stay 5.7 nights against 3.8 for breakfast-only guests, so longer stays and on-property dining go together.

![Nights by channel](charts/3_nights_by_channel.png)

![Monthly](charts/4_monthly_nights_and_dining.png)

Families bring in nearly twice the room revenue per stay of adults-only parties, and a summer stay brings in more than four times a winter stay.

### 3. Who comes back?
**Repeat guests are only 5.4% of stays, and most are business travelers.** 27% of corporate stays come from repeat guests, compared with 1–3% for group, tour operator and online bookings. Compared with first-time guests, repeat guests:
- stay **2.3 nights vs 4.3**
- pay about **26% less per night** (likely negotiated corporate rates)
- bring in **less than half the room revenue per stay**
- book **3 weeks ahead vs 12 weeks**
- buy a dining package **7% of the time vs 21%**

The resort's leisure guests, who stay longer and spend more, almost never come back.

![Repeat share](charts/5_repeat_share_by_channel.png)

## Recommendations for a Keys resort
1. **Offer dining packages at booking to stays of 5+ nights and to families.** They buy at 2–3× the rate of short stays, so make the package easy to add, or the default, on those reservations.
2. **Sell short stays à la carte at check-in.** 1–2 night stays are the largest group (38% of stays) but rarely buy packages. A dinner credit, happy hour offer or breakfast-to-dinner upgrade offered by the front desk fits them better.
3. **Push 3–4 night stays to 5.** Dining uptake nearly doubles from 3–4 nights (17%) to 5–7 nights (31%). "Stay 5, get a dinner" offers move guests across that line.
4. **Build meal-inclusive packages with group planners and tour operators.** These channels already buy packages at 2–4× the online rate.
5. **Start a leisure loyalty program.** Repeat business today comes almost entirely from short corporate stays. A return-visit offer or direct-booking perk for families and long-stay guests targets the guests worth the most.
6. **Give corporate guests quick options.** They rarely buy packages and stay about 2 nights, so grab-and-go breakfast and bar specials fit better than meal plans.

## Limitations
- **The data is from Portugal, 2015–2017,** not the Keys. The patterns, like longer stays and families buying more dining, are common in resort hospitality, but the exact percentages will differ at a Keys property.
- **Meal plan is a proxy for on-property spending.** It shows a package booked in advance, not restaurant, bar or spa spending during the stay.
- **Room revenue = daily rate × nights** in the hotel's own currency, so the analysis compares guest groups rather than quoting dollar amounts. The daily rate may include the meal plan.
- **The model explains part of the picture** (McFadden pseudo R² = 0.09). That's normal for guest-choice data, but many things that affect dining choices, like price, menus and nearby restaurants, aren't in the data.
- **Correlation, not causation.** For example, it can't separate whether longer stays cause dining purchases or guests planning long stays also plan to eat in.

## How to run
1. Install R and RStudio, then run `install.packages(c("tidyverse", "broom"))` once
2. Open `scripts/analysis.R` in RStudio and click **Source**
3. On the first run the script downloads the dataset (16 MB) from the TidyTuesday mirror into `raw/`

```
raw/      hotels.csv (downloaded by the script) and Keys visitor profile data
clean/    tidy summary tables
charts/   PNG charts
results/  logistic regression output and summary.txt
tableau/  data file behind the Tableau dashboard
scripts/  analysis.R (analysis + charts), build_summary_docx.js (Word summary)
```
