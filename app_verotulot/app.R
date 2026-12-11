# =============================================================================
# Shiny-sovellus: datakeskusinvestoinnin verotulot julkiselle taloudelle,
# eroteltuna suoriin ja epäsuoriin (ml. kerrannais-) vaikutuksiin.
#
# Oletusarvot = datakeskus_vaikutukset.R:n keskimmäinen skenaario (sama kuin
# kuvissa verotulot_per_mrd*.png). Paikallinen ajo repositorion juuresta:
#   shiny::runApp("app_verotulot")
# =============================================================================

library(shiny)
library(bslib)

# VM:n katsauspaletti; sama väri verolajille kaikissa kuvissa
VEROLAJIT <- c(Tulovero = "#006475", Yhteisovero = "#C48903", ALV = "#0098E8",
               Kiinteistovero = "#9DA8A6", Sahkovero = "#1B396D")
NIMET <- c(Tulovero = "Tulovero", Yhteisovero = "Yhteisövero", ALV = "Arvonlisävero (netto)",
           Kiinteistovero = "Kiinteistövero", Sahkovero = "Sähkövero")
TEKSTI2 <- "#52514e"
RUUDUKKO <- "#ECECE8"

SARAKKEET <- c("Verolaji", "Rak. suorat", "Rak. epäsuorat", "Käyttö suorat / v",
               "Käyttö epäsuorat / v", "Muutos käyttö / v")

fmt <- function(x, d = 1) {
  formatC(round(x, d), format = "f", digits = d, big.mark = " ", decimal.mark = ",")
}

# -----------------------------------------------------------------------------
# Parametrit: id, nimi, oletus, askel, min, max, ryhmä, selite
# -----------------------------------------------------------------------------
PARAM <- list(
  # Sähkö
  mw_per_mrd   = list("Sähköteho (MW / mrd. €)", 30, 1, 5, 100, "Sähkö"),
  kayttoaste   = list("Käyttöaste (%)", 85, 1, 10, 100, "Sähkö"),
  sahkovero    = list("Sähkövero (€/MWh)", 22.66, 0.1, 0, 60, "Sähkö",
                      "Veroluokka I = 22,66 €/MWh, veroluokka II = 0,5 €/MWh"),
  sahkon_hinta = list("Sähkön hinta + siirto (€/MWh)", 60, 5, 0, 300, "Sähkö",
                      "Vaikuttaa siirtohinnoittelun kustannuspohjaan"),
  # Kiinteistövero
  kv_pros      = list("Kiinteistöveroprosentti (%)", 1.25, 0.05, 0, 5, "Kiinteistövero",
                      "Yleinen 0,93–2,00 %, voimalaitokset enintään 3,10 %"),
  verotusarvo  = list("Verotusarvo investoinnista (%)", round(1750 / 120, 2), 0.5, 0, 50, "Kiinteistövero",
                      "Muistio: 1 750 M€ / 12 mrd. €"),
  # Yhteisövero
  voittolisa   = list("Siirtohinnoittelun voittolisä (%)", 5, 0.5, 0, 30, "Yhteisövero",
                      "OECD:n turvasatama 5 %, muistion yläraja 8 %"),
  yhteisovero  = list("Yhteisöverokanta (%)", 18, 1, 0, 40, "Yhteisövero"),
  it_osuus     = list("IT-laitteiden osuus investoinnista (%)", 75, 1, 0, 100, "Yhteisövero"),
  it_poisto    = list("IT-laitteiden poistoaika (v)", 5, 1, 1, 15, "Yhteisövero"),
  rak_poisto   = list("Rakennusten poistoaika (v)", 25, 1, 5, 60, "Yhteisövero"),
  # Työllisyys ja epäsuorat
  kerroin      = list("Epäsuora+indusoitu / suora työllisyys", 1.2, 0.1, 0, 5, "Työllisyys ja epäsuorat",
                      "Deloitte (Hamina): 1,2"),
  fi_osuus     = list("Suomessa verotettujen osuus, rakennusvaihe (%)", 60, 5, 0, 100, "Työllisyys ja epäsuorat"),
  ttv_korjaus  = list("Käyttövaiheen tuloveron korjaus (%)", 0, 1, -50, 50, "Työllisyys ja epäsuorat",
                      "Työtulovähennyksen puuttuminen: noin −23 %"),
  syrjaytys    = list("Syrjäytyminen: epäsuorista ei uutta (%)", 0, 5, 0, 100, "Työllisyys ja epäsuorat",
                      "Osuus epäsuorista verotuloista, joka siirtyy muualta taloudesta")
)
OLETUS <- lapply(PARAM, `[[`, 2)

