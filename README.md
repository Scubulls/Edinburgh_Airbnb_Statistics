# Edinburgh Airbnb Statistics

An exploratory analysis in R of 13,245 Airbnb listings in Edinburgh, joined with 2,366 property assessments by the city council. The main question: **is the council assessing all neighbourhoods equally?**

It is not. The council assessed **49% of the listings in Leith**, but only 7–13% of those in every other neighbourhood.

```mermaid
xychart-beta horizontal
    title "Share of listings assessed by the council (%)"
    x-axis ["Leith", "West End", "Bruntsfield", "Old Town", "Morningside", "Marchmont", "Haymarket", "Southside", "Newington", "Cannonmills", "Stockbridge", "New Town", "Tollcross"]
    y-axis "Assessed (%)" 0 --> 50
    bar [49.2, 13.3, 13.1, 11.3, 11.0, 11.0, 10.6, 10.2, 9.6, 9.5, 9.2, 8.8, 7.4]
```

Leith has the most listings (3,134), but that doesn't explain the gap: at the 10.5% average rate of the other neighbourhoods, it would have about 330 assessments instead of 1,543. The data doesn't say why Leith was assessed more.

## Interactive report

[`report.html`](report.html) covers assessments, ratings, guest scores and prices, with a map and charts you can explore. GitHub shows its source code, so download the file and open it in a browser. It is built from [`report.Rmd`](report.Rmd).

## Other findings

| Question | Answer |
|---|---|
| Which listing with a perfect score of 100 has the most reviews? | [860170](https://www.airbnb.com/rooms/860170) in Old Town, with 612 reviews |
| Which variables have the most missing values? | `neighbourhood` (17.3%) and `review_scores_rating` (16.4%) |
| What does a night for four cost in Southside? | £39 to £450, with a mean of £120.33 (118 listings that accommodate exactly four) |
| How many listings have more bathrooms than bedrooms, after rounding bathrooms up? | 963, of which 261 are listed with no bedroom |

## How it works

The analysis is in [`edinburgh_airbnb.Rmd`](edinburgh_airbnb.Rmd). It uses:

- **dplyr** to filter, summarise and join the two data sets by listing `id`
- **visdat** to show where values are missing
- **ggplot2** to plot the assessed listings by neighbourhood

## Data

| File | Rows | Contents |
|---|---|---|
| `edibnb.csv` | 13,245 | Price per night, neighbourhood, capacity, rooms, review score and number of reviews for each listing. See the [variable descriptions](https://tidyverse.github.io/dsbox/reference/edibnb.html). |
| `council_assessments.csv` | 2,366 | Listing `id`, council rating (`good`, `adequate` or `poor`) and assessment date, from February to September 2022 |
| `map/edinburgh_map.json` | – | Simplified shapes for the map in the report, made by [`map/prepare_map.R`](map/prepare_map.R) |

The map contains City of Edinburgh Council data, licensed under the [Open Government Licence v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/), and data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), available under the Open Database License.

The 2,294 listings without a neighbourhood are left out of the neighbourhood comparison. None of them was assessed.

Both CSV files came with the course assignment, so treat the council figures as exercise data, not an official record.

## Run it

You need [R](https://cran.r-project.org/) and [RStudio](https://posit.co/download/rstudio-desktop/). Clone the repository, then install the packages:

```r
install.packages(c("tidyverse", "visdat", "naniar", "rmarkdown"))
```

Open `edinburgh_airbnb.Rmd` in RStudio and select **Knit** to build the HTML version. Do the same with `report.Rmd` to rebuild the interactive report.

## About

I wrote this in April 2023 as the first homework for my DS2 course. The exercise questions come from the course.

Cover photo in the report by Peiheng Yang on Unsplash.
