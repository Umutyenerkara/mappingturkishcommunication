# Descriptive statistics of the graduate theses: degree, department and university,
# and the cumulative number of theses by year
# Run from the repository root.

library(tidyverse)
library(cowplot)
library(ggrepel)

iletişim_tezleri <- read_csv("data/theses_sample.csv")

# master's theses and PhD dissertations

iletişim_tezleri %>% count(tez_tür, sort = TRUE) %>% print()

# departments and universities with the most theses

iletişim_tezleri %>% count(ana_bilim_dalı, sort = TRUE) %>% print(n = 10)
iletişim_tezleri %>% count(üniversite, sort = TRUE) %>% print(n = 10)

# cumulative number of theses

tez_sum <- iletişim_tezleri %>%
  mutate(tez_tür = fct_recode(tez_tür, Masters = "Yüksek Lisans", PhD = "Doktora")) %>%
  count(yıl, tez_tür) %>%
  group_by(tez_tür) %>%
  mutate(cumulative = cumsum(n)) %>%
  ungroup()

figure <- tez_sum %>%
  ggplot(aes(x = yıl, y = cumulative, color = tez_tür)) +
  geom_line() +
  geom_label_repel(data = tez_sum %>% group_by(tez_tür) %>% slice_max(yıl, n = 1),
                   aes(label = cumulative), nudge_x = 1, color = "black", fill = "white") +
  scale_colour_manual(values = c("PhD" = "orange", "Masters" = "#1380A1")) +
  scale_x_continuous(breaks = seq(1968, 2023, by = 5)) +
  labs(x = NULL, y = NULL, color = "Dissertation Type") +
  theme_minimal_hgrid(14)

dir.create("output", showWarnings = FALSE)
ggsave("output/theses_by_year.png", figure, width = 12, height = 7, bg = "white")
