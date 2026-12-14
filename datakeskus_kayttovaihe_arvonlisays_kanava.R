# =============================================================================
# Datakeskusinvestointien vaikutukset: mistä käyttövaiheen arvonlisäys
# (BKT-vaikutus) syntyy teeman 33 mrd. €:n keskimmäisessä skenaariossa?
#
# Käyttää suoraan datakeskus_vaikutukset.R:n valmista mallia (laske()).
# Keskimmäinen skenaario teeman "diagonaali"-käytännöllä: inv 33 mrd. € +
# skenaario "keskimmäinen" (ks. Datakeskusteema.md ja Lahdevertailu_33mrd.md).
#
# Jakaa käyttövaiheen BKT-vaikutuksen (bkt_kaytto) kahteen kanavaan:
#   Palveluvienti netto = X - M_sahko      (siirtohinnoittelu emoyhtiölle,
#                                            sähkön tuontiosuudella netotettuna)
#   Kulutus netto       = C_kaytto - M_C_kaytto (työllisyyden kautta syntyvä
#                                            kulutus, tuontisisällöllä netotettuna)
# Näiden summa = bkt_kaytto.
#
# Tuottaa yhden kuvion (PNG):
#   datakeskus_kayttovaihe_arvonlisays_kanava.png
#
# Käyttö:
#   Rscript datakeskus_kayttovaihe_arvonlisays_kanava.R
# Riippuvuudet: ggplot2, scales
# =============================================================================

Sys.setlocale("LC_ALL", "C.utf8")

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

# --- Keskimmäinen skenaario: inv = 33 mrd. €, s = 2 -------------------------
r <- laske(33, 2, P)

palveluvienti_netto <- r$X - r$M_sahko
kulutus_netto <- r$C_kaytto - r$M_C_kaytto
yhteensa <- palveluvienti_netto + kulutus_netto

stopifnot(abs(yhteensa - r$bkt_kaytto) < 1e-6)

cat("=====================================================================\n")
cat(" KÄYTTÖVAIHEEN ARVONLISÄYKSEN KANAVA (33 mrd. €, keskimmäinen skenaario)\n")
cat("=====================================================================\n")
cat(sprintf("Palveluvienti netto (X - M_sahko):      %s M€/v (%s %%)\n",
            fmt(palveluvienti_netto, 0), fmt(100 * palveluvienti_netto / yhteensa, 0)))
cat(sprintf("Kulutus netto (C_kaytto - M_C_kaytto):   %s M€/v (%s %%)\n",
            fmt(kulutus_netto, 0), fmt(100 * kulutus_netto / yhteensa, 0)))
cat(sprintf("Yhteensä (= bkt_kaytto):                 %s M€/v\n", fmt(yhteensa, 0)))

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
# Kuvio: vaakasuuntainen 100%-pinottu pylväs (yksi palkki)
# =============================================================================
osuus_df <- data.frame(
  Kanava = factor(
    c("Palveluvienti netto\n(siirtohinnoittelu emoyhtiölle)",
      "Kulutus netto\n(työllisyyden kautta syntyvä kulutus)"),
    levels = c("Kulutus netto\n(työllisyyden kautta syntyvä kulutus)",
               "Palveluvienti netto\n(siirtohinnoittelu emoyhtiölle)")
  ),
  Milj = c(palveluvienti_netto, kulutus_netto),
  x = "Käyttövaiheen\narvonlisäys"
)
osuus_df$Osuus <- osuus_df$Milj / sum(osuus_df$Milj)
osuus_df$Label <- sprintf("%s\n%s M€/v (%s %%)",
                           sub("\n.*$", "", as.character(osuus_df$Kanava)),
                           fmt(osuus_df$Milj, 0), fmt(100 * osuus_df$Osuus, 0))

kuvio <- ggplot(osuus_df, aes(x = x, y = Milj, fill = Kanava)) +
  geom_col(width = 0.5, color = "white", linewidth = 0.4) +
  geom_text(aes(label = Label), position = position_stack(vjust = 0.5),
            color = "white", size = 4.0, fontface = "bold", lineheight = 0.95) +
  coord_flip() +
  scale_fill_manual(values = c(
    "Kulutus netto\n(työllisyyden kautta syntyvä kulutus)" = "#6baed6",
    "Palveluvienti netto\n(siirtohinnoittelu emoyhtiölle)" = "#08306b"
  ), name = "Kanava", guide = guide_legend(reverse = TRUE)) +
  scale_y_continuous(labels = label_number(suffix = " M€/v", decimal.mark = ","),
                      expand = expansion(mult = c(0, 0.02))) +
  labs(
    title = "Mistä käyttövaiheen arvonlisäys syntyy?",
    subtitle = sprintf("33 mrd. €:n investointi, keskimmäinen skenaario - yhteensä %s M€/v",
                        fmt(yhteensa, 0)),
    x = NULL, y = "Käyttövaiheen arvonlisäys (M€/v)",
    caption = paste0(
      "Valtaosa käyttövaiheen arvonlisäyksestä syntyy palveluviennistä (siirtohinnoittelu emoyhtiölle),\n",
      "ei työllisyyden kautta syntyvästä kulutuksesta. Lähde: datakeskus_vaikutukset.R ",
      "(Datakeskusteema.md:n 33 mrd. €:n skenaario)"
    )
  ) +
  TEEMA +
  theme(
    axis.text.y = element_text(size = 12),
    axis.text.x = element_text(size = 11),
    panel.grid.major.y = element_blank(),
    plot.title = element_text(face = "bold", size = 15),
    legend.position = "bottom",
    legend.title = element_blank()
  ) +
  guides(fill = guide_legend(reverse = TRUE, nrow = 1))

tallenna("Kuvat/datakeskus_kayttovaihe_arvonlisays_kanava.png", kuvio, leveys = 9.5, korkeus = 4.2)

cat("\nValmis.\n")
