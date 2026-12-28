# Figure 2. Co-occurrence of the self-reported research areas of communication scholars
# Source: CoHE Academic, https://akademik.yok.gov.tr/
# Exports a co-occurrence matrix; the network was drawn in Gephi 0.9.7
# (see gephi/research_areas_en.gephi).
# Run from the repository root.

library(tidyverse)
library(tidytext)
library(widyr)

# Pairs that co-occur more than this many times are kept.
# The published figure uses 5 on the full dataset (2,102 scholars).
min_cooccurrence <- 1

akademisyenler <- read_csv("data/scholars_research_areas_sample.csv")

# `alan` holds: ", basic field, main field, research area 1 ; research area 2 ; ... ,"

# basic field (temel alan)

akademisyenler_alanlar <- akademisyenler %>%
  mutate(temel_alan = str_squish(str_extract(alan, "(?<=,)[^,]*(?=,)")),
         alan = str_remove(alan, "(?<=,)[^,]*(?=,)"))

# main field (ana alan)

akademisyenler_alanlar <- akademisyenler_alanlar %>%
  mutate(ana_alan = str_squish(str_extract(alan, "(?<=,,)[^,]*(?=,)")),
         alan = str_remove(alan, "(?<=,,)[^,]*(?=,)"))

# research areas

araştırma_alanları <- akademisyenler_alanlar %>%
  mutate(alan = str_remove_all(alan, ",")) %>%
  select(scholar_id, alan) %>%
  unnest_tokens(araştırma_alanı, alan, token = "regex", pattern = ";") %>%
  mutate(araştırma_alanı = str_squish(araştırma_alanı))

# counts (an empty research area means "not reported")

araştırma_alanları %>%
  count(araştırma_alanı, sort = TRUE) %>%
  print(n = 11)

# co-occurrence matrix for Gephi

araştırma_alanı_pairs <- araştırma_alanları %>%
  pairwise_count(araştırma_alanı, scholar_id, sort = TRUE, upper = FALSE) %>%
  filter(n > min_cooccurrence)

araştırma_alanı_dtm <- araştırma_alanı_pairs %>%
  cast_dtm(item1, item2, n) %>%
  as.matrix()

dir.create("output", showWarnings = FALSE)
write.table(araştırma_alanı_dtm, file = "output/research_areas_matrix.csv",
            row.names = TRUE, col.names = NA, fileEncoding = "UTF-8")