# Muistion kiinteät perusluvut (per 12 mrd. €, keskimmäinen skenaario)
RAK_HTV_PER_MRD <- 1231          # Google, kaikki työllisyys
VERO_PER_HTV    <- 9362          # €, 50 000 € palkka, Vero.fi 2026
RAK_YHTEISO_12  <- 33.75         # M€, urakoitsijat ja toimittajat (18 %)
RAK_ALV_12      <- 33            # M€
SUORAT_SKAALA   <- 2000 / 2750   # käyttövaiheen suorat 2 000 htv / 33 mrd. € (aiempi 2 750)
KAYTTO_TV_12    <- 44.22 * SUORAT_SKAALA  # M€/v, suorat + epäsuorat
KAYTTO_ALV_12   <- 7             # M€/v
SUORAT_HTV_12   <- 1000 * SUORAT_SKAALA   # käyttövaiheen suorat htv / 12 mrd. €
HENKILOSTOKULU  <- 100000        # € / suora htv

# -----------------------------------------------------------------------------
# Laskenta
# -----------------------------------------------------------------------------
laske <- function(inv, rak_v, p) {
  k <- inv / 12
  kr <- p$kerroin / 1.2                     # epäsuorien skaalaus oletukseen nähden
  mwh <- inv * p$mw_per_mrd * p$kayttoaste / 100 * 8760
  opex <- mwh * p$sahkon_hinta / 1e6 + k * SUORAT_HTV_12 * HENKILOSTOKULU / 1e6
  poistot <- if (isTRUE(p$poistot_mukaan)) {
    inv * 1000 * (p$it_osuus / 100 / p$it_poisto + (1 - p$it_osuus / 100) / p$rak_poisto)
  } else 0
  kv_v <- inv * 1000 * p$verotusarvo / 100 * p$kv_pros / 100
  ep <- 1 - p$syrjaytys / 100

  # Rakennusvaihe (kertaluonteinen)
  tv_rak_suora <- inv * RAK_HTV_PER_MRD / (1 + 1.2) * p$fi_osuus / 100 * VERO_PER_HTV / 1e6
  rak <- rbind(
    Suorat = c(Tulovero = tv_rak_suora,
               Yhteisovero = k * RAK_YHTEISO_12 * p$yhteisovero / 18,
               ALV = 0,
               Kiinteistovero = kv_v * 0.5 * rak_v,
               Sahkovero = 0),
    Epasuorat = c(Tulovero = tv_rak_suora * p$kerroin * ep,
                  Yhteisovero = 0,
                  ALV = k * RAK_ALV_12 * (1 + p$kerroin) / 2.2 * ep,
                  Kiinteistovero = 0, Sahkovero = 0)
  )
  # Käyttövaihe (vuodessa)
  tv_k <- k * KAYTTO_TV_12 / 2.2 * (1 + p$ttv_korjaus / 100)
  kaytto <- rbind(
    Suorat = c(Tulovero = tv_k,
               Yhteisovero = (opex + poistot) * p$voittolisa / 100 * p$yhteisovero / 100,
               ALV = 0,
               Kiinteistovero = kv_v,
               Sahkovero = mwh * p$sahkovero / 1e6),
    Epasuorat = c(Tulovero = tv_k * p$kerroin * ep,
                  Yhteisovero = 0,
                  ALV = k * KAYTTO_ALV_12 * (1 + p$kerroin) / 2.2 * ep,
                  Kiinteistovero = 0, Sahkovero = 0)
  )
  list(rak = rak, kaytto = kaytto, mwh = mwh, opex = opex, poistot = poistot)
}

# -----------------------------------------------------------------------------
# Käyttöliittymä
# -----------------------------------------------------------------------------
syote <- function(id) {
  m <- PARAM[[id]]
  tagList(
    numericInput(id, m[[1]], value = m[[2]], step = m[[3]], min = m[[4]], max = m[[5]]),
    if (length(m) >= 7) tags$div(class = "selite", m[[7]])
  )
}
ryhma <- function(nimi, ...) {
  ids <- names(PARAM)[sapply(PARAM, `[[`, 6) == nimi]
  accordion_panel(nimi, lapply(ids, syote), ...)
}

