# =============================================================================
# Datakeskusinvestointien vaikutukset: teeman 33 mrd. €:n (diagonaali-
# skenaario, keskimmäinen) KUMULATIIVISET VEROTULOT ajan yli - koko
# rakennusaika (v1-2) + 10 käyttövuotta (v3-12).
#
# Käyttää suoraan datakeskus_vaikutukset.R:n valmista mallia (laske()).
# Keskimmäinen skenaario teeman "diagonaali"-käytännöllä: inv 33 mrd. € +
# skenaario "keskimmäinen" (ks. Datakeskusteema.md).
#
# HUOM: rakennusvaiheen verotulot (vero_rak) ovat kertaluonteisia (koko
# rakennusajalta yhteensä), käyttövaiheen verotulot (vero_kaytto) ovat
# vuosittaisia. Kumulatiivinen sarja jakaa rakennusvaiheen summan tasan
# rakennusvuosille ja lisää sen jälkeen käyttövaiheen vuotuisen summan
# joka käyttövuodelle.
#
# Tuottaa yhden kuvion (PNG):
#   Kuvat/datakeskus_kumulatiiviset_verotulot_33mrd.png
#
# Käyttö:
#   Rscript datakeskus_kumulatiiviset_verotulot_33mrd_kuvio.R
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

# --- Teeman 33 mrd. €:n "diagonaali"-käytäntö, keskimmäinen skenaario -----
r_rak    <- laske(33, 2, P)
r_kaytto <- laske(33, 2, P)

rakennusvuodet <- P$rakennusvuodet   # oletus 2
kayttovuodet   <- P$kayttovuodet     # oletus 10

vero_rak_yht    <- sum(r_rak$vero_rak)       # kertaluonteinen, koko rakennusaika, M€
vero_kaytto_v   <- sum(r_kaytto$vero_kaytto) # M€ / käyttövuosi

vero_rak_v <- vero_rak_yht / rakennusvuodet  # tasattu vuosivauhti rakennusvaiheessa

n_vuotta <- rakennusvuodet + kayttovuodet
vuosi <- 1:n_vuotta
vuotuinen <- ifelse(vuosi <= rakennusvuodet, vero_rak_v, vero_kaytto_v)
kumulatiivinen <- cumsum(vuotuinen)
vaihe <- ifelse(vuosi <= rakennusvuodet, "Rakennusvaihe", "Käyttövaihe")

df <- data.frame(vuosi = vuosi, vuotuinen = vuotuinen,
                  kumulatiivinen = kumulatiivinen, vaihe = vaihe)

loppusumma <- tail(df$kumulatiivinen, 1)
mallin_kumulatiivinen <- vero_rak_yht + kayttovuodet * vero_kaytto_v

cat("=====================================================================\n")
cat(" TEEMAN 33 MRD. €:N SKENAARIO - KUMULATIIVISET VEROTULOT (keskimmäinen)\n")
cat("=====================================================================\n")
cat(sprintf("Rakennusvaihe yhteensä (v1-%d):      %s M€ (%s M€/v)\n",
            rakennusvuodet, fmt(vero_rak_yht, 1), fmt(vero_rak_v, 1)))
cat(sprintf("Käyttövaihe / vuosi (v%d-%d):         %s M€/v\n",
            rakennusvuodet + 1, n_vuotta, fmt(vero_kaytto_v, 1)))
cat(sprintf("Kumulatiivinen verotulo vuonna %d:    %s M€\n", n_vuotta, fmt(loppusumma, 1)))
cat(sprintf("Vertailu (malli, rak + %d x kaytto):  %s M€\n", kayttovuodet, fmt(mallin_kumulatiivinen, 1)))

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
# Kuvio: Kumulatiiviset verotulot ajan yli, porrasmainen alue-kaavio,
# rakennusvaihe (v1-2) ja käyttövaihe (v3-12) eri väreillä + pystyviiva-rajaus
# =============================================================================
df$vaihe <- factor(df$vaihe, levels = c("Rakennusvaihe", "Käyttövaihe"))

raja_x <- rakennusvuodet + 0.5

# Rakennetaan alue-kaavio askelfunktiona (vaiheen mukaan väritettynä) käsin,
# koska geom_area ei tue suoraan askelmaista fill-vaihtoa luontevasti.
askel_df <- df %>%
  arrange(vuosi) %>%
  mutate(vuosi_alku = vuosi - 1, vuosi_loppu = vuosi,
         kum_alku = lag(kumulatiivinen, default = 0))

alue_df <- bind_rows(lapply(seq_len(nrow(askel_df)), function(i) {
  rivi <- askel_df[i, ]
  data.frame(
    x = c(rivi$vuosi_alku, rivi$vuosi_loppu),
    y = c(rivi$kumulatiivinen, rivi$kumulatiivinen),
    vaihe = rivi$vaihe
  )
}))

varit <- c("Rakennusvaihe" = "#6baed6", "Käyttövaihe" = "#2171b5")

kuvio <- ggplot() +
  geom_area(data = alue_df, aes(x = x, y = y, fill = vaihe, group = vaihe),
            position = "identity", alpha = 0.85) +
  geom_step(data = df, aes(x = vuosi - 1, y = lag(kumulatiivinen, default = 0)),
            color = "#08306b", linewidth = 0.8, direction = "hv") +
  geom_vline(xintercept = raja_x, linetype = "dashed", color = "#555555", linewidth = 0.5) +
  annotate("text", x = raja_x - 0.15, y = loppusumma * 0.93,
           label = "Rakennusvaihe\n(v1-2)", hjust = 1, size = 3.4, color = "#555555", fontface = "italic") +
  annotate("text", x = raja_x + 0.15, y = loppusumma * 0.93,
           label = "Käyttövaihe\n(v3-12)", hjust = 0, size = 3.4, color = "#555555", fontface = "italic") +
  annotate("point", x = n_vuotta, y = loppusumma, color = "#08306b", size = 2.2) +
  annotate("text", x = n_vuotta - 0.3, y = loppusumma, hjust = 1, vjust = -0.8,
           label = sprintf("%s M€", fmt(loppusumma, 0)), fontface = "bold", size = 3.8, color = "#08306b") +
  scale_fill_manual(values = varit, name = NULL) +
  scale_x_continuous(breaks = 1:n_vuotta, expand = expansion(mult = c(0.01, 0.04))) +
  scale_y_continuous(labels = label_number(suffix = " M€", big.mark = " ", decimal.mark = ","),
                      expand = expansion(mult = c(0, 0.1))) +
  labs(
    title = "Kumulatiiviset verotulot: rakennus- ja käyttövaihe (33 mrd. €)",
    subtitle = "Keskimmäinen skenaario. Rakennusvaihe (v1-2): kertaluonteinen summa jaettuna tasan;\nkäyttövaihe (v3-12): verotulot kasvavat tasaisesti joka vuosi",
    x = "Vuosi", y = "Kumulatiiviset verotulot (M€)",
    caption = "Lähde: datakeskus_vaikutukset.R"
  ) +
  TEEMA

tallenna("Kuvat/datakeskus_kumulatiiviset_verotulot_33mrd.png", kuvio, leveys = 9.5, korkeus = 6.5)

cat("\nValmis. Kuvio tallennettu skriptin kansion Kuvat-alikansioon.\n")
