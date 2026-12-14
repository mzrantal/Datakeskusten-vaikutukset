# =============================================================================
# Datakeskusinvestointien vaikutukset: BKT-VAIKUTUKSEN SKAALAUTUVUUS
# investoinnin koon mukaan.
#
# Käyttää suoraan datakeskus_vaikutukset.R:n valmista mallia (laske()).
# Keskimmäinen skenaario (s=2) investointitasoilla inv = 12, 21,4, 31, 33, 36
# mrd. € (sisältää teeman 33 mrd. €:n "diagonaali"-käytännön keskimmäisen
# pisteen, ks. Datakeskusteema.md).
#
# Malli skaalaa suoraan kertoimella k = inv / 12, joten sekä rakennusvaiheen
# (bkt_rak, kertaluonteinen, M€) että käyttövaiheen (bkt_kaytto, vuosittainen,
# M€/v) BKT-vaikutuksen pitäisi kasvaa suunnilleen lineaarisesti investoinnin
# koon mukaan. Rakennus- ja käyttövaihe ovat eri yksiköissä (kertaluonteinen
# vs. vuotuinen), joten niitä ei esitetä samassa paneelissa samalla
# y-akselilla, vaan kahdessa erillisessä facetissa (scales = "free_y").
#
# Tuottaa yhden kuvion (PNG):
#   Kuvat/datakeskus_bkt_skaalautuvuus.png
#
# Käyttö:
#   Rscript datakeskus_bkt_skaalautuvuus_kuvio.R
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

# --- Investointitasot, keskimmäinen skenaario (s=2) -------------------------
investoinnit <- c(12, 21.4, 31, 33, 36)

tulokset <- lapply(investoinnit, function(inv) {
  r <- laske(inv, 2, P)
  data.frame(investointi = inv, bkt_rak = r$bkt_rak, bkt_kaytto = r$bkt_kaytto)
})
df_leveä <- bind_rows(tulokset)

df <- bind_rows(
  data.frame(investointi = df_leveä$investointi, vaihe = "Rakennusvaihe (kertaluonteinen)",
             bkt = df_leveä$bkt_rak),
  data.frame(investointi = df_leveä$investointi, vaihe = "Käyttövaihe (vuosittainen)",
             bkt = df_leveä$bkt_kaytto)
)
df$vaihe <- factor(df$vaihe, levels = c("Rakennusvaihe (kertaluonteinen)", "Käyttövaihe (vuosittainen)"))

cat("=====================================================================\n")
cat(" BKT-VAIKUTUKSEN SKAALAUTUVUUS INVESTOINNIN KOON MUKAAN (keskimmäinen)\n")
cat("=====================================================================\n")
for (i in seq_len(nrow(df_leveä))) {
  rivi <- df_leveä[i, ]
  k <- rivi$investointi / PERUSINVESTOINTI_MRD
  cat(sprintf("Investointi %5s mrd. € (k=%s): BKT rakennusvaihe %8s M€  |  BKT käyttövaihe %7s M€/v\n",
              fmt(rivi$investointi, 1), fmt(k, 2), fmt(rivi$bkt_rak, 0), fmt(rivi$bkt_kaytto, 0)))
}
# Lineaarisuuden tarkistus: BKT / investointi pitäisi pysyä suunnilleen vakiona
suhde_rak    <- df_leveä$bkt_rak / df_leveä$investointi
suhde_kaytto <- df_leveä$bkt_kaytto / df_leveä$investointi
cat(sprintf("\nBKT rakennusvaihe / investointi (M€ / mrd. €):    %s\n",
            paste(fmt(suhde_rak, 1), collapse = "  ")))
cat(sprintf("BKT käyttövaihe / investointi (M€/v / mrd. €):    %s\n",
            paste(fmt(suhde_kaytto, 1), collapse = "  ")))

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
# Kuvio: BKT-vaikutuksen skaalautuvuus investoinnin koon mukaan, kaksi
# facettia (rakennus- ja käyttövaihe, eri yksiköt -> scales = "free_y")
# =============================================================================
varit <- c("Rakennusvaihe (kertaluonteinen)" = "#2171b5",
           "Käyttövaihe (vuosittainen)"      = "#6baed6")

nimiöt <- c(
  "Rakennusvaihe (kertaluonteinen)" = "Rakennusvaihe (M€, kertaluonteinen)",
  "Käyttövaihe (vuosittainen)"      = "Käyttövaihe (M€/v, vuosittainen)"
)

kuvio <- ggplot(df, aes(x = investointi, y = bkt, color = vaihe)) +
  geom_line(linewidth = 0.9) +
  geom_point(size = 2.6) +
  facet_wrap(~vaihe, scales = "free_y", labeller = labeller(vaihe = nimiöt)) +
  scale_color_manual(values = varit, guide = "none") +
  scale_x_continuous(breaks = investoinnit,
                      labels = fmt(investoinnit, 1)) +
  scale_y_continuous(labels = label_number(big.mark = " ", decimal.mark = ","),
                      expand = expansion(mult = c(0.08, 0.12))) +
  labs(
    title = "BKT-vaikutuksen skaalautuvuus investoinnin koon mukaan",
    subtitle = "Keskimmäinen skenaario. Malli skaalaa suoraan kertoimella k = investointi / 12 mrd. €,\njoten molemmat vaiheet kasvavat suunnilleen lineaarisesti investoinnin koon mukaan",
    x = "Investointi (mrd. €)", y = "BKT-vaikutus (M€)",
    caption = "Lähde: datakeskus_vaikutukset.R. Keskimmäinen skenaario."
  ) +
  TEEMA +
  theme(strip.text = element_text(face = "bold"))

tallenna("Kuvat/datakeskus_bkt_skaalautuvuus.png", kuvio, leveys = 10, korkeus = 6)

cat("\nValmis. Kuvio tallennettu skriptin kansion Kuvat-alikansioon.\n")
