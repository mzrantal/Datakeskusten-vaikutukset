# =============================================================================
# Datakeskusinvestointien vaikutukset: lähdevertailu, KÄYTTÖVAIHE,
# 33 mrd. €:n investoinnille - työllisyys ja verotulot, viisi/neljä lähdettä
# rinnakkain (oma malli, oma panos-tuotos-selvitys, Ramboll, VTT,
# Google/toteutunut).
#
# HUOM: tämä skripti EI laske lukuja R-mallista (datakeskus_vaikutukset.R) -
# luvut on otettu suoraan käsin varmennetusta Lahdevertailu_33mrd.md:n
# luvusta 2 ("Käyttövaihe"). Osa luvuista on OSITTAISIA / eri laajuisia
# kuin muut (ks. kuviossa näkyvät alalabelit ja selitysteksti) - tätä EI
# saa jättää pois, koska se on koko kuvion tärkein viesti.
#
# Tuottaa yhden kuvion (PNG), facet_wrap(~Mittari, scales = "free"):
#   Kuvat/datakeskus_lahdevertailu_kaytto_33mrd.png
#
# Käyttö:
#   Rscript datakeskus_lahdevertailu_kaytto_33mrd_kuvio.R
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
# Annetut, käsin varmennetut luvut (Lahdevertailu_33mrd.md, luku 2:
# "Käyttövaihe (vuosittain, pysyvä vaikutus)"). EI lasketa R-mallista.
# =============================================================================

# --- Työllisyys (htv/v) ------------------------------------------------------
tyoll <- data.frame(
  Lahde = c("Oma malli", "Oma panos-tuotos\n(osittainen kerrannainen)",
            "Ramboll", "Google / toteutunut\n(vain suorat)"),
  Arvo  = c(4400, 2930, 23925, 2000),
  Ymin  = c(NA,   2870, NA,    NA),
  Ymax  = c(NA,   2990, NA,    NA),
  Kattavuus = c("Täysi / parhaiten vertailukelpoinen",
                "Osittainen / eri laajuus",
                "Täysi / parhaiten vertailukelpoinen",
                "Osittainen / eri laajuus"),
  stringsAsFactors = FALSE
)
tyoll$Mittari <- "Työllisyys (htv/v)"

# --- Verotulot (milj. €/v) ---------------------------------------------------
vero <- data.frame(
  Lahde = c("Oma malli", "Ramboll\n(epävarma)", "VTT\n(vain sähkövero)",
            "Google / toteutunut\n(vain yhteisövero)"),
  Arvo  = c(341, 687, 153, 30),
  Ymin  = c(NA,  NA,  NA,  22),
  Ymax  = c(NA,  NA,  NA,  38),
  Kattavuus = c("Täysi / parhaiten vertailukelpoinen",
                "Täysi / parhaiten vertailukelpoinen (epävarma)",
                "Osittainen / eri laajuus",
                "Osittainen / eri laajuus"),
  stringsAsFactors = FALSE
)
vero$Mittari <- "Verotulot (milj. €/v)"

df <- bind_rows(tyoll, vero)
df$Mittari <- factor(df$Mittari, levels = c("Työllisyys (htv/v)", "Verotulot (milj. €/v)"))
JARJESTYS <- c("Oma malli", "Oma panos-tuotos\n(osittainen kerrannainen)",
               "Ramboll", "Ramboll\n(epävarma)", "VTT\n(vain sähkövero)",
               "Google / toteutunut\n(vain suorat)",
               "Google / toteutunut\n(vain yhteisövero)")
df$Lahde <- factor(df$Lahde, levels = JARJESTYS)
df$LabelY <- ifelse(!is.na(df$Ymax), df$Ymax, df$Arvo)

cat("=====================================================================\n")
cat(" LÄHDEVERTAILU - KÄYTTÖVAIHE, 33 MRD. €:N INVESTOINTI (annetut luvut)\n")
cat("=====================================================================\n")
print(df[, c("Mittari", "Lahde", "Arvo", "Ymin", "Ymax", "Kattavuus")], row.names = FALSE)

# =============================================================================
# Kuvio: kaksi facettia (Työllisyys, Verotulot), pylväät värjätty sen mukaan
# ovatko luvut täysiä/vertailukelpoisia vai osittaisia/eri laajuisia -
# OSITTAISET luvut merkitty sekä harmaalla värillä että x-akselin
# alalabelilla (esim. "vain suorat", "vain sähkövero", "vain yhteisövero").
# =============================================================================
varit <- c("Täysi / parhaiten vertailukelpoinen" = "#2171b5",
           "Täysi / parhaiten vertailukelpoinen (epävarma)" = "#6baed6",
           "Osittainen / eri laajuus" = "#969696")

kuvio <- ggplot(df, aes(x = Lahde, y = Arvo, fill = Kattavuus)) +
  geom_col(width = 0.6, color = "white", linewidth = 0.3) +
  geom_errorbar(aes(ymin = Ymin, ymax = Ymax), width = 0.18, linewidth = 0.5,
                color = "#333333", na.rm = TRUE) +
  geom_text(aes(y = LabelY, label = fmt(Arvo, 0)), vjust = -0.7, fontface = "bold", size = 3.6) +
  scale_fill_manual(values = varit, name = "Kattavuus", guide = guide_legend(nrow = 3)) +
  scale_x_discrete(labels = function(x) sub(" ", "\n", x, fixed = FALSE)) +
  facet_wrap(~Mittari, scales = "free", ncol = 2) +
  scale_y_continuous(labels = label_number(big.mark = " ", decimal.mark = ","),
                      expand = expansion(mult = c(0, 0.22))) +
  labs(
    title = "Lähdevertailu: käyttövaihe, 33 mrd. €:n investointi",
    subtitle = "Harmaa = osittainen luku tai suppeampi kattavuus kuin muilla - ei suoraan vertailukelpoinen",
    x = NULL, y = NULL,
    caption = "Lähde: Lahdevertailu_33mrd.md - huom. erot laskentatavoissa ja kattavuudessa, ks. tiedoston huomautukset"
  ) +
  TEEMA +
  theme(axis.text.x = element_text(size = 8.3, lineheight = 0.9),
        strip.text = element_text(face = "bold", size = 12))

tallenna("Kuvat/datakeskus_lahdevertailu_kaytto_33mrd.png", kuvio, leveys = 11.5, korkeus = 7)

cat("\nValmis. Kuvio tallennettu skriptin kansion Kuvat-alikansioon.\n")
