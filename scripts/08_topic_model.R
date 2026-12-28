# Structural topic model (STM) of the thesis abstracts, K = 30
# Table 4 (most prevalent topics), Table 5 (topics by department) and
# Figure 4 (topic correlation network)
# Run from the repository root. Takes a few minutes on the full dataset.

library(tidyverse)
library(tidytext)
library(stm)
library(stminsights)
library(tidygraph)

# Topic numbers belong to one fitted model. The labels below were assigned to the published
# model, so they do not apply to a model fitted on the sample. Set to TRUE only with the full
# dataset, after checking the top terms against data/published_topics.csv: other package
# versions can tokenise a few words differently and change the order of the topics.
use_published_labels <- FALSE

iletişim_tezleri <- read_csv("data/theses_sample.csv")
parsedtxt <- read_csv("data/theses_spacy_parsed_sample.csv")

iletişim_parsed <- iletişim_tezleri %>%
  left_join(parsedtxt, by = "doc_id")

# stopwords: the Turkish list of the stopwords package ("stopwords-iso") plus words added by
# the authors, exactly as used in the published model

my_stopwords <- read_csv("data/stopwords_tr.csv")

# keep nouns, adjectives and proper nouns; correct frequent lemmatisation errors

iletişim_parsed_words <- iletişim_parsed %>%
  filter(pos_tags %in% c("NOUN", "ADJ", "PROPN")) %>%
  mutate(lemmas = ifelse(is.na(lemmas), tokens, lemmas),
         lemmas = ifelse(str_detect(lemmas, "kişilerara"), "kişilerarası", lemmas),
         lemmas = ifelse(str_detect(lemmas, "diplomas|diplomasisi"), "diplomasi", lemmas),
         lemmas = ifelse(str_detect(lemmas, "pazarla"), "pazarlama", lemmas),
         lemmas = ifelse(str_detect(lemmas, "sinemas|sineması"), "pazarlama", lemmas),
         lemmas = ifelse(str_detect(lemmas, "uluslarara"), "uluslararası", lemmas),
         lemmas = ifelse(str_detect(lemmas, "^bası$|basın"), "basın", lemmas),
         lemmas = ifelse(str_detect(lemmas, "iletisim"), "iletişim", lemmas),
         lemmas = ifelse(str_detect(lemmas, "filmler|filmlerde|filmleri"), "film", lemmas),
         lemmas = ifelse(str_detect(lemmas, "hikâye"), "hikaye", lemmas)) %>%
  select(tez_adı, lemmas) %>%
  unnest_tokens(output = word, input = lemmas) %>%
  anti_join(my_stopwords, by = "word")

# keep words used more than 10 times

tez_words_tidy <- iletişim_parsed_words %>%
  add_count(word) %>%
  filter(n > 10) %>%
  select(-n) %>%
  count(tez_adı, word)

# sparse document-term matrix

tez_sparse <- tez_words_tidy %>%
  cast_sparse(tez_adı, word, n)

# topic model

set.seed(1234)

stm_model <- stm(tez_sparse,
                 K = 30,
                 verbose = TRUE,
                 init.type = "Spectral",
                 emtol = 5e-5)

dir.create("output", showWarnings = FALSE)
saveRDS(stm_model, "output/stm_model_k30.rds")

# topic proportions (gamma) and word probabilities (beta)

td_gamma <- tidy(stm_model, matrix = "gamma", document_names = rownames(tez_sparse))
td_beta <- tidy(stm_model)

# topic labels ---------------------------------------------------------------------------

published_labels <- c(
  "International Diplomacy", "Public Relations", "Communication Theory/Social Theory",
  "Ideology, Power and Discourse", "Visual and Graphic Design", "Local Press and Journalism",
  "Popular Culture and Consumption", "Video Games and Childhood",
  "Television and Digital Broadcasting", "Football and Sports Journalism", "Public Policy",
  "Popular Culture (Historical)", "Religion and Religious Groups", "New Media and Social Media",
  "Cities and Urban Life", "Education and Literacy", "Film and Cinema",
  "Organizational Communication", "War and Propaganda", "News and Journalism",
  "Narrative and Literature", "Ads and Advertisement", "Political communication",
  "Migration, Cultural Identity and Memory", "Branding and Marketing", "Surveys",
  "Information Management", "Gender and Women", "Management and Customer Relations",
  "Environment and Climate")

topic_labels <- tibble(
  topic = 1:30,
  label = if (use_published_labels) published_labels else paste("Topic", 1:30))

