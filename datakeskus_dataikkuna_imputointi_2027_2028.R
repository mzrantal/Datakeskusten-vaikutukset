# =============================================================================
# Dataikkunan 2027-2028-hankekannan investointisumma: ilmoitettu vs. imputoitu
# osuus.
#
# HUOM: Tämä kuvio EI perustu datakeskus_vaikutukset.R:n malliin (laske()).
# Luvut on otettu suoraan Dataikkunan 2027-2028-hankekannan liiteaineistosta
# (ks. Datakeskusten_vaikutus_Suomen_talouteenV3.docx, Dataikkuna-liite):
#   2027: yhteensä 21,4 mrd. € (alkuperäinen 13,3, imputoitu 8,1)
#   2028: yhteensä 36,2 mrd. € (alkuperäinen 33,7, imputoitu 2,6)
#   Yhteensä: 57,6 mrd. € (alkuperäinen 47,0, imputoitu 10,6 eli 18,5 %
#   summasta, 13 riviä 44:stä)
#
# Imputointi = puuttuvien investointiarvojen arviointi datakeskushankkeen
# ilmoitetun kapasiteetin ja työntekijämäärän perusteella, kun hanke ei ole
# itse ilmoittanut investointisummaansa.
#
# Tuottaa: Kuvat/datakeskus_dataikkuna_imputointi_2027_2028.png
#
# Käyttö:
#   Rscript datakeskus_dataikkuna_imputointi_2027_2028.R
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

# --- Annetut luvut (Dataikkunan 2027-2028-hankekannan liite) ----------------
ANNETUT <- data.frame(
  Vuosi = c("2027", "2027", "2028", "2028", "Yhteensä", "Yhteensä"),
  Osa = c("Alkuperäinen", "Imputoitu", "Alkuperäinen", "Imputoitu", "Alkuperäinen", "Imputoitu"),
  Mrd = c(13.3, 8.1, 33.7, 2.6, 47.0, 10.6)
)
ANNETUT$Osa <- factor(ANNETUT$Osa, levels = c("Imputoitu", "Alkuperäinen"))
ANNETUT$Ryhma <- factor(ifelse(ANNETUT$Vuosi == "Yhteensä", "Yhteensä", "Vuosittain"),
                         levels = c("Vuosittain", "Yhteensä"))
ANNETUT$Vuosi <- factor(ANNETUT$Vuosi, levels = c("2027", "2028", "Yhteensä"))

# Virallisesti ilmoitetut vuosisummat (dokumentin pyöristämät, voivat poiketa
# osatekijöiden summasta +/-0,1 mrd. € pyöristyksen vuoksi) ja imputoidun
# osuuden prosentti kustakin.
YHTEENSA <- data.frame(
  Vuosi = factor(c("2027", "2028", "Yhteensä"), levels = c("2027", "2028", "Yhteensä")),
  Ryhma = factor(c("Vuosittain", "Vuosittain", "Yhteensä"), levels = c("Vuosittain", "Yhteensä")),
  Yht = c(21.4, 36.2, 57.6),
  Imputoitu = c(8.1, 2.6, 10.6)
)
YHTEENSA$Imputoitu_pros <- 100 * YHTEENSA$Imputoitu / YHTEENSA$Yht

cat("=====================================================================\n")
cat(" DATAIKKUNAN 2027-2028-HANKEKANTA: ILMOITETTU VS. IMPUTOITU\n")
cat("=====================================================================\n")
for (i in seq_len(nrow(YHTEENSA))) {
  cat(sprintf("%-10s yhteensä %6s mrd. e, imputoitu %5s mrd. e (%s %%)\n",
              YHTEENSA$Vuosi[i], fmt(YHTEENSA$Yht[i], 1), fmt(YHTEENSA$Imputoitu[i], 1),
              fmt(YHTEENSA$Imputoitu_pros[i], 1)))
}

kuvio <- ggplot(ANNETUT, aes(x = Vuosi, y = Mrd, fill = Osa)) +
  geom_col(width = 0.6, color = "white", linewidth = 0.4) +
  geom_text(aes(label = sprintf("%s mrd. €", fmt(Mrd, 1)), color = Osa),
            position = position_stack(vjust = 0.5),
            size = 3.8, fontface = "bold", show.legend = FALSE) +
  geom_text(data = YHTEENSA,
            aes(x = Vuosi, y = Yht, label = sprintf("Yhteensä %s mrd. €", fmt(Yht, 1))),
            inherit.aes = FALSE, vjust = -1.5, fontface = "bold", size = 4) +
  geom_text(data = YHTEENSA,
            aes(x = Vuosi, y = Yht, label = sprintf("josta imputoitu %s %%", fmt(Imputoitu_pros, 1))),
            inherit.aes = FALSE, vjust = -0.3, size = 3.3, color = "#555555") +
  facet_grid(. ~ Ryhma, scales = "free_x", space = "free_x", switch = "x") +
  scale_fill_manual(
    values = c("Alkuperäinen" = "#2171b5", "Imputoitu" = "#c6dbef"),
    breaks = c("Alkuperäinen", "Imputoitu"),
    name = "Investoinnin\nalkuperä"
  ) +
  scale_color_manual(values = c("Alkuperäinen" = "white", "Imputoitu" = "#08306b"), guide = "none") +
  scale_y_continuous(labels = label_number(suffix = " mrd. €", decimal.mark = ","),
                      expand = expansion(mult = c(0, 0.22))) +
  labs(
    title = "Dataikkunan 2027-2028-hankekanta: kuinka suuri osa\ninvestointisummasta on imputoitu?",
    subtitle = "Investointisumma yhteensä 57,6 mrd. € - josta imputoitu 10,6 mrd. € (18,5 %, 13 riviä 44:stä)",
    x = NULL, y = "Investointisumma (mrd. €)",
    caption = paste0(
      "Imputointi = puuttuvien investointiarvojen arviointi hankkeen ilmoitetun kapasiteetin ja\n",
      "työntekijämäärän perusteella, kun hanke ei ole itse ilmoittanut investointisummaansa.\n",
      "Lähde: Dataikkunan 2027-2028-hankekanta (Datakeskusten_vaikutus_Suomen_talouteenV3.docx, Dataikkuna-liite)."
    )
  ) +
  TEEMA +
  theme(
    strip.background = element_blank(),
    strip.text = element_blank(),
    strip.placement = "outside",
    panel.spacing.x = unit(1.4, "lines"),
    axis.text.x = element_text(size = 12),
    plot.title = element_text(face = "bold", size = 15),
    plot.margin = margin(t = 10, r = 12, b = 8, l = 8)
  )

tallenna("Kuvat/datakeskus_dataikkuna_imputointi_2027_2028.png", kuvio, leveys = 9, korkeus = 7)

cat("\nValmis.\n")
