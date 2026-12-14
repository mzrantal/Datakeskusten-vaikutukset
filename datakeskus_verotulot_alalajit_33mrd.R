# =============================================================================
# Datakeskusinvestointien vaikutukset: teeman 33 mrd. €:n (diagonaali-
# skenaario, keskimmäinen) verotulojen ALALAJIT - rakennusvaihe vs.
# käyttövaihe, viisi verolajia (Yhteisövero, ALV (netto), Tulovero,
# Kiinteistövero, Sähkövero).
#
# Käyttää suoraan datakeskus_vaikutukset.R:n valmista mallia (laske()).
# Keskimmäinen skenaario teeman "diagonaali"-käytännöllä: inv 33 mrd. € +
# skenaario "keskimmäinen" (ks. Datakeskusteema.md).
#
# HUOM: rakennusvaihe on kertaluonteinen (koko rakennusaika, M€) ja
# käyttövaihe vuosittainen (M€/v) - pylväät EIVÄT ole suoraan
# yhteenlaskettavissa / vertailukelpoisia summina, vaikka ne piirretään
# vierekkäin samaan kuvioon.
#
# Tuottaa yhden kuvion (PNG):
#   Kuvat/datakeskus_verotulot_alalajit_33mrd.png
#
# Käyttö:
#   Rscript datakeskus_verotulot_alalajit_33mrd_kuvio.R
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
r <- laske(33, 2, P)

cat("=====================================================================\n")
cat(" TEEMAN 33 MRD. €:N SKENAARIO - VEROTULOJEN ALALAJIT (keskimmäinen)\n")
cat("=====================================================================\n")
cat("\n--- Rakennusvaihe (kertaluonteinen, M€) ---\n")
print(round(r$vero_rak, 1))
cat(sprintf("Yhteensä: %s M€\n", fmt(sum(r$vero_rak), 1)))
cat("\n--- Käyttövaihe (M€/v) ---\n")
print(round(r$vero_kaytto, 1))
cat(sprintf("Yhteensä: %s M€/v\n", fmt(sum(r$vero_kaytto), 1)))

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
# Kuvio: Verotulojen alalajit, rakennusvaihe vs. käyttövaihe (facet),
# pinottu pylväskaavio, fill = verolaji
# =============================================================================
nimet <- c(Yhteisovero = "Yhteisövero", ALV_netto = "ALV (netto)",
           Tulovero = "Tulovero", Kiinteistovero = "Kiinteistövero",
           Sahkovero = "Sähkövero")
JARJESTYS <- c("Kiinteistovero", "ALV_netto", "Yhteisovero", "Tulovero", "Sahkovero")

df <- bind_rows(
  data.frame(Vaihe = "Rakennusvaihe", Verolaji = names(r$vero_rak), Milj = as.numeric(r$vero_rak)),
  data.frame(Vaihe = "Käyttövaihe", Verolaji = names(r$vero_kaytto), Milj = as.numeric(r$vero_kaytto))
)
df$Verolaji <- factor(nimet[df$Verolaji], levels = nimet[JARJESTYS])
df$Vaihe <- factor(df$Vaihe,
  levels = c("Rakennusvaihe", "Käyttövaihe"),
  labels = c("Rakennusvaihe\n(kertaluonteinen, M€)", "Käyttövaihe\n(M€/vuosi)"))

yhteensa <- df %>% group_by(Vaihe) %>% summarise(Yht = sum(Milj), .groups = "drop")

varit <- c("Kiinteistövero" = "#c6dbef", "ALV (netto)" = "#6baed6",
           "Yhteisövero" = "#2171b5", "Tulovero" = "#08306b",
           "Sähkövero" = "#969696")

kuvio <- ggplot(df, aes(x = Vaihe, y = Milj, fill = Verolaji)) +
  geom_col(width = 0.55, color = "white", linewidth = 0.3) +
  geom_text(aes(label = ifelse(Milj >= 1, fmt(Milj, 0), "")),
            position = position_stack(vjust = 0.5),
            color = "white", size = 3.5, fontface = "bold") +
  geom_text(data = yhteensa, aes(x = Vaihe, y = Yht, label = sprintf("Yht. %s M€", fmt(Yht, 0))),
            inherit.aes = FALSE, vjust = -0.6, fontface = "bold", size = 4.1) +
  scale_fill_manual(values = varit, name = "Verolaji", breaks = names(varit)) +
  scale_y_continuous(labels = label_number(suffix = " M€", decimal.mark = ","),
                      expand = expansion(mult = c(0, 0.16))) +
  labs(
    title = "Verotulojen alalajit: rakennus- vs. käyttövaihe (33 mrd. €)",
    subtitle = "Keskimmäinen skenaario. Rakennusvaihe = kertaluonteinen koko rakennusajalta,\nkäyttövaihe = jatkuva summa vuodessa - pylväät EIVÄT ole suoraan yhteenlaskettavia",
    x = NULL, y = "Verotulot (M€, huom. eri aikayksiköt - ks. alaotsikko)",
    caption = "Rakennusvaiheen sähkövero = 0 (ei sähkönkulutusta rakennusaikana).\nLähde: datakeskus_vaikutukset.R (Datakeskusteema.md:n 33 mrd. €:n skenaario)"
  ) +
  TEEMA
tallenna("Kuvat/datakeskus_verotulot_alalajit_33mrd.png", kuvio, leveys = 9.5, korkeus = 7)

cat("\nValmis. Kuvio tallennettu skriptin kansion Kuvat-alikansioon.\n")
