# =============================================================================
# Datakeskusinvestointien vaikutukset: teeman 33 mrd. €:n (keskimmäinen,
# toteutumapainotettu) skenaario - investointilajit, BKT-vaikutus ja
# julkisen talouden verotulot, rakennus- ja käyttövaihe.
#
# Käyttää suoraan datakeskus_vaikutukset.R:n valmista mallia (laske()).
# Alhainen/Keskim./Korkea-skenaariot lasketaan teeman omalla "diagonaali"-
# käytännöllä: alhainen = inv 31 mrd. € + skenaario "alhainen", keskim. =
# inv 33 mrd. € + skenaario "keskimmäinen", korkea = inv 36 mrd. € +
# skenaario "korkea" (ks. Datakeskusteema.md ja Lahdevertailu_33mrd.md).
#
# Tuottaa kolme kuviota (PNG), ERILLÄÄN olemassa olevista
# *_2027_2028.png-kuvioista (jotka kuvaavat Dataikkunan vuosikohtaista
# ilmoitettua investointia, eivät teeman 33 mrd. €:n skenaariota):
#   datakeskus_investointilajit_33mrd.png
#   datakeskus_bkt_vaikutus_33mrd.png
#   datakeskus_verotulot_33mrd.png
#
# Käyttö:
#   Rscript datakeskus_33mrd_kuviot.R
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
cat(" TEEMAN 33 MRD. €:N SKENAARIO (diagonaali: 31/33/36 mrd. €)\n")
cat("=====================================================================\n")
for (s in SKENAARIOT) {
  t <- tulokset[[s]]
  cat(sprintf("\n--- %s ---\n", s))
  cat(sprintf("Rakennusvaihe: BKT %s M€, verotulot %s M€\n", fmt(t$bkt_rak), fmt(sum(t$vero_rak), 1)))
  cat(sprintf("Käyttövaihe:   BKT %s M€/v, verotulot %s M€/v\n", fmt(t$bkt_kaytto), fmt(sum(t$vero_kaytto), 1)))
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
# Kuvio 1: Investointilajit (keskimmäinen 33 mrd. €:n skenaario)
# Samat muistion osuudet kuin datakeskus_ohjelma_2027_2028.R:ssä.
# =============================================================================
OSUUS_IT           <- 0.70
OSUUS_TALOTEKNIIKKA <- 0.175
OSUUS_MAANRAKENNUS  <- 0.125
MAA_JA_VESI_OSUUS   <- 0.375

inv_33 <- 33
it_infra      <- inv_33 * OSUUS_IT
talotekniikka <- inv_33 * OSUUS_TALOTEKNIIKKA
rakennus_yht  <- inv_33 * OSUUS_MAANRAKENNUS
maa_ja_vesi   <- rakennus_yht * MAA_JA_VESI_OSUUS
muut_talorak  <- rakennus_yht - maa_ja_vesi

il_df <- data.frame(
  Laji = factor(
    c("IT- ja palvelininfrastruktuuri", "Talotekniikka ja sähköinfrastruktuuri",
      "Muut talorakennukset kuin asuinrak.", "Maa ja vesi"),
    levels = c("Maa ja vesi", "Muut talorakennukset kuin asuinrak.",
               "Talotekniikka ja sähköinfrastruktuuri", "IT- ja palvelininfrastruktuuri")
  ),
  Mrd = c(it_infra, talotekniikka, muut_talorak, maa_ja_vesi),
  x = "33 mrd. €:n\ninvestointi"
)
il_yht <- sum(il_df$Mrd)

kuvio1 <- ggplot(il_df, aes(x = x, y = Mrd, fill = Laji)) +
  geom_col(width = 0.55, color = "white", linewidth = 0.3) +
  geom_text(aes(label = sprintf("%s mrd. €", fmt(Mrd, 1))), position = position_stack(vjust = 0.5),
            color = "white", size = 3.6, fontface = "bold") +
  geom_text(data = data.frame(x = unique(il_df$x), Yht = il_yht),
            aes(x = x, y = Yht, label = sprintf("Yhteensä %s mrd. €", fmt(Yht, 1))),
            inherit.aes = FALSE, vjust = -0.7, fontface = "bold", size = 4.2) +
  scale_fill_manual(values = c(
    "Maa ja vesi" = "#c6dbef",
    "Muut talorakennukset kuin asuinrak." = "#6baed6",
    "Talotekniikka ja sähköinfrastruktuuri" = "#2171b5",
    "IT- ja palvelininfrastruktuuri" = "#08306b"
  ), name = "Investointilaji") +
  scale_y_continuous(labels = label_number(suffix = " mrd. €", decimal.mark = ","),
                      expand = expansion(mult = c(0, 0.14))) +
  labs(
    title = "Datakeskusinvestoinnin jakautuminen investointilajeihin",
    subtitle = "33 mrd. €, keskimmäinen toteutumapainotettu skenaario - T&K-investoinnit: 0",
    x = NULL, y = "Investointi (mrd. €)",
    caption = "Lähde: datakeskus_vaikutukset.R (Datakeskusteema.md:n 33 mrd. €:n skenaario)"
  ) +
  TEEMA +
  theme(axis.text.x = element_text(size = 12), plot.title = element_text(face = "bold", size = 15))
tallenna("Kuvat/datakeskus_investointilajit_33mrd.png", kuvio1, leveys = 8.5, korkeus = 7)

# =============================================================================
# Kuvio 2: BKT-vaikutus, rakennusvaihe (kertaluonteinen) vs. käyttövaihe
# (vuosittainen, toistuva), skenaarioiden vaihteluväli
# =============================================================================
bkt_df <- data.frame(
  Vaihe = factor(c("Rakennusvaihe\n(kertaluonteinen, koko rakennusaika)",
                    "Käyttövaihe\n(vuosittain, toistuva)"),
                 levels = c("Rakennusvaihe\n(kertaluonteinen, koko rakennusaika)",
                            "Käyttövaihe\n(vuosittain, toistuva)")),
  Alhainen = c(tulokset$Alhainen$bkt_rak, tulokset$Alhainen$bkt_kaytto) / 1000,
  Keskimmäinen = c(tulokset$Keskimmäinen$bkt_rak, tulokset$Keskimmäinen$bkt_kaytto) / 1000,
  Korkea = c(tulokset$Korkea$bkt_rak, tulokset$Korkea$bkt_kaytto) / 1000
)

bkt_off <- 0.055 * max(bkt_df$Korkea)
kuvio2 <- ggplot(bkt_df, aes(x = Vaihe, y = Keskimmäinen)) +
  geom_col(width = 0.5, fill = "#08519c") +
  geom_errorbar(aes(ymin = Alhainen, ymax = Korkea), width = 0.15, linewidth = 0.8, color = "#333333") +
  geom_text(aes(y = Korkea + 2.4 * bkt_off, label = sprintf("%s mrd. €", fmt(Keskimmäinen, 2))),
            fontface = "bold", size = 4) +
  geom_text(aes(y = Korkea + bkt_off, label = sprintf("(%s-%s)", fmt(Alhainen, 2), fmt(Korkea, 2))),
            size = 3, color = "#555555") +
  scale_y_continuous(labels = label_number(suffix = " mrd. €", decimal.mark = ","),
                      expand = expansion(mult = c(0, 0.22))) +
  labs(
    title = "33 mrd. €:n datakeskusinvestoinnin BKT-vaikutus",
    subtitle = "Pylväs = keskimmäinen skenaario, jana = alhainen-korkea -vaihteluväli",
    x = NULL, y = "BKT-vaikutus (mrd. €)",
    caption = "Huom: rakennusvaihe (kertaluonteinen koko rakennusaika) ja käyttövaihe (jatkuva, vuodessa)\nEIVÄT ole suoraan yhteenlaskettavissa - eri aikayksiköt. Lähde: datakeskus_vaikutukset.R"
  ) +
  TEEMA
tallenna("Kuvat/datakeskus_bkt_vaikutus_33mrd.png", kuvio2, leveys = 8.5)

# =============================================================================
# Kuvio 3: Verotulot, rakennusvaihe vs. käyttövaihe, valtio/kunnat-jako,
# skenaarioiden vaihteluväli
# =============================================================================
vero_df <- bind_rows(lapply(SKENAARIOT, function(s) {
  t <- tulokset[[s]]
  valtio_rak <- sum(t$vero_rak) - t$kunnat_rak
  valtio_kaytto <- sum(t$vero_kaytto) - t$kunnat_kaytto
  bind_rows(
    data.frame(Vaihe = "Rakennusvaihe", Skenaario = s, Saaja = c("Valtio", "Kunnat"),
               Milj = c(valtio_rak, t$kunnat_rak)),
    data.frame(Vaihe = "Käyttövaihe", Skenaario = s, Saaja = c("Valtio", "Kunnat"),
               Milj = c(valtio_kaytto, t$kunnat_kaytto))
  )
}))
vero_df$Vaihe <- factor(vero_df$Vaihe, levels = c("Rakennusvaihe", "Käyttövaihe"),
                         labels = c("Rakennusvaihe\n(kertaluonteinen)", "Käyttövaihe\n(vuosittain)"))
vero_df$Saaja <- factor(vero_df$Saaja, levels = c("Kunnat", "Valtio"))

vero_keskimm <- vero_df %>% filter(Skenaario == "Keskimmäinen")
vero_ala_korkea <- vero_df %>%
  group_by(Vaihe, Skenaario) %>% summarise(Yht = sum(Milj), .groups = "drop") %>%
  tidyr::pivot_wider(names_from = Skenaario, values_from = Yht)
vero_keskimm_yht <- vero_keskimm %>% group_by(Vaihe) %>% summarise(Yht = sum(Milj), .groups = "drop") %>%
  left_join(vero_ala_korkea, by = "Vaihe")

kuvio3 <- ggplot(vero_keskimm, aes(x = Vaihe, y = Milj, fill = Saaja)) +
  geom_col(width = 0.45, color = "white", linewidth = 0.3) +
  geom_text(aes(label = fmt(Milj, 0)), position = position_stack(vjust = 0.5),
            color = "white", size = 3.6, fontface = "bold") +
  geom_errorbar(data = vero_keskimm_yht, aes(x = Vaihe, y = Yht, ymin = Alhainen, ymax = Korkea),
                inherit.aes = FALSE, width = 0.15, linewidth = 0.8, color = "#333333") +
  geom_text(data = vero_keskimm_yht, aes(x = Vaihe, y = Korkea, label = sprintf("Yht. %s M€ (%s-%s)",
            fmt(Yht, 0), fmt(Alhainen, 0), fmt(Korkea, 0))),
            inherit.aes = FALSE, vjust = -0.6, fontface = "bold", size = 3.4) +
  scale_fill_manual(values = c("Kunnat" = "#6baed6", "Valtio" = "#08306b"), name = "Saaja") +
  scale_y_continuous(labels = label_number(suffix = " M€", decimal.mark = ","),
                      expand = expansion(mult = c(0, 0.2))) +
  labs(
    title = "33 mrd. €:n datakeskusinvestoinnin julkisen talouden verotulot",
    subtitle = "Pylväät = keskimmäinen skenaario, jana = alhainen-korkea -vaihteluväli",
    x = NULL, y = "Verotulot (milj. €, rakennusvaihe koko ajalta / käyttövaihe vuodessa)",
    caption = "Rakennusvaihe: kertaluonteinen koko rakennusajalta. Käyttövaihe: jatkuva, vuodessa\n(sis. sähköveron). Nämä EIVÄT ole suoraan yhteenlaskettavissa. Lähde: datakeskus_vaikutukset.R"
  ) +
  TEEMA
tallenna("Kuvat/datakeskus_verotulot_33mrd.png", kuvio3, leveys = 9)

cat("\nValmis. Kaikki kolme 33 mrd. €:n kuviota tallennettu skriptin kansioon.\n")
