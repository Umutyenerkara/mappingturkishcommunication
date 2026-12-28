# Table 2. Distribution of departments under communication faculties
# Source: Council of Higher Education (CoHE), https://istatistik.yok.gov.tr/
# Run from the repository root.

library(tidyverse)
library(janitor)

bölümler <- read_csv("data/departments.csv") %>%
  clean_names()

# departments with fewer than 5 entries are grouped as "Other"

table_2 <- bölümler %>%
  mutate(bolum = fct_lump_min(factor(bolum_adi), 5, other_level = "DİĞER")) %>%
  count(bolum, sort = TRUE) %>%
  mutate(percent = round(n / sum(n) * 100, 1))

print(table_2, n = Inf)

# faculties with at least one, and with all three, of the core departments:
# Radio-TV-Cinema, Journalism, and Public Relations / Advertising

çekirdek_bölümler <- bölümler %>%
  mutate(cekirdek = case_when(
    bolum_adi == "RADYO, TELEVİZYON VE SİNEMA BÖLÜMÜ" ~ "Radio, Television and Cinema",
    bolum_adi == "GAZETECİLİK BÖLÜMÜ" ~ "Journalism",
    bolum_adi %in% c("HALKLA İLİŞKİLER VE TANITIM BÖLÜMÜ",
                     "HALKLA İLİŞKİLER VE REKLAMCILIK BÖLÜMÜ",
                     "REKLAMCILIK BÖLÜMÜ") ~ "Public Relations and Advertising")) %>%
  filter(!is.na(cekirdek)) %>%
  distinct(universite_adi, birim_grubu, cekirdek) %>%
  count(universite_adi, birim_grubu, name = "n_core")

çekirdek_bölümler %>%
  summarise(at_least_one = n(), all_three = sum(n_core == 3)) %>%
  print()

dir.create("output", showWarnings = FALSE)
write_csv(table_2, "output/table_2_departments.csv")
