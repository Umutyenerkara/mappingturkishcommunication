# Figure 1. Number of communication faculties in Türkiye by year and university type
# Source: Council of Higher Education (CoHE), https://istatistik.yok.gov.tr/
# Run from the repository root.

library(tidyverse)
library(janitor)
library(cowplot)

fakülteler <- read_csv("data/faculties.csv") %>%
  clean_names()

# opening dates

fakülteler <- fakülteler %>%
  mutate(acilis_tarihi_new = dmy(acilis_tarihi),
         acilis_yil = year(acilis_tarihi_new))

# university types

fakülteler %>%
  count(universite_turu, sort = TRUE) %>%
  print()

# cumulative number of faculties

fakülteler_sum <- fakülteler %>%
  count(acilis_yil, universite_turu) %>%
  arrange(acilis_yil) %>%
  group_by(universite_turu) %>%
  mutate(cumulative = cumsum(n)) %>%
  ungroup()

# line chart

figure_1 <- fakülteler_sum %>%
  mutate(universite_turu = fct_recode(universite_turu, Foundation = "VAKIF", State = "DEVLET")) %>%
  ggplot(aes(x = factor(acilis_yil), y = cumulative, color = universite_turu)) +
  geom_point(size = 3) +
  geom_line(aes(group = universite_turu)) +
  geom_text(aes(label = cumulative), vjust = -0.7, show.legend = FALSE) +
  scale_colour_manual(values = c("State" = "orange", "Foundation" = "#1380A1")) +
  labs(x = NULL, y = NULL, color = "University Type") +
  theme_minimal_hgrid(14)

dir.create("output", showWarnings = FALSE)
ggsave("output/figure_1_university_type.png", figure_1, width = 15, height = 8, bg = "white")
