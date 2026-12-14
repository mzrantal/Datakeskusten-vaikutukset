# =============================================================================
# Datakeskusinvestointien (teeman 33 mrd. €, keskimmäinen skenaario) käyttövaiheen
# sähkönkulutuksen osuus Suomen koko maan sähkönkulutuksesta.
#
# Käyttää suoraan datakeskus_vaikutukset.R:n valmista mallia (laske()).
# Keskim.-skenaario lasketaan teeman "diagonaali"-käytännöllä: inv 33 mrd. €
# + skenaario "keskimmäinen" (ks. Datakeskusteema.md).
#
# Suomen koko maan sähkönkulutus 2025 on kiinteä, mallin ulkopuolinen luku
# (n. 85 TWh, Tilastokeskus/Energiateollisuus) - ei lasketa mallista.
#
# Tuottaa yhden kuvion (PNG):
#   Kuvat/datakeskus_sahko_osuus_suomen_kulutuksesta.png
#
# Käyttö:
#   Rscript datakeskus_sahko_osuus_kuvio.R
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

# --- Keskim.-skenaario teeman "diagonaali"-käytännöllä: inv 33 mrd. €, s = 2 --
tulos_keskim <- laske(33, 2, P)

# --- Datakeskusten sähkönkulutus (keskim. skenaario) ------------------------
# Käytetään samoja parametreja kuin laske()-funktion sisällä (mw_per_mrd,
# kayttoaste), jotta luku on jäljitettävissä mallin oletuksiin.
mw        <- 33 * P$mw_per_mrd[2]
sahko_twh <- mw * P$kayttoaste[2] * 8760 / 1e6

# --- Suomen koko maan sähkönkulutus 2025 (kiinteä luku, ei mallista) --------
# Lähde: Tilastokeskus / Energiateollisuus, Energian hankinta ja kulutus 2025.
SUOMI_SAHKONKULUTUS_TWH <- 85

osuus_dk   <- sahko_twh / SUOMI_SAHKONKULUTUS_TWH
osuus_muu  <- 1 - osuus_dk

cat("=====================================================================\n")
cat(" DATAKESKUSTEN SÄHKÖNKULUTUKSEN OSUUS SUOMEN SÄHKÖNKULUTUKSESTA\n")
cat(" (teeman 33 mrd. €, keskim. skenaario)\n")
cat("=====================================================================\n")
cat(sprintf("Sähköteho:                         %s MW\n", fmt(mw)))
cat(sprintf("Käyttöaste:                        %s %%\n", fmt(P$kayttoaste[2] * 100, 0)))
cat(sprintf("Datakeskusten sähkönkulutus:        %s TWh/v\n", fmt(sahko_twh, 2)))
cat(sprintf("Suomen koko maan sähkönkulutus:     %s TWh/v (kiinteä, Tilastokeskus)\n", fmt(SUOMI_SAHKONKULUTUS_TWH, 0)))
cat(sprintf("Datakeskusten osuus:                %s %%\n", fmt(osuus_dk * 100, 1)))
cat(sprintf("Muu sähkönkulutus:                  %s %%\n", fmt(osuus_muu * 100, 1)))

TEEMA <- theme_minimal(base_size = 13) +
  theme(
    plot.title = element_text(face = "bold"),
    plot.caption = element_text(hjust = 0, color = "#555555"),
    panel.grid.minor = element_blank(),
    panel.grid.major.x = element_blank(),
    legend.position = "right"
  )

tallenna <- function(nimi, kuvio, leveys = 9, korkeus = 6) {
  polku <- file.path(KANSIO, "Kuvat", nimi)
  dir.create(dirname(polku), showWarnings = FALSE, recursive = TRUE)
  ggsave(polku, kuvio, width = leveys, height = korkeus, dpi = 150, bg = "white", device = png, type = "cairo")
  cat(sprintf("Kuvio tallennettu: %s\n", polku))
}

# =============================================================================
# Kuvio: vaakasuuntainen 100 %-palkki, jossa datakeskusten osuus Suomen koko
# maan sähkönkulutuksesta. Iso prosenttiluku palkin päällä.
# =============================================================================

VARI_DK  <- "#08306b"   # tummin sininen: datakeskukset
VARI_MUU <- "#c6dbef"   # vaalein sininen: muu kulutus

nimi_dk  <- "Datakeskukset (33 mrd. €)"
nimi_muu <- "Muu sähkönkulutus"

df <- data.frame(
  kategoria = factor(c(nimi_dk, nimi_muu), levels = c(nimi_dk, nimi_muu)),
  osuus     = c(osuus_dk, osuus_muu)
)
df$ymax <- cumsum(df$osuus)
df$ymin <- c(0, head(df$ymax, -1))

otsikko_pct <- paste0(fmt(osuus_dk * 100, 1), " %")

legend_label <- c(
  setNames(sprintf("%s (%s %%)", nimi_dk, fmt(osuus_dk * 100, 1)), nimi_dk),
  setNames(sprintf("%s (%s %%)", nimi_muu, fmt(osuus_muu * 100, 1)), nimi_muu)
)

kuvio_sahko <- ggplot(df, aes(ymax = ymax, ymin = ymin, xmax = 4, xmin = 2.4, fill = kategoria)) +
  geom_rect(color = "white", linewidth = 1.2) +
  coord_polar(theta = "y", start = 0) +
  xlim(c(0, 4)) +
  annotate("text", x = 0, y = 0, label = otsikko_pct,
           size = 14, fontface = "bold", color = VARI_DK, lineheight = 0.9) +
  annotate("text", x = 1.1, y = 0, label = "datakeskusten osuus\nsähkönkulutuksesta",
           size = 4.2, color = "#555555", lineheight = 1.0) +
  scale_fill_manual(values = setNames(c(VARI_DK, VARI_MUU), c(nimi_dk, nimi_muu)),
                     name = NULL, labels = legend_label) +
  labs(
    title = "Datakeskusinvestointien osuus Suomen sähkönkulutuksesta",
    subtitle = paste(strwrap(sprintf(
      "Teeman 33 mrd. €:n investointiohjelma (keskim. skenaario): %s TWh/v datakeskuksille, Suomen koko maan kulutus %s TWh/v",
      fmt(sahko_twh, 2), fmt(SUOMI_SAHKONKULUTUS_TWH, 0)
    ), width = 72), collapse = "\n"),
    caption = paste(strwrap(
      "Lähde: datakeskus_vaikutukset.R; Suomen kokonaiskulutus: Tilastokeskus, Energian hankinta ja kulutus 2025",
      width = 85), collapse = "\n")
  ) +
  TEEMA +
  theme_void(base_size = 13) +
  theme(
    plot.title = element_text(face = "bold", size = 15, margin = margin(b = 4)),
    plot.subtitle = element_text(color = "#333333", size = 11, margin = margin(b = 10)),
    plot.caption = element_text(hjust = 0, color = "#555555", margin = margin(t = 10)),
    legend.position = "bottom",
    legend.text = element_text(size = 11),
    plot.margin = margin(t = 10, r = 15, b = 10, l = 15)
  )

tallenna("datakeskus_sahko_osuus_suomen_kulutuksesta.png", kuvio_sahko, leveys = 8.5, korkeus = 7.5)