ui <- page_sidebar(
  title = "Datakeskusten verotulot: suorat ja epäsuorat vaikutukset",
  theme = bs_theme(version = 5, primary = "#006475",
                   base_font = font_collection("Arial", "Helvetica", "sans-serif")),
  fillable = FALSE,
  tags$head(tags$style(HTML("
    .taulukko table { width: 100%; font-variant-numeric: tabular-nums; }
    .taulukko td:not(:first-child), .taulukko th:not(:first-child) { text-align: right; white-space: nowrap; }
    .taulukko tr.summa td { font-weight: 600; border-top: 1px solid #999; }
    .pos { color: #006475; } .neg { color: #A06C00; }
    .selite { font-size: 0.75rem; color: #6c6c68; margin: -0.35rem 0 0.6rem; }
    .form-group { margin-bottom: 0.45rem; }
    .pikavalinnat .btn { margin: 0 0.3rem 0.3rem 0; }
  "))),
  sidebar = sidebar(
    width = 350,
    numericInput("inv", "Investointi (mrd. €)", value = 1, min = 0.1, step = 1),
    tags$div(class = "selite", "1 = tulokset per investoitu miljardi; 33 = vuosina 2027–2028 valmistuvat hankkeet"),
    sliderInput("rak_v", "Rakennusaika (v)", min = 1, max = 6, value = 2, step = 1),
    sliderInput("vuodet", "Käyttövuodet kertymäkuvassa", min = 1, max = 30, value = 15),
    accordion(
      open = FALSE, multiple = TRUE,
      ryhma("Sähkö"),
      ryhma("Kiinteistövero"),
      accordion_panel(
        "Yhteisövero",
        checkboxInput("poistot_mukaan", "Poistot mukaan siirtohinnoittelun kustannuspohjaan", FALSE),
        lapply(names(PARAM)[sapply(PARAM, `[[`, 6) == "Yhteisövero"], syote)
      ),
      ryhma("Työllisyys ja epäsuorat")
    ),
    actionButton("palauta", "Palauta oletusarvot", class = "btn-outline-secondary btn-sm"),
    downloadButton("lataa", "Lataa tulokset (CSV)", class = "btn-sm"),
    tags$p(class = "small text-muted mt-2",
           "Oletusarvot: datakeskus_vaikutukset.R, keskimmäinen skenaario.")
  ),

  card(
    card_header("Pikavalinnat: muuta yhtä tekijää oletuksesta"),
    div(class = "pikavalinnat",
        actionButton("pv_kv310", "Kiinteistövero 3,10 % (voimalaitostaso)", class = "btn-sm btn-outline-primary"),
        actionButton("pv_kv200", "Kiinteistövero 2,00 %", class = "btn-sm btn-outline-primary"),
        actionButton("pv_poistot", "Poistot kustannuspohjaan", class = "btn-sm btn-outline-primary"),
        actionButton("pv_vl8", "Voittolisä 8 %", class = "btn-sm btn-outline-primary"),
        actionButton("pv_sv10", "Sähkövero +10 %", class = "btn-sm btn-outline-primary"),
        actionButton("pv_luokka2", "Riski: sähköveroluokka II", class = "btn-sm btn-outline-warning"),
        actionButton("pv_ttv", "Riski: tuloveron korjaus −23 %", class = "btn-sm btn-outline-warning"),
        actionButton("pv_syr", "Riski: syrjäytyminen 50 %", class = "btn-sm btn-outline-warning"))
  ),

  uiOutput("tunnusluvut"),

  layout_columns(
    col_widths = c(6, 6),
    card(card_header("Verotulot vaiheittain, suorat ja epäsuorat (M€)"),
         plotOutput("pinot", height = "400px"),
         card_footer(class = "small text-muted",
                     "Rakennusvaihe on kertaluonteinen kokonaissumma, käyttövaihe vuotuinen.")),
    card(card_header("Kertyneet verotulot vuosittain (M€)"),
         plotOutput("kertyma", height = "400px"),
         card_footer(class = "small text-muted",
                     "Yhtenäinen viiva = nykyiset parametrit, katkoviiva = oletus."))
  ),

  card(card_header("Verotulot verolajeittain (M€)"), div(class = "taulukko", uiOutput("taulukko"))),

  layout_columns(
    col_widths = c(5, 7),
    card(card_header("Muutos oletukseen: käyttövaihe (M€ / v)"), plotOutput("muutos", height = "300px"),
         card_footer(class = "small text-muted", textOutput("muutos_jako", inline = TRUE))),
  card(
    card_header("Miten luvut on laskettu"),
    tags$ul(
      tags$li(tags$b("Suorat: "), "datakeskuksen sähkövero, kiinteistövero ja yhteisövero, urakoitsijoiden yhteisövero sekä suorien työntekijöiden tulovero."),
      tags$li(tags$b("Epäsuorat: "), "alihankintaketjun ja kulutuksen kautta syntyneiden työpaikkojen tulovero sekä palkkojen kulutuksen ALV (investoinnin oma ALV palautuu)."),
      tags$li("Suorien työntekijöiden osuus tuloverosta on 1 / (1 + kerroin); ALV skaalautuu koko palkkasumman mukana."),
      tags$li("Yhteisövero käyttövaiheessa = (sähkö- ja henkilöstökulut [+ poistot]) × voittolisä × verokanta. Ilman poistoja tulos vastaa mallia; poistojen kanssa tulos on havainnollistava."),
      tags$li("Rakennusvaiheen kiinteistövero = puolet vuotuisesta verosta jokaiselta rakennusvuodelta."),
      tags$li("Syrjäytymisoletus vähentää vain epäsuoria verotuloja; Fingridin ja Fortumin osinkoja tai sähkön hintavaikutuksia ei ole mukana.")
    )
  ))
)

# -----------------------------------------------------------------------------
# Palvelin
# -----------------------------------------------------------------------------
server <- function(input, output, session) {

  parametrit <- reactive({
    p <- OLETUS
    for (n in names(PARAM)) {
      a <- input[[n]]
      if (!is.null(a) && !is.na(a)) p[[n]] <- a
    }
    p$poistot_mukaan <- isTRUE(input$poistot_mukaan)
    p
  })

  tulos <- reactive({
    validate(need(!is.na(input$inv) && input$inv > 0, "Anna investointi positiivisena lukuna."))
    list(nyt = laske(input$inv, input$rak_v, parametrit()),
         oletus = laske(input$inv, input$rak_v, c(OLETUS, poistot_mukaan = FALSE)))
  })

  aseta <- function(id, arvo) updateNumericInput(session, id, value = arvo)
  palauta <- function() {
    for (n in names(PARAM)) aseta(n, PARAM[[n]][[2]])
    updateCheckboxInput(session, "poistot_mukaan", value = FALSE)
  }
  observeEvent(input$palauta, palauta())
  pika <- function(id, f) observeEvent(input[[id]], { palauta(); f() })
  pika("pv_kv310", function() aseta("kv_pros", 3.10))
  pika("pv_kv200", function() aseta("kv_pros", 2.00))
  pika("pv_poistot", function() updateCheckboxInput(session, "poistot_mukaan", value = TRUE))
  pika("pv_vl8", function() aseta("voittolisa", 8))
  pika("pv_sv10", function() aseta("sahkovero", round(22.66 * 1.1, 2)))
  pika("pv_luokka2", function() aseta("sahkovero", 0.5))
  pika("pv_ttv", function() aseta("ttv_korjaus", -23))
  pika("pv_syr", function() aseta("syrjaytys", 50))

  output$tunnusluvut <- renderUI({
    r <- tulos(); n <- r$nyt; o <- r$oletus
    laatikko <- function(otsikko, x, x0, yks) {
      ero <- x - x0
      value_box(
        title = otsikko, value = paste(fmt(x), yks), max_height = "140px",
        tags$span(class = "small",
                  if (abs(ero) < 0.005) "Ei muutosta oletukseen"
                  else sprintf("%s%s oletukseen", if (ero > 0) "+" else "−", fmt(abs(ero))))
      )
    }
    layout_column_wrap(
      width = "190px", fill = FALSE, class = "mb-3",
      laatikko("Rakennusvaihe, suorat", sum(n$rak["Suorat", ]), sum(o$rak["Suorat", ]), "M€"),
      laatikko("Rakennusvaihe, epäsuorat", sum(n$rak["Epasuorat", ]), sum(o$rak["Epasuorat", ]), "M€"),
      laatikko("Käyttövaihe, suorat / v", sum(n$kaytto["Suorat", ]), sum(o$kaytto["Suorat", ]), "M€"),
      laatikko("Käyttövaihe, epäsuorat / v", sum(n$kaytto["Epasuorat", ]), sum(o$kaytto["Epasuorat", ]), "M€")
    )
  })

  output$pinot <- renderPlot({
    r <- tulos()$nyt
    m <- cbind(r$rak["Suorat", ], r$rak["Epasuorat", ], r$kaytto["Suorat", ], r$kaytto["Epasuorat", ])
    ymax <- max(colSums(m)) * 1.15
    par(mar = c(6.5, 3.5, 1, 1), family = "sans", col.axis = TEKSTI2)
    plot(NA, xlim = c(0.4, 4.6), ylim = c(0, ymax), axes = FALSE, xlab = "", ylab = "", yaxs = "i")
    akseli <- pretty(c(0, ymax)); akseli <- akseli[akseli < ymax]
    abline(h = akseli, col = RUUDUKKO)
    axis(2, at = akseli, labels = fmt(akseli, 0), las = 1, lwd = 0, cex.axis = 0.85)
    for (j in 1:4) {
      pohja <- 0
      for (l in names(VEROLAJIT)) {
        v <- m[l, j]
        if (v <= 0) next
        rect(j - 0.32, pohja, j + 0.32, pohja + v, col = VEROLAJIT[l], border = "white", lwd = 1.5)
        if (v > ymax * 0.06) text(j, pohja + v / 2, fmt(v), cex = 0.8,
                                  col = if (l == "Kiinteistovero") "black" else "white")
        pohja <- pohja + v
      }
      text(j, pohja, fmt(pohja), pos = 3, font = 2, cex = 0.9)
    }
    abline(h = 0, lwd = 1)
    axis(1, at = 1:4, labels = c("Suorat", "Epäsuorat", "Suorat", "Epäsuorat"), lwd = 0, cex.axis = 0.9, line = -0.6)
    mtext(c("Rakennusvaihe, yht.", "Käyttövaihe, / v"), side = 1, at = c(1.5, 3.5), line = 1.6, cex = 0.85, font = 2)
    abline(v = 2.5, col = RUUDUKKO, lty = 2)
    par(xpd = TRUE)
    legend("bottom", inset = c(0, -0.36), legend = NIMET, fill = VEROLAJIT, border = NA,
           ncol = 3, bty = "n", cex = 0.8, x.intersp = 0.5)
  }, res = 100)

  output$kertyma <- renderPlot({
    r <- tulos(); v <- input$rak_v; vuodet <- 0:(v + input$vuodet)
    sarja <- function(x, rivi) {
      rak <- if (is.null(rivi)) sum(x$rak) else sum(x$rak[rivi, ])
      kay <- if (is.null(rivi)) sum(x$kaytto) else sum(x$kaytto[rivi, ])
      sapply(vuodet, function(t) rak * min(t, v) / v + kay * max(t - v, 0))
    }
    s <- list(kaikki = sarja(r$nyt, NULL), suorat = sarja(r$nyt, "Suorat"),
              kaikki0 = sarja(r$oletus, NULL), suorat0 = sarja(r$oletus, "Suorat"))
    ymax <- max(unlist(s)) * 1.08
    par(mar = c(3.5, 4, 1, 1), family = "sans", col.axis = TEKSTI2)
    plot(NA, xlim = range(vuodet), ylim = c(0, ymax), axes = FALSE, xlab = "", ylab = "", yaxs = "i")
    akseli <- pretty(c(0, ymax)); akseli <- akseli[akseli < ymax]
    abline(h = akseli, col = RUUDUKKO)
    axis(2, at = akseli, labels = fmt(akseli, 0), las = 1, lwd = 0, cex.axis = 0.85)
    axis(1, at = pretty(vuodet), lwd = 0, cex.axis = 0.85, padj = -0.5)
    mtext("Vuosi investoinnin alusta", side = 1, line = 2.2, col = TEKSTI2, cex = 0.85)
    abline(v = v, lty = 3, col = TEKSTI2)
    text(v, ymax * 0.03, " Käyttö alkaa", adj = c(0, 0), cex = 0.8, col = TEKSTI2)
    lines(vuodet, s$kaikki0, col = "#006475", lwd = 2, lty = 2)
    lines(vuodet, s$suorat0, col = "#C48903", lwd = 2, lty = 2)
    lines(vuodet, s$kaikki, col = "#006475", lwd = 3.5)
    lines(vuodet, s$suorat, col = "#C48903", lwd = 3.5)
    legend("topleft", inset = c(0.02, 0.02), legend = c("Kaikki verotulot", "Vain suorat"),
           col = c("#006475", "#C48903"), lwd = 3.5, bty = "n", cex = 0.85)
  }, res = 100)

  output$muutos <- renderPlot({
    r <- tulos()
    ero_l <- colSums(r$nyt$kaytto) - colSums(r$oletus$kaytto)
    arvot <- c(ero_l, Yhteensa = sum(ero_l))
    nimet <- c(NIMET, Yhteensa = "Yhteensä")
    lim <- max(abs(arvot), 0.5) * 1.7
    par(mar = c(2, 9.5, 0.5, 0.5), family = "sans", col.axis = TEKSTI2)
    y <- rev(seq_along(arvot))
    plot(NA, xlim = c(-lim, lim), ylim = c(0.4, length(arvot) + 0.6), axes = FALSE, xlab = "", ylab = "")
    akseli <- pretty(c(-lim, lim)); abline(v = akseli, col = RUUDUKKO)
    axis(1, at = akseli, labels = fmt(akseli, 1), lwd = 0, cex.axis = 0.8, padj = -0.5)
    rect(0, y - 0.3, arvot, y + 0.3, col = ifelse(arvot >= 0, "#006475", "#C48903"), border = NA)
    abline(v = 0, lwd = 1)
    axis(2, at = y, labels = nimet[names(arvot)], las = 1, lwd = 0, cex.axis = 0.85,
         font = 1, col.axis = "black")
    text(arvot, y, paste0(ifelse(arvot > 0, " +", " "), fmt(arvot, 2), " "),
         adj = ifelse(arvot >= 0, 0, 1), cex = 0.8)
  }, res = 100)

  output$muutos_jako <- renderText({
    r <- tulos()
    e <- c(sum(r$nyt$kaytto["Suorat", ]) - sum(r$oletus$kaytto["Suorat", ]),
           sum(r$nyt$kaytto["Epasuorat", ]) - sum(r$oletus$kaytto["Epasuorat", ]))
    sprintf("Muutoksesta suoria %s ja epäsuoria %s M€ / v.", fmt(e[1], 2), fmt(e[2], 2))
  })

  taulukkodata <- reactive({
    r <- tulos()$nyt; o <- tulos()$oletus
    d <- data.frame(NIMET, r$rak["Suorat", ], r$rak["Epasuorat", ], r$kaytto["Suorat", ],
                    r$kaytto["Epasuorat", ], colSums(r$kaytto) - colSums(o$kaytto), row.names = NULL)
    d <- rbind(d, setNames(data.frame("Yhteensä", t(colSums(d[, -1]))), names(d)))
    names(d) <- SARAKKEET
    d
  })

  output$taulukko <- renderUI({
    d <- taulukkodata()
    tags$table(class = "table table-sm mb-0",
      tags$thead(tags$tr(lapply(names(d), tags$th))),
      tags$tbody(lapply(seq_len(nrow(d)), function(i) {
        tags$tr(class = if (i == nrow(d)) "summa",
          tags$td(d[i, 1]),
          lapply(2:5, function(j) tags$td(fmt(d[i, j]))),
          tags$td(class = if (d[i, 6] > 0.005) "pos" else if (d[i, 6] < -0.005) "neg",
                  if (abs(d[i, 6]) < 0.005) "–" else paste0(if (d[i, 6] > 0) "+" else "", fmt(d[i, 6], 2))))
      })))
  })

  output$lataa <- downloadHandler(
    filename = function() sprintf("datakeskus_verotulot_%s_mrd.csv", format(input$inv)),
    content = function(file) write.csv2(taulukkodata(), file, row.names = FALSE, fileEncoding = "UTF-8")
  )
}

shinyApp(ui, server)
