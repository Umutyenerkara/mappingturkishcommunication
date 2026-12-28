# Mapping Turkish Communication

R scripts, sample data and high-resolution figures for the article:

> Yıldız, A. N., Kara, U. Y., Çetinkaya Yarımçam, E., & Tongarlak, N. (2026). From Institutionalization to Isolation: A Study on Communication Sciences in Türkiye. *Galatasaray Üniversitesi İleti-ş-im Dergisi*, 45, 7–36. https://doi.org/10.16878/gsuilet.2023272

The article maps communication studies in Türkiye through the departmental structure of communication faculties, the profiles of their scholars, and graduate theses.

**The thesis and scholar data in this repository are samples.** They let you run the scripts, but the results will differ from the published ones. The faculty and department lists are complete, so Figure 1 and Table 2 can be reproduced.

## Scripts

Run the scripts from the repository root, for example `Rscript scripts/01_faculties.R`. Results are written to `output/`.

| Script | Content | In the article |
|---|---|---|
| `01_faculties.R` | Number of communication faculties by year and university type | Figure 1 |
| `02_departments.R` | Distribution of departments | Table 2 |
| `03_research_areas_network.R` | Co-occurrence of scholars' research areas | Figure 2 |
| `04_educational_backgrounds.R` | Departments scholars graduated from, by degree | Input to Table 3 |
| `05_theses_data_preparation.R` | Merging and cleaning the scraped theses (documentation only, needs the raw files) | Data and Methods |
| `06_theses_descriptives.R` | Theses by degree, department, university and year | Graduate Dissertations section |
| `07_keyword_network.R` | Co-occurrence of thesis keywords | Figure 3 |
| `08_topic_model.R` | Structural topic model with 30 topics | Tables 4 and 5, Figure 4 |
| `09_number_of_topics.R` | Diagnostics for choosing the number of topics (run in the same R session after 08) | Data and Methods |

Variable names are in Turkish.

### Packages

```r
install.packages(c("tidyverse", "janitor", "cowplot", "ggrepel", "tidytext", "tm", "widyr",
                   "stm", "stminsights", "tidygraph", "huge", "furrr", "cld3"))
```

The scripts were tested on Linux with R 4.3.3. The published topic model was fitted with stm 1.3.7. Refitting it on the full corpus gave the same topics on Windows 11 with R 4.6.0 and these versions: stm 1.3.8, tidytext 0.4.3, tokenizers 0.3.0, stringi 1.8.7, stopwords 2.3, quanteda 4.4, cld3 1.6.2, tidyverse 2.0.0, dplyr 1.2.1, Matrix 1.7-5.

## Data

| File | Content | In this repository | Full dataset |
|---|---|---|---|
| `faculties.csv` | Communication faculties | 74 (complete) | 74 |
| `departments.csv` | Departments of communication faculties | 301 (complete) | 301 |
| `scholars_research_areas_sample.csv` | Self-reported research areas, without names or contact details | 400 | 2,102 |
| `scholars_education_sample.csv` | Department of each degree. The three degrees were sampled separately, so rows do not describe the same person | 400 per degree | 2,102 |
| `theses_sample.csv` | Turkish-language theses: bibliographic data, keywords, and Turkish and English abstracts | 4,000 | 11,171 (9,510 in the topic model) |
| `theses_spacy_parsed_sample.csv` | Tokens of the Turkish abstracts of the sampled theses, with lemmas and part-of-speech tags | 4,000 theses | 9,510 theses |
| `stopwords_tr.csv` | Stopwords used in the topic model | complete | |
| `published_topics.csv` | The 30 topics of the published model: label, proportion, top terms and FREX terms | complete | |

The thesis records are public at the CoHE Thesis Centre and can be looked up there by thesis number (`tez_no`).

Sources: [CoHE statistics](https://istatistik.yok.gov.tr/) (faculties and departments), [CoHE Academic](https://akademik.yok.gov.tr/) (scholars), [CoHE Thesis Centre](https://tez.yok.gov.tr/UlusalTezMerkezi/) (theses).

## Published topic model

`models/stm_model_published.rds` is the topic model reported in the article. It was fitted on the full corpus and holds the vocabulary, the word probabilities of the 30 topics, and the topic proportions of 9,506 theses. It contains no titles, names or abstracts. The proportions and terms in Table 4 can be read directly from it:

```r
library(stm)
stm_model <- readRDS("models/stm_model_published.rds")
sort(setNames(round(100 * colMeans(stm_model$theta), 1), 1:30), decreasing = TRUE)[1:10]
labelTopics(stm_model, n = 7)
```

## Figures

High-resolution figures are in `plots/`, numbered as in the article.

| File | Content |
|---|---|
| `figure_1_university_type.png` | Figure 1 |
| `figure_2_research_areas_co_occurrence.png` | Figure 2 |
| `figure_3_keyword_co_occurrence.png` | Figure 3 |
| `figure_4_topic_correlation_network.png` | Figure 4 |
| `table_4_all_topics.png` | Table 4, extended to all 30 topics |
| `table_5_all_topics_1.png`, `table_5_all_topics_2.png` | Table 5, extended to all 30 topics |
| `supplementary_theses_by_year.png` | Cumulative number of theses by year (not in the article) |

The networks in Figures 2 and 3 can be opened in Gephi with the files in `gephi/`. They were built from the full dataset.

## Notes on reproducibility

- Theses were limited to those written in institutes of social sciences (*Sosyal Bilimler Enstitüsü*). This excludes 59 of the 11,230 theses found.
- OCR errors in the abstracts of older theses were corrected by hand before the analysis. This step is not scripted.
- Abstracts were tokenised, lemmatised and tagged in Python with spaCy and a Turkish model (Altınok, 2023). The topic model script starts from that output.
- Topic numbers and labels belong to the published model. A model fitted on the sample will have different topics. When refitting on the full corpus, use a regular locale such as `en_US`: this gives the same 30 topics on Windows and Linux. Under the C or POSIX locale, common on Linux servers and in containers, words such as "t.c" and "m.kemal" are split at the period. In a test with that setting, Public Relations and Organizational Communication merged into a single topic and the topic numbers shifted. `published_topics.csv` can be used to match topics by their terms.
