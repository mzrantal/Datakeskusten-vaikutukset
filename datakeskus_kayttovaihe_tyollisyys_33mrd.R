# =============================================================================
# Datakeskusinvestointien vaikutukset: teeman 33 mrd. €:n (diagonaali-
# skenaariot) käyttövaiheen työllisyys - suorat vs. epäsuora+indusoitu,
# kolme skenaariota (Alhainen/Keskimmäinen/Korkea).
#
# Käyttää suoraan datakeskus_vaikutukset.R:n valmista mallia (laske()).
# Skenaariot teeman omalla "diagonaali"-käytännöllä: alhainen = inv 31 mrd. €
# + skenaario "alhainen", keskim. = inv 33 mrd. € + skenaario "keskimmäinen",
# korkea = inv 36 mrd. € + skenaario "korkea" (ks. Datakeskusteema.md).
#
# Epäsuora+indusoitu = kaytto_htv - suorat_htv = suorat_htv x 1,2 (Googlen
# oman Deloitte-selvityksen Hamina-laajennuksen suhdeluku, ks.
# datakeskus_vaikutukset.R:n kaytto_htv_per_mrd-kommentti).
#
# Tuottaa yhden kuvion (PNG):
#   Kuvat/datakeskus_kayttovaihe_tyollisyys_33mrd.png
#
# Käyttö:
#   Rscript datakeskus_kayttovaihe_tyollisyys_33mrd_kuvio.R
# Riippuvuudet: dplyr, ggplot2, scales
# =============================================================================

Sys.setlocale("LC_ALL", "C.utf8")

library(dplyr)
library(ggplot2)
library(scales)

skriptin_kansio <- function() {
  args <- commandArgs(trailingOnly = FALSE)
  polku <- sub("^--file=", "", args[grepl("^--file=", args)])
  if (length(polku) == 1) dirname(normalizePath(polku)) else "."
}
KANSIO <- skriptin_kansio()

fmt <- function(x, des = 0) formatC(x, format = "f", digits = des, big.mark = " ", decimal.mark = ",")

options(datakeskus.vain_funktiot = TRUE)
source(file.path(KANSIO, "datakeskus_vaikutukset.R"))

# --- "Diagonaali"-skenaariot: (investointi mrd. €, skenaarion indeksi) -----
DIAG <- list(Alhainen = c(31, 1), Keskimmäinen = c(33, 2), Korkea = c(36, 3))
SKENAARIOT <- names(DIAG)

tulokset <- lapply(DIAG, function(d) laske(d[1], d[2], P))
names(tulokset) <- SKENAARIOT

cat("=====================================================================\n")
cat(" TEEMAN 33 MRD. €:N SKENAARIO - KÄYTTÖVAIHEEN TYÖLLISYYS (diagonaali)\n")
cat("=====================================================================\n")
for (s in SKENAARIOT) {
  t <- tulokset[[s]]
  epasuora <- t$kaytto_htv - t$suorat_htv
  cat(sprintf("\n--- %s ---\n", s))
  cat(sprintf("Suorat:              %s htv\n", fmt(t$suorat_htv)))
  cat(sprintf("Epäsuora+indusoitu:  %s htv\n", fmt(epasuora)))
  cat(sprintf("Yhteensä:            %s htv\n", fmt(t$kaytto_htv)))
}

TEEMA <- theme_minimal(base_size = 13) +
  theme(
    plot.title = element_text(face = "bold"),
    plot.caption = element_text(hjust = 0, color = "#555555"),
    panel.grid.minor = element_blank(),
    panel.grid.major.x = element_blank(),
    legend.position = "right"
  )

tallenna <- function(nimi, kuvio, leveys = 9, korkeus = 6) {
  polku <- file.path(KANSIO, nimi)
  ggsave(polku, kuvio, width = leveys, height = korkeus, dpi = 150, bg = "white", device = png, type = "cairo")
  cat(sprintf("Kuvio tallennettu: %s\n", polku))
}

# =============================================================================
# Kuvio: Käyttövaiheen työllisyys - suorat vs. epäsuora+indusoitu,
# pinottu pylväskaavio, kolme skenaariota
# =============================================================================
tyoll_df <- bind_rows(lapply(SKENAARIOT, function(s) {
  t <- tulokset[[s]]
  data.frame(
    Skenaario = s,
    Tyyppi = c("Suorat", "Epäsuora+indusoitu"),
    Htv = c(t$suorat_htv, t$kaytto_htv - t$suorat_htv)
  )
}))
tyoll_df$Skenaario <- factor(tyoll_df$Skenaario, levels = SKENAARIOT)
tyoll_df$Tyyppi <- factor(tyoll_df$Tyyppi, levels = c("Epäsuora+indusoitu", "Suorat"))

tyoll_yht <- tyoll_df %>% group_by(Skenaario) %>% summarise(Yht = sum(Htv), .groups = "drop")

kuvio <- ggplot(tyoll_df, aes(x = Skenaario, y = Htv, fill = Tyyppi)) +
  geom_col(width = 0.55, color = "white", linewidth = 0.3) +
  geom_text(aes(label = fmt(Htv, 0)), position = position_stack(vjust = 0.5),
            color = "white", size = 3.8, fontface = "bold") +
  geom_text(data = tyoll_yht, aes(x = Skenaario, y = Yht, label = sprintf("Yht. %s htv", fmt(Yht, 0))),
            inherit.aes = FALSE, vjust = -0.6, fontface = "bold", size = 4.1) +
  scale_fill_manual(values = c("Epäsuora+indusoitu" = "#6baed6", "Suorat" = "#08306b"),
                     name = "Työllisyystyyppi",
                     breaks = c("Suorat", "Epäsuora+indusoitu")) +
  scale_y_continuous(labels = label_number(big.mark = " ", suffix = " htv", decimal.mark = ","),
                      expand = expansion(mult = c(0, 0.14))) +
  labs(
    title = "Käyttövaiheen työllisyys (33 mrd. €): suorat vs. epäsuora+indusoitu",
    subtitle = "Epäsuora+indusoitu = 1,2 x suora (Googlen Deloitte-selvityksen Hamina-suhde)",
    x = NULL, y = "Työllisyys (htv/v)",
    caption = "Lähde: datakeskus_vaikutukset.R (Datakeskusteema.md:n 33 mrd. €:n skenaario)"
  ) +
  TEEMA
tallenna("Kuvat/datakeskus_kayttovaihe_tyollisyys_33mrd.png", kuvio, leveys = 8.5, korkeus = 6.5)

cat("\nValmis. Kuvio tallennettu skriptin kansion Kuvat-alikansioon.\n")
