# Table 3. Educational backgrounds of communication scholars by degree level
# Source: CoHE Academic, https://akademik.yok.gov.tr/
#
# Part 1 extracts the department of each degree from the raw profile text. It needs the
# full profiles, which are not shared because they contain personal data, and is skipped
# when the file is not there.
# Part 2 counts the departments. It runs on the sample.
# The departments were then grouped into the six fields of study shown in Table 3.
# Run from the repository root.

library(tidyverse)

full_file <- "data/full/scholars_full.csv"

# Part 1 -------------------------------------------------------------------------------

if (file.exists(full_file)) {

  akademisyenler <- read_csv(full_file)

  # split the education text into degrees

  akademisyenler <- akademisyenler %>%
    mutate(eğitim = str_replace_all(eğitim, "\n", " "),
           doktora = str_extract(eğitim, "[[:digit:]]+-[[:digit:]]+ Doktora(.*?) (?=[[:digit:]]+-[[:digit:]]+ )|[[:digit:]]+-[[:digit:]]+ Bütünleşik Doktora (.*?) (?=[[:digit:]]+-[[:digit:]]+ )"),
           yüksek_lisans = str_extract(eğitim, "[[:digit:]]+-[[:digit:]]+ Yüksek Lisans-.* (.*?) (?=[[:digit:]]+-[[:digit:]]+ )"),
           lisans = str_extract(eğitim, "[[:digit:]]+-[[:digit:]]+ Lisans-Anadal (.*)"))

  # institution of each degree

  akademisyenler <- akademisyenler %>%
    mutate(doktora_kurum = str_extract(doktora, "(?<=Doktora) .*?(?= Tez adı:)|(?<=Doktora) .*"),
           yl_kurum = str_extract(yüksek_lisans, "(?<=Yüksek Lisans-Tezli) .*?(?=[[:digit:]]+|Tez adı:)|(?<=Yüksek Lisans-Tezsiz) .*?(?=[[:digit:]]+|Tez adı:)"),
           lisans_kurum = str_extract(lisans, "(?<=Lisans-Anadal) .*?(?=[[:digit:]]+|Tez adı:)"),
           lisans_kurum = ifelse(is.na(lisans_kurum), str_extract(lisans, "(?<=Lisans-Anadal) .*"), lisans_kurum))

  # department of each degree

  akademisyenler <- akademisyenler %>%
    mutate(doktora_bölüm = str_extract(doktora_kurum, "(?<=FAKÜLTESİ) .*|(?<=ENSTİTÜSÜ) .*"),
           yl_bölüm = str_extract(yl_kurum, "(?<=FAKÜLTESİ) .*|(?<=ENSTİTÜSÜ) .*"),
           lisans_bölüm = str_extract(lisans_kurum, "(?<=FAKÜLTESİ) .*|(?<=ENSTİTÜSÜ) .*|(?<=YÜKSEKOKULU) .*"))

  # remove programme tags such as (DR), (YL), (TEZLİ)

  eğitim_bilgileri <- akademisyenler %>%
    select(Bachelor = lisans_bölüm, Masters = yl_bölüm, PhD = doktora_bölüm) %>%
    pivot_longer(everything(), names_to = "degree", values_to = "department") %>%
    mutate(department = str_remove_all(department, "\\((DR|YL|TEZLİ|TEZSİZ|İNGİLİZCE|DİSİPLİNLERARASI)\\)"),
           department = na_if(str_squish(department), ""))

} else {

  eğitim_bilgileri <- read_csv("data/scholars_education_sample.csv")

}

# Part 2 -------------------------------------------------------------------------------

# scholars with and without information, by degree

eğitim_bilgileri %>%
  group_by(degree) %>%
  summarise(reported = sum(!is.na(department)), missing = sum(is.na(department))) %>%
  print()

# departments; percentages exclude missing information

bölüm_count <- eğitim_bilgileri %>%
  filter(!is.na(department)) %>%
  count(degree, department, sort = TRUE) %>%
  group_by(degree) %>%
  mutate(percent = round(n / sum(n) * 100, 1)) %>%
  ungroup() %>%
  arrange(degree, -n)

bölüm_count %>%
  group_by(degree) %>%
  slice_head(n = 5) %>%
  print(n = Inf)

dir.create("output", showWarnings = FALSE)
write_csv(bölüm_count, "output/table_3_departments_by_degree.csv")