# Table 4. Topics by prevalence, with the most probable and FREX terms --------------------

frex_terms <- tibble(
  topic = 1:30,
  frex = apply(labelTopics(stm_model, n = 7)$frex, 1, paste, collapse = ", "))

top_terms <- td_beta %>%
  group_by(topic) %>%
  slice_max(beta, n = 7, with_ties = FALSE) %>%
  summarise(terms = paste(term, collapse = ", "))

top_gamma_terms <- td_gamma %>%
  group_by(topic) %>%
  summarise(gamma = mean(gamma)) %>%
  left_join(topic_labels, by = "topic") %>%
  left_join(top_terms, by = "topic") %>%
  left_join(frex_terms, by = "topic") %>%
  arrange(desc(gamma))

print(top_gamma_terms, n = 10)
write_csv(top_gamma_terms, "output/table_4_topics.csv")

figure_topics <- top_gamma_terms %>%
  ggplot(aes(gamma, reorder(label, gamma))) +
  geom_col(color = "white", fill = "darkblue") +
  scale_x_continuous(labels = scales::label_percent()) +
  labs(x = "Expected Proportion (Gamma Mean)", y = NULL) +
  theme_minimal(15)

ggsave("output/topic_proportions.png", figure_topics, width = 12, height = 7, bg = "white")

# the most representative theses of each topic, used when labelling the topics

representative_theses <- td_gamma %>%
  group_by(topic) %>%
  slice_max(gamma, n = 10, with_ties = FALSE) %>%
  ungroup() %>%
  left_join(topic_labels, by = "topic") %>%
  left_join(iletişim_tezleri %>% select(tez_adı, tez_no, yıl), by = c("document" = "tez_adı"))

write_csv(representative_theses, "output/representative_theses.csv")

# Table 5. Mean topic proportions in the four largest departments --------------------------

alan_isimleri <- c(
  "Gazetecilik Ana Bilim Dalı" = "Journalism",
  "Halkla İlişkiler ve Tanıtım Ana Bilim Dalı" = "Public Relations and Publicity",
  "Radyo Televizyon ve Sinema Ana Bilim Dalı" = "Radio, Television and Cinema",
  "İletişim Bilimleri Ana Bilim Dalı" = "Communication Sciences")

alan_ortalamalari <- td_gamma %>%
  left_join(iletişim_tezleri %>% select(tez_adı, ana_bilim_dalı), by = c("document" = "tez_adı")) %>%
  filter(ana_bilim_dalı %in% names(alan_isimleri)) %>%
  mutate(department = factor(alan_isimleri[ana_bilim_dalı], levels = alan_isimleri)) %>%
  group_by(department, topic) %>%
  summarise(gamma = mean(gamma), .groups = "drop") %>%
  left_join(topic_labels, by = "topic")

table_5 <- alan_ortalamalari %>%
  mutate(gamma = round(100 * gamma, 2)) %>%
  pivot_wider(names_from = department, values_from = gamma) %>%
  arrange(match(topic, top_gamma_terms$topic))

print(table_5, n = 10)
write_csv(table_5, "output/table_5_topics_by_department.csv")

figure_departments <- alan_ortalamalari %>%
  mutate(label = factor(label, levels = rev(top_gamma_terms$label))) %>%
  ggplot(aes(gamma, label)) +
  geom_col(color = "white", fill = "darkblue") +
  facet_wrap(vars(department), nrow = 1) +
  scale_x_continuous(labels = scales::label_percent(accuracy = 1)) +
  labs(x = expression("Mean topic proportion (" * gamma * ")"), y = NULL) +
  theme_minimal(13)

ggsave("output/topic_proportions_by_department.png", figure_departments,
       width = 16, height = 8, bg = "white")

# Figure 4. Topic correlation network ------------------------------------------------------
# Nodes and edges are exported for Gephi, where the published figure was drawn.

stm_corrs <- get_network(model = stm_model,
                         method = "huge",
                         labels = topic_labels$label,
                         cutiso = FALSE)

nodes <- stm_corrs %>%
  activate(nodes) %>%
  as_tibble() %>%
  rename(Id = name)

edges <- stm_corrs %>%
  activate(edges) %>%
  as_tibble() %>%
  mutate(Source = nodes$Id[from], Target = nodes$Id[to]) %>%
  select(Source, Target, weight)

write_csv(nodes, "output/topic_network_nodes.csv")
write_csv(edges, "output/topic_network_edges.csv")
