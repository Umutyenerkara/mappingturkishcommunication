# Diagnostics used when choosing the number of topics (K)
# Fits one model for each K, so it is slow on the full dataset.
# Run 08_topic_model.R first in the same R session: this script uses `tez_sparse`.

library(tidyverse)
library(stm)
library(furrr)

stopifnot("Run 08_topic_model.R first" = exists("tez_sparse"))

plan(multisession)

many_models <- tibble(K = c(5, 10, 12, 15, 20, 30, 50)) %>%
  mutate(topic_model = future_map(K, ~ stm(tez_sparse, K = .x, verbose = FALSE),
                                  .options = furrr_options(seed = 1234)))

plan(sequential)

set.seed(1234)
heldout <- make.heldout(tez_sparse)

k_result <- many_models %>%
  mutate(exclusivity = map(topic_model, exclusivity),
         semantic_coherence = map(topic_model, semanticCoherence, tez_sparse),
         eval_heldout = map(topic_model, eval.heldout, heldout$missing),
         residual = map(topic_model, checkResiduals, tez_sparse),
         bound = map_dbl(topic_model, function(x) max(x$convergence$bound)),
         lfact = map_dbl(topic_model, function(x) lfactorial(x$settings$dim$K)),
         lbound = bound + lfact)

# diagnostics by number of topics

figure_diagnostics <- k_result %>%
  transmute(K,
            `Lower bound` = lbound,
            Residuals = map_dbl(residual, "dispersion"),
            `Semantic coherence` = map_dbl(semantic_coherence, mean),
            `Held-out likelihood` = map_dbl(eval_heldout, "expected.heldout")) %>%
  pivot_longer(-K, names_to = "Metric", values_to = "Value") %>%
  ggplot(aes(K, Value, color = Metric)) +
  geom_line(linewidth = 1.5, alpha = 0.7, show.legend = FALSE) +
  facet_wrap(~Metric, scales = "free_y") +
  labs(x = "K (number of topics)", y = NULL, title = "Model diagnostics by number of topics") +
  theme_minimal(13)

ggsave("output/k_diagnostics.png", figure_diagnostics, width = 10, height = 7, bg = "white")

# exclusivity and semantic coherence

figure_exclusivity <- k_result %>%
  select(K, exclusivity, semantic_coherence) %>%
  unnest(c(exclusivity, semantic_coherence)) %>%
  mutate(K = as.factor(K)) %>%
  ggplot(aes(semantic_coherence, exclusivity, color = K)) +
  geom_point(size = 2, alpha = 0.7) +
  labs(x = "Semantic coherence", y = "Exclusivity",
       title = "Comparing exclusivity and semantic coherence") +
  theme_minimal(13)

ggsave("output/k_exclusivity_coherence.png", figure_exclusivity, width = 10, height = 7, bg = "white")
