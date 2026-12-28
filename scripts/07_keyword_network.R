# Figure 3. Co-occurrence of the keywords (index terms) used in graduate theses
# Exports a co-occurrence matrix; the network was drawn in Gephi 0.9.7
# (see gephi/keywords_en_35.gephi).
# Run from the repository root.

library(tidyverse)
library(tidytext)
library(widyr)

# Pairs that co-occur more than this many times are kept.
# The published figure uses 35 on the full dataset (11,171 theses).
min_cooccurrence <- 12

iletişim_tezleri <- read_csv("data/theses_sample.csv")

# keywords are stored as "Turkish = English ; Turkish = English ; ..."

dizinler <- iletişim_tezleri %>%
  filter(!is.na(dizin)) %>%
  select(tez_no, dizin) %>%
  unnest_tokens(dizin, dizin, token = "regex", pattern = ";") %>%
  separate_wider_delim(dizin, delim = "=", names = c("dizin_tr", "dizin_en"),
                       too_many = "drop", too_few = "align_start") %>%
  mutate(dizin_tr = str_squish(dizin_tr),
         dizin_en = str_squish(dizin_en))

# most common keywords

dizinler %>%
  count(dizin_en, sort = TRUE) %>%
  print(n = 10)

# co-occurrence matrix for Gephi

dizin_pairs_en <- dizinler %>%
  filter(!is.na(dizin_en)) %>%
  pairwise_count(dizin_en, tez_no, sort = TRUE, upper = FALSE) %>%
  filter(n > min_cooccurrence)

dizin_dtm_en <- dizin_pairs_en %>%
  cast_dtm(item1, item2, n) %>%
  as.matrix()

dir.create("output", showWarnings = FALSE)
write.table(dizin_dtm_en, file = "output/keywords_matrix_en.csv",
            row.names = TRUE, col.names = NA, fileEncoding = "UTF-8")
