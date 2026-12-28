# Merging and cleaning the graduate theses scraped from the CoHE Thesis Centre
# Source: https://tez.yok.gov.tr/UlusalTezMerkezi/
#
# Shared for documentation. It needs the raw scraped files, one CSV per search,
# which are not part of this repository. Scripts 06-09 start from its output.
#
# Two steps between this script and the analysis are not scripted:
#   - OCR errors in the abstracts of older theses were corrected by hand.
#   - Tokenisation, lemmatisation and part-of-speech tagging were done in Python with spaCy
#     and a Turkish model (Altınok, 2023).
# Run from the repository root.

library(tidyverse)
library(cld3)

raw_dir <- "data/full/theses_raw"

# read and merge the files

iletişim_merged <- list.files(raw_dir, pattern = "\\.csv$", full.names = TRUE) %>%
  lapply(read_csv, show_col_types = FALSE) %>%
  bind_rows()

# keep records whose detail page matches the thesis number, and remove duplicates

iletişim_tezleri <- iletişim_merged %>%
  mutate(tez_bilgi_no = as.numeric(str_extract(tez_bilgi, "(\\d+)\\s"))) %>%
  filter(tez_no == tez_bilgi_no) %>%
  distinct(tez_no, .keep_all = TRUE) %>%
  select(-tez_bilgi_no)

# institute and department (ana bilim dalı)

iletişim_tezleri <- iletişim_tezleri %>%
  mutate(yer_bilgisi = str_squish(str_extract(tez_bilgi, "(?<=\nYer Bilgisi:).*(?=\n)"))) %>%
  separate_wider_delim(yer_bilgisi,
                       delim = " / ", names = c("üniversite2", "enstitü", "ana_bilim_dalı"),
                       too_many = "debug") %>%
  mutate(ana_bilim_dalı = ifelse(yer_bilgisi_pieces == 5,
                                 str_extract(yer_bilgisi_remainder, "(?<= / ).* Ana Bilim Dalı"),
                                 ana_bilim_dalı))

# index terms (dizin) and supervisor (danışman)

iletişim_tezleri <- iletişim_tezleri %>%
  mutate(dizin = str_squish(str_extract(tez_bilgi, "(?<=\nDizin:).*(?= Onaylandı\n)")),
         danışman = str_squish(str_extract(tez_bilgi, "(?<=\nDanışman:).*(?=\nYer Bilgisi)")))

# keep theses written in institutes of social sciences

iletişim_tezleri <- iletişim_tezleri %>%
  select(-1, -üniversite2, -starts_with("yer_bilgisi")) %>%
  filter(enstitü == "Sosyal Bilimler Enstitüsü") %>%
  arrange(yıl)

cat("Theses in the dataset:", nrow(iletişim_tezleri), "\n")

# clean the abstracts

iletişim_tezleri <- iletişim_tezleri %>%
  mutate(özet_tr_clean = str_remove(özet_tr, "^ÖZET|^ÖZETÖZET|^ÖZ|^OZ|^TEZ OZETI"),
         özet_tr_clean = str_squish(özet_tr_clean))

write_csv(iletişim_tezleri, "data/full/theses_clean.csv")

# Turkish theses with a Turkish abstract, used in the topic model

iletişim_tezleri_tr <- iletişim_tezleri %>%
  mutate(lang = detect_language(özet_tr_clean)) %>%
  filter(!is.na(özet_tr_clean), dil == "Türkçe", lang == "tr") %>%
  mutate(doc_id = paste0("text", row_number()))

cat("Theses in the topic model:", nrow(iletişim_tezleri_tr), "\n")

write_csv(iletişim_tezleri_tr, "data/full/theses_topic_model.csv")
