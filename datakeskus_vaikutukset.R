#!/usr/bin/env Rscript
# =============================================================================
# Datakeskusinvestoinnin vaikutukset Suomen BKT:hen, työllisyyteen ja
# julkiseen talouteen
#
# Laskelma perustuu muistioon "Datakeskusten vaikutus Suomen talouteen"
# (päivitetty 9/2026, tiedosto lahteet/Datakeskusten_vaikutus_Suomen_talouteen.docx).
# Muistion luvut on esitetty pääosin Rambollin/FDCA:n
# 12 mrd. euron investointikokonaisuudelle, joten ne skaalataan tässä
# lineaarisesti käyttäjän antamaan investoinnin suuruuteen.
#
# BKT lasketaan menetelmän mukaan: BKT = C + I + G + (X - M).
# Jokainen euro lasketaan vain kerran (ks. muistion "korjattu kaavio"):
#   - Investointi (I) kasvattaa BKT:tä vain kotimaisen arvonlisän osalta,
#     koska IT-laitteet ym. tuodaan ulkomailta (tuonti M kumoaa ne).
#   - Käyttövaiheessa datakeskus myy palvelunsa ulkomaiselle emoyhtiölle
#     (siirtohinnoittelu: kulut + voittolisä) -> palveluvienti X.
#   - Palkoista syntyvä kulutus (C) sisältää epäsuorat ja indusoidut
#     vaikutukset, eikä kerrointa lisätä erikseen päälle.
#   - Verotulot ovat julkisen talouden tuloja, eivät julkista kulutusta (G),
#     joten G = 0.
#
# Käyttö:
#   Rscript datakeskus_vaikutukset.R          # kysyy investoinnin suuruuden
#   Rscript datakeskus_vaikutukset.R 12       # investointi 12 mrd. €
#   Rscript datakeskus_vaikutukset.R 12 5     # investointi 12 mrd. €, rakennusaika 5 v
#   tai RStudiossa: source("datakeskus_vaikutukset.R")
#
# Kaikki rahamäärät miljoonina euroina (M€), ellei toisin mainita.
# Parametrit annetaan muodossa c(alhainen, keskimmäinen, korkea).
# =============================================================================

SKENAARIOT <- c("Alhainen", "Keskimmäinen", "Korkea")

# Rambollin/FDCA:n laskelman investointikokonaisuus, johon muistion luvut
# suhteutetaan (mrd. €)
PERUSINVESTOINTI_MRD <- 12

# Tallennetaanko tulokset CSV-tiedostoon työhakemistoon
TALLENNA_CSV <- FALSE

# -----------------------------------------------------------------------------
# PARAMETRIT
# [M] = muistiosta, [O] = laskelman oma oletus (ei muistiossa)
# -----------------------------------------------------------------------------
P <- list(

  # --- Rakennusvaihe: pääomarakenne ja tuonti --------------------------------
  # Kotimaisen toimitusketjun laskutus osuutena investoinnista [M]
  # (keskiarvo 2 500 M€ / 12 000 M€; vaihteluväli investointierien taulukosta:
  #  maanrakennus 10-15 % pääosin kotimaista, talotekniikasta vain asennus)
  kotimainen_osuus      = c(0.12, 2500 / 12000, 0.23),
  # Kotimaisten urakoiden tuontisisältö (materiaalit, komponentit) [O]
  kotim_tuontisisalto   = c(0.25, 0.20, 0.15),
  # Oletusrakennusaika vuosina [O] (Googlen oma 13 mrd. euron ohjelma
  # 2027-2028 on kaksivuotinen; käytetään samaa oletusta yleisesti)
  rakennusvuodet        = 2,

  # --- Rakennusvaihe: työllisyys ja kulutus ---------------------------------
  # Työllisyys n. 1 230 htv / mrd. € - johdettu Googlen oman 9/2026 ilmoituksen
  # mukaan koko 13 mrd. euron Suomi-ohjelmasta (n. 16 000 rakennustyöpaikkaa).
  # Huomattavasti matalampi kuin koko rakennusalan toimialakeskiarvo
  # (Tilastokeskus 14yn/14yq: n. 4 230 htv/mrd. €, 2022), koska valtaosa
  # (65-75 %) datakeskusinvestoinnista on tuotua IT-/palvelininfraa, joka ei
  # juuri työllistä paikallista rakennustyövoimaa - toisin kuin esim.
  # prosessiteollisuuden tehdashankkeet. Yhtiön oma projektioluku, ei
  # auditoitu lopputulos. [O, Google 9/2026]
  rak_htv_per_mrd       = c(1231, 1231, 1231),
  # Keskipalkka rakennusvaiheessa, € / htv. Aiempi 45 000 €:n luku oli
  # paaasiakirjan kirjoittajan oma, dokumentoimaton arvaus - ei Rambollin
  # ilmoittama eika Tilastokeskukseen pohjautuva. Korvattu Tilastokeskuksen
  # Palkkarakenne 2024:n rakennusalan (TOL F) mediaaniansiolla (3 764 e/kk,
  # noin 45 170 e/v), korotettuna rakennusalan tyoehtosopimuksen 2025-2028
  # yleiskorotuksilla (+2,5 % 9/2025, +2,9 % 6/2026, +2,4 % 6/2027, lisaksi
  # oma yleistys +2,5 % vuodelle 2028, koska sopimus ei yla kata sita)
  # vuosien 2027-2028 keskitasolle, pyoristettyna tasalukuun. [O, Tilastokeskus
  # + TES-korotukset]
  rak_keskipalkka       = c(50000, 50000, 50000),
  # Suomessa asuvien työntekijöiden osuus [M, Hukkanen & Syväkuru]
  suomalaisten_osuus    = c(0.50, 0.60, 0.70),
  # Ulkomailla asuvan (ei-Suomessa-asuvan) rakennustyöntekijän Suomeen
  # kohdistuvan kulutuksen (majoitus, ruoka, paikalliset palvelut) suhde
  # Suomessa asuvan työntekijän kulutukseen samasta palkkaeurosta - loppu
  # palkasta oletetaan säästettävän/lähetettävän kotimaahan. 0 = ei
  # kulutusta Suomessa (aiempi oletus), 1 = kuluttaa yhtä paljon kuin
  # Suomessa asuva. [O]
  ulkom_kulutussuhde    = c(0.50, 0.50, 0.50),
  # Osuus palkoista, joka päätyy kulutukseen verojen jälkeen [M]
  kulutusosuus          = c(0.60, 0.625, 0.65),
  # Yksityisen kulutuksen tuontisisältö [O]
  kulutus_tuontisisalto = c(0.30, 0.30, 0.30),

  # --- Rakennusvaihe: verotulot (M€ per 12 mrd. €) --------------------------
  # Urakoitsijoiden/toimittajien yhteisövero: kotimaisen toimitusketjun
  # laskutus (2 500 M€) x liikevoittomarginaali x yhteisoveroaste (18 %,
  # voimassa verovuodesta 2027 alkaen - laki hyvaksytty eduskunnassa
  # 6.11.2026, alensi 20 %:sta). Liikevoittomarginaali 5-10 % on alkuperaisen
  # muistion oma oletus (lahteet/Datakeskusten_vaikutus_Suomen_talouteen.docx) -
  # aiemmin tahan oli virheellisesti kirjattu 5-12 %, jolle ei ollut lahdetta.
  # Keskimmainen skenaario = marginaalin aritmeettinen keskiarvo 7,5 % (oma,
  # lapinakyva oletus; muistio ei anna erikseen keskiarvolukua). [M, korjattu
  # 5-10 %:iin + 18 %:iin paivitetty]
  #   125 = 2500*0,05; 187,5 = 2500*0,075; 250 = 2500*0,10 (liikevoitto M€)
  #   22,5 = 125*0,18; 33,75 = 187,5*0,18; 45 = 250*0,18 (yhteisovero M€)
  rak_yhteisovero_12    = c(22.5, 33.75, 45),    # urakoitsijat, toimittajat
  rak_alv_12            = c(20, 33, 45),    # nettona, työntekijöiden kulutus [M]
  # Tulovero koko rakennusvaiheen tyollisyydesta - suorat JA aliurakoitsija-
  # ketjun epasuorat tyontekijat (n. 14 772 htv per 12 mrd. e, 1231 htv/mrd. e
  # x 12, Googlen omasta ilmoituksesta), ei enaa vain suorista (n. 6 714,5
  # htv, 1/2,2 Deloitte-suhteella): aliurakoitsijaketjun tyontekijat ovat
  # todennakoisesti my os Suomessa verovelvollisia, joten my os heidan
  # tulonsa on perusteltua laskea tuloverokertymaan mukaan. Keskipalkka
  # 50 000 e (sama oletus kaikille, myos epasuorille - yksinkertaistava
  # oletus, ks. rak_keskipalkka). KORJATTU: aiempi kasin laskettu kaava
  # (91,8 % brutosta - 750 e -> valtion asteikko + 7,57 % kunnallisvero =
  # 12 160,53 e/tyontekija) ei sisaltanyt tyotulovahennysta (kollegan
  # kommentti), mika yliarvioi veron n. 23 %. Korvattu Vero.fi:n julkaiseman
  # 2026 ennakonpidatystaulukon efektiivisella verolla 50 000 e:n vuosipalkalle:
  # 9 362 e/tyontekija (18,724 %, sisaltaa tyotulovahennyksen + kaikki muut
  # vahennykset). VAILINAINEN ARVIO - odottaa tarkempaa efektiivista
  # veroprosenttia kollegoilta; valtio/kunta-jako sailytetty vanhassa
  # suhteessa (70,15 %/29,85 %) kunnes tarkempi jako saadaan.
  # [O, uudelleenlaskettu, tyotulovahennys-korjaus]
  rak_tulovero_12       = c(69.15, 82.98, 96.81), # valtio + kunnat [O]
  rak_tulovero_valtio   = c(0.7015, 0.7015, 0.7015), # valtion osuus tuloverosta [O]
  # Rakennusaikainen kiinteistövero = osuus käyttövaiheen vuosiverosta [M]
  rak_kiinteistovero_os = 0.5,

  # --- Käyttövaihe: työllisyys ----------------------------------------------
  # Suorat työntekijät (henkilöstö ja ylläpito) per 12 mrd. €. PÄIVITETTY
  # käyttäjän omalla oletuksella: 33 mrd. €:n keskim. skenaarion suora
  # työllisyys asetettu 2 000 htv:hen (aiempi 2 750, Googlen Haminan
  # datakeskuksen työllisyyteen perustunut n. 400-500 henkilöä / 4,5 mrd. €
  # -arvio). Kaikki kolme skenaariota skaalattu samalla kertoimella
  # 2000/2750 = 8/11 ≈ 0,7273, jotta skenaarioiden keskinäinen suhde (1:2:3)
  # säilyy. [O, käyttäjän päivittämä oletus]
  kaytto_suorat_12      = c(500, 1000, 1500) * (2000 / 2750),
  # Kokonaistyöllisyys (suora + epäsuora) htv / mrd. € / vuosi. Epäsuora
  # osuus = suora x 1,2 (Googlen oman Deloitte-selvityksen rakennusvaiheen
  # suhdeluku 2024 Hamina-laajennuksesta: 1 900 suoraa / 1 650 epäsuoraa +
  # 640 indusoitua ≈ 1,2x suorasta). Skaalattu samalla 2000/2750-kertoimella
  # kuin kaytto_suorat_12, jotta 2,2x-suhde (suora:kokonais) säilyy ennallaan.
  # [O, uudelleenarvioitu + käyttäjän päivittämä oletus]
  kaytto_htv_per_mrd    = c(500, 1000, 1500) * (2000 / 2750) / 12 * 2.2,
  # Henkilöstö- ja ylläpitokulu, € / htv (1 000 htv = 100 M€) [M]
  henkilostokulu_htv    = c(100000, 100000, 100000),
  # Palkkasummat käyttövaiheessa, M€ / v per 12 mrd. €. KORJATTU: aiempi
  # c(72,84,96) oli peritty muistion Ramboll/FDCA-taulukosta ("Käyttö,
  # suorat: yli 1200 henkeä (2030), ~72-96 milj. €"), joka käyttää ERI
  # henkilöstöoletusta kuin mallin oma kaytto_suorat_12 (500/1000/1500) -
  # jaettuna mallin omalla henkilöstöluvulla implisiittinen palkka olisi
  # ollut epäjohdonmukainen (144/84/64 t€, laskeva skenaarion kasvaessa).
  # Korvattu muistion TOISELLA, samaa henkilöstölukua käyttävällä
  # taulukolla ("Tulovero, Käyttövaihe": 500x60 t€/1000x70 t€/1500x80 t€),
  # joka on jo mallin kaytto_suorat_12:n ja kaytto_tulovero_12:n lähde.
  # 30 = 500x60 000; 70 = 1000x70 000; 120 = 1500x80 000 [M, korjattu
  # kaytto_suorat_12:n kanssa johdonmukaiseksi]. Skaalattu kertoimella
  # 2000/2750, jotta per-työntekijä-palkkaoletus (60/70/80 t€) säilyy
  # muuttumattomana kaytto_suorat_12:n pienennyttyä. [O, käyttäjän
  # päivittämä oletus]
  kaytto_palkat_suorat_12   = c(30, 70, 120) * (2000 / 2750),
  # Epäsuora palkkasumma = suora x 1,2 (sama Deloitte-pohjainen kerroin kuin
  # yllä, ks. kaytto_htv_per_mrd). [O, uudelleenarvioitu]
  kaytto_palkat_epasuor_12  = c(30, 70, 120) * (2000 / 2750) * 1.2,

  # --- Käyttövaihe: sähkö ja liiketoiminta ----------------------------------
  # Sähköteho MW / mrd. € koko investoinnista (IT-laitteet mukaan lukien).
  # VTT:n Datakeskusteollisuudelle tekemän selvityksen (julk. 28.10.2026)
  # mukaan 100 MW:n datakeskus vaatii 1-1,2 mrd. €:n investoinnin, mutta
  # ILMAN IT-laitteita (pelkka rakennus- ja infrainvestointi). Koska
  # IT-/palvelininfrastruktuuri on noin 65-75 % koko investoinnista (ks.
  # Datakeskusinvestoinnin pääomarakenteesta -taulukko muissa selvityksissa),
  # rakentamisen osuus on vain 25-35 %. Tama antaa koko investoinnille
  # (IT mukaan lukien) suhdeluvuksi n. 1,1 mrd. € / 0,25-0,35 = 2,9-4,4
  # mrd. € per 100 MW eli n. 23-34 MW/mrd. €, pyoristettyna noin 30 MW/mrd. €.
  # Korvaa aiemman, liian korkean 100 MW/mrd. €:n luvun, joka sovelsi
  # VTT:n ILMAN-IT-luvun koko IT-laitteet sisaltavaan investointisummaan.
  # [O, VTT + Ramboll (IT-osuus)]
  mw_per_mrd            = c(30, 30, 30),
  # Käyttöaste [M]
  kayttoaste            = c(0.75, 0.85, 0.90),
  # Sähköenergia + kantaverkon siirtomaksu, € / MWh [M]
  sahkon_hinta          = c(50, 60, 70),
  # Siirtohinnoittelun voittolisä kuluista. Muistio: "tyypillisesti 5-8 %
  # lisäkate kuluista" [M] - aiempi c(0.06,0.07,0.08) kaventi alarajan
  # 5 %:sta 6 %:iin ilman perustetta (sama virhekuvio kuin muissakin
  # korjatuissa parametreissa). KORJATTU: OECD:n siirtohinnoitteluohjeiden
  # (BEPS 8-10, luku VII) "matalan lisäarvon konsernipalvelujen" yksinker-
  # taistettu menettely hyvaksyy 5 %:n kate-%:n ilman eri vertailuanalyysia
  # - tama on nimetty, yleisesti kaytetty turvasatama-arvo eika vain
  # haarukan alapaa, joten Alhainen JA Keskim. asetettu molemmat 5 %:iin
  # (skenaariot silti eroavat toisistaan muiden kayttovaiheen parametrien
  # - sahkon hinta, kayttoaste, suorat htv - kautta). Korkea (8 %) sailytetty
  # muistion omana ylarajana laajemmalle, turvasataman ulkopuoliselle
  # kaytannolle. [O, uudelleenarvioitu OECD-lahteen perusteella]
  voittolisa            = c(0.05, 0.05, 0.08),
  # Tuontisähkön osuus kulutetusta sähköstä [O]
  tuontisahko_osuus     = c(0.15, 0.10, 0.05),

  # --- Käyttövaihe: verotulot -----------------------------------------------
  # Yhteisoveroaste 18 % verovuodesta 2027 alkaen (aiempi 20 %),
  # eduskunnan 6.11.2026 hyvaksyma laki. [M, paivitetty]
  yhteisoveroaste       = 0.18,
  yhteisovero_kunnat    = 1 / 3,               # kuntien jako-osuus [M]
  kaytto_alv_12         = c(3, 7, 11),         # M€ / v per 12 mrd. [M]
  # Tulovero koko kayttovaiheen tyollisyydesta - suorat JA epasuorat/
  # aliurakoitsijaketjun tyontekijat (2,2x suorien maara, sama Deloitte-
  # suhde kuin tyollisyydessa). Alkuperainen muistion luku (8,0/20,1/36,5,
  # vain suorat) kerrottu 2,2:lla samalla per-tyontekija-tuloverooletuksella.
  # EI VIELA KORJATTU tyotulovahennys-puutteelle (ks. rak_tulovero_12:n
  # kommentti) - tama perustuu muistion 60/70/80 t€:n palkkaskenaarioihin,
  # eika 50 000 e:n efektiivinen veroprosentti (9 362 e) ole suoraan
  # sovellettavissa eri palkkatasolle. Todennakoisesti samansuuntaisesti
  # yliarvioitu kunnes vastaava efektiivinen veroprosentti saadaan myos
  # tälle palkkahaarukalle. [M, laajennettu O]. Skaalattu kertoimella
  # 2000/2750 kaytto_suorat_12:n pienennyksen mukana, jotta per-työntekijä-
  # veroaste säilyy muuttumattomana. [O, käyttäjän päivittämä oletus]
  kaytto_tulovero_12    = c(17.6, 44.22, 80.3) * (2000 / 2750), # suorat + epäsuorat [M/O]
  kaytto_tulovero_valtio = c(5.9 / 8, 15.3 / 20.1, 28.2 / 36.5), # [M]
  # Kiinteistöjen verotusarvo per 12 mrd. € (M€) ja veroprosentti [M]
  verotusarvo_12        = c(1500, 1750, 2000),
  kiinteistoveropros    = c(0.012, 0.0125, 0.013),
  # Sähkövero huoltovarmuusmaksu mukaan lukien, € / MWh (1.7.2026 alkaen) [M]
  sahkovero             = c(22.66, 22.66, 22.66),

  # --- Vertailutasot --------------------------------------------------------
  bkt_taso              = 280000,   # Suomen nimellinen BKT, M€ [O]
  tyolliset             = 2600000,  # Työllisten määrä [O]
  kayttovuodet          = 10        # Kumulatiivisen tarkastelun käyttövuodet [O]
)

# -----------------------------------------------------------------------------
# APUFUNKTIOT
# -----------------------------------------------------------------------------
fmt <- function(x, des = 0) {
  formatC(x, format = "f", digits = des, big.mark = " ", decimal.mark = ",")
}

STDIN <- NULL
lue_rivi <- function(kehote) {
  if (interactive()) {
    readline(kehote)
  } else {
    cat(kehote)
    if (is.null(STDIN)) STDIN <<- file("stdin", open = "r")
    rivi <- readLines(STDIN, n = 1, warn = FALSE)
    if (length(rivi) == 0) "" else rivi
  }
}

jasenna_luku <- function(teksti) {
  teksti <- gsub("[[:space:]]", "", teksti)
  teksti <- sub(",", ".", teksti, fixed = TRUE)
  suppressWarnings(as.numeric(teksti))
}

kysy_investointi <- function() {
  repeat {
    vastaus <- lue_rivi("Anna datakeskusinvestoinnin suuruus (mrd. €, esim. 1,5): ")
    arvo <- jasenna_luku(vastaus)
    if (!is.na(arvo) && arvo > 0) return(arvo)
    if (!interactive() && vastaus == "") stop("Investoinnin suuruutta ei annettu.")
    cat("Virheellinen arvo. Anna positiivinen luku miljardeina euroina.\n")
  }
}

kysy_rakennusaika <- function(oletus) {
  vastaus <- lue_rivi(sprintf("Anna rakennusaika vuosina [oletus %d]: ", oletus))
  arvo <- jasenna_luku(vastaus)
  if (is.na(arvo) || arvo < 1) oletus else round(arvo)
}

# -----------------------------------------------------------------------------
# LASKENTA
# inv = investointi mrd. €, s = skenaarion indeksi (1-3)
# -----------------------------------------------------------------------------
laske <- function(inv, s, p = P) {
  k <- inv / PERUSINVESTOINTI_MRD   # skaalauskerroin muistion 12 mrd. lukuihin
  v <- p$rakennusvuodet

  # --- Rakennusvaihe (koko rakennusajalta) ---------------------------------
  I       <- inv * 1000
  kotim   <- I * p$kotimainen_osuus[s]
  M_inv   <- (I - kotim) + kotim * p$kotim_tuontisisalto[s]

  rak_htv      <- inv * p$rak_htv_per_mrd[s]
  rak_palkat   <- rak_htv * p$rak_keskipalkka[s] / 1e6
  # Palkkapainotettu "kotimaiseksi laskettava" kulutusosuus: Suomessa asuvat
  # kuluttavat täysimääräisesti, ulkomailla asuvat ulkom_kulutussuhde-osuuden
  # verran siitä. suomalaisten_osuus = 1 tai ulkom_kulutussuhde = 1 palauttaa
  # saman tuloksen kuin ennen tätä yleistystä.
  kotim_palkkaosuus <- p$suomalaisten_osuus[s] +
    (1 - p$suomalaisten_osuus[s]) * p$ulkom_kulutussuhde[s]
  C_rak        <- rak_palkat * p$kulutusosuus[s] * kotim_palkkaosuus
  M_C_rak      <- C_rak * p$kulutus_tuontisisalto[s]
  bkt_rak      <- I + C_rak - M_inv - M_C_rak

  # --- Käyttövaihe (vuodessa) ------------------------------------------------
  mw           <- inv * p$mw_per_mrd[s]
  sahko_mwh    <- mw * p$kayttoaste[s] * 8760
  sahkokulut   <- sahko_mwh * p$sahkon_hinta[s] / 1e6
  suorat_htv   <- k * p$kaytto_suorat_12[s]
  henkilosto   <- suorat_htv * p$henkilostokulu_htv[s] / 1e6
  opex         <- sahkokulut + henkilosto
  X            <- opex * (1 + p$voittolisa[s])       # palveluvienti emoyhtiölle
  M_sahko      <- sahkokulut * p$tuontisahko_osuus[s]
  palkat_k     <- k * (p$kaytto_palkat_suorat_12[s] + p$kaytto_palkat_epasuor_12[s])
  C_kaytto     <- palkat_k * p$kulutusosuus[s]
  M_C_kaytto   <- C_kaytto * p$kulutus_tuontisisalto[s]
  bkt_kaytto   <- X + C_kaytto - M_sahko - M_C_kaytto
  kaytto_htv   <- inv * p$kaytto_htv_per_mrd[s]

  # --- Julkinen talous -------------------------------------------------------
  kiinteistovero_v <- k * p$verotusarvo_12[s] * p$kiinteistoveropros[s]

  vero_rak <- c(
    Yhteisovero    = k * p$rak_yhteisovero_12[s],
    ALV_netto      = k * p$rak_alv_12[s],
    Tulovero       = k * p$rak_tulovero_12[s],
    Kiinteistovero = kiinteistovero_v * p$rak_kiinteistovero_os * v,
    Sahkovero      = 0
  )
  vero_kaytto <- c(
    Yhteisovero    = opex * p$voittolisa[s] * p$yhteisoveroaste,
    ALV_netto      = k * p$kaytto_alv_12[s],
    Tulovero       = k * p$kaytto_tulovero_12[s],
    Kiinteistovero = kiinteistovero_v,
    Sahkovero      = sahko_mwh * p$sahkovero[s] / 1e6
  )

  # Jako valtion ja kuntien kesken
  kunnat_rak <- vero_rak["Yhteisovero"] * p$yhteisovero_kunnat +
    vero_rak["Tulovero"] * (1 - p$rak_tulovero_valtio[s]) +
    vero_rak["Kiinteistovero"]
  kunnat_kaytto <- vero_kaytto["Yhteisovero"] * p$yhteisovero_kunnat +
    vero_kaytto["Tulovero"] * (1 - p$kaytto_tulovero_valtio[s]) +
    vero_kaytto["Kiinteistovero"]

  list(
    I = I, M_inv = M_inv, C_rak = C_rak, M_C_rak = M_C_rak,
    bkt_rak = bkt_rak, bkt_rak_v = bkt_rak / v,
    rak_htv = rak_htv, rak_htv_v = rak_htv / v,
    rak_htv_suomi = rak_htv * p$suomalaisten_osuus[s],
    mw = mw, sahko_twh = sahko_mwh / 1e6, opex = opex, X = X,
    M_sahko = M_sahko, C_kaytto = C_kaytto, M_C_kaytto = M_C_kaytto,
    bkt_kaytto = bkt_kaytto, kaytto_htv = kaytto_htv, suorat_htv = suorat_htv,
    vero_rak = vero_rak, vero_kaytto = vero_kaytto,
    kunnat_rak = unname(kunnat_rak), kunnat_kaytto = unname(kunnat_kaytto)
  )
}

# -----------------------------------------------------------------------------
# TULOSTUS
# -----------------------------------------------------------------------------
tulosta_taulukko <- function(otsikko, rivit) {
  # Tasaus merkkien (ei tavujen) mukaan, jotta ä, ö ja € eivät siirrä sarakkeita
  vasen  <- function(x, w) paste0(x, strrep(" ", pmax(0, w - nchar(x))))
  oikea  <- function(x, w = 14) paste0(strrep(" ", pmax(0, w - nchar(x))), x)
  cat("\n", otsikko, "\n", strrep("-", nchar(otsikko)), "\n", sep = "")
  leveys <- max(nchar(names(rivit)))
  cat(vasen("", leveys), oikea(SKENAARIOT), "\n")
  for (nimi in names(rivit)) {
    cat(vasen(nimi, leveys), oikea(rivit[[nimi]]), "\n")
  }
}

# Muodostaa tulostaulukot (muotoillut merkkijonot) kolmelle skenaariolle.
# Palauttaa listan: t = laske()-tulokset, taulukot = list(otsikko, rivit).
tulostaulukot <- function(inv, p = P) {
  t <- lapply(1:3, function(s) laske(inv, s, p))
  g <- function(f, des = 0) sapply(t, function(x) fmt(f(x), des))
  pros <- function(f, taso, des = 2) sapply(t, function(x) paste0(fmt(100 * f(x) / taso, des), " %"))
  ky <- p$kayttovuodet

  verorivit <- function(kentta, kunnat) {
    nimet <- c(Yhteisovero = "Yhteisövero", ALV_netto = "ALV (netto)",
               Tulovero = "Tulovero", Kiinteistovero = "Kiinteistövero",
               Sahkovero = "Sähkövero")
    r <- lapply(names(nimet), function(n) g(function(x) x[[kentta]][n], 1))
    names(r) <- nimet
    r[["Yhteensä"]] <- g(function(x) sum(x[[kentta]]), 1)
    r[["  josta valtio"]] <- g(function(x) sum(x[[kentta]]) - x[[kunnat]], 1)
    r[["  josta kunnat"]] <- g(function(x) x[[kunnat]], 1)
    r
  }

  taulukot <- list(
    list(otsikko = "1. BKT-VAIKUTUS, RAKENNUSVAIHE (M€, koko rakennusaika)", rivit = list(
      "Investoinnit (I)"                = g(function(x) x$I),
      "Tuonti: laitteet ja materiaalit (-M)" = g(function(x) -x$M_inv),
      "Yksityinen kulutus (C)"          = g(function(x) x$C_rak),
      "Kulutuksen tuontisisältö (-M)"   = g(function(x) -x$M_C_rak),
      "BKT-vaikutus yhteensä"           = g(function(x) x$bkt_rak),
      "BKT-vaikutus / vuosi"            = g(function(x) x$bkt_rak_v),
      "  % BKT:sta / vuosi"             = pros(function(x) x$bkt_rak_v, p$bkt_taso, 3),
      "BKT-vaikutus / investoitu €"     = g(function(x) x$bkt_rak / x$I, 2)
    )),
    list(otsikko = "2. BKT-VAIKUTUS, KÄYTTÖVAIHE (M€ / vuosi)", rivit = list(
      "Palveluvienti emoyhtiölle (X)"   = g(function(x) x$X),
      "  josta toimintakulut"           = g(function(x) x$opex),
      "Tuontisähkö (-M)"                = g(function(x) -x$M_sahko),
      "Yksityinen kulutus (C)"          = g(function(x) x$C_kaytto),
      "Kulutuksen tuontisisältö (-M)"   = g(function(x) -x$M_C_kaytto),
      "BKT-vaikutus / vuosi"            = g(function(x) x$bkt_kaytto),
      "  % BKT:sta"                     = pros(function(x) x$bkt_kaytto, p$bkt_taso, 3)
    )),
    list(otsikko = "3. TYÖLLISYYS (henkilötyövuotta, suora + epäsuora)", rivit = list(
      "Rakennusvaihe yhteensä"          = g(function(x) x$rak_htv),
      "  josta Suomessa asuvat"         = g(function(x) x$rak_htv_suomi),
      "Rakennusvaihe / vuosi"           = g(function(x) x$rak_htv_v),
      "  % työllisistä / vuosi"         = pros(function(x) x$rak_htv_v, p$tyolliset, 3),
      "Käyttövaihe / vuosi"             = g(function(x) x$kaytto_htv),
      "  josta suorat"                  = g(function(x) x$suorat_htv),
      "  % työllisistä"                 = pros(function(x) x$kaytto_htv, p$tyolliset, 3)
    )),
    list(otsikko = "4. JULKISEN TALOUDEN TULOT, RAKENNUSVAIHE (M€, koko rakennusaika)",
         rivit = verorivit("vero_rak", "kunnat_rak")),
    list(otsikko = "5. JULKISEN TALOUDEN TULOT, KÄYTTÖVAIHE (M€ / vuosi)",
         rivit = verorivit("vero_kaytto", "kunnat_kaytto")),
    list(otsikko = sprintf("6. KUMULATIIVISET VEROTULOT (rakennus + %d käyttövuotta, M€)", ky), rivit = list(
      "Verotulot yhteensä"              = g(function(x) sum(x$vero_rak) + ky * sum(x$vero_kaytto)),
      "  % investoinnista"              = pros(function(x) sum(x$vero_rak) + ky * sum(x$vero_kaytto), inv * 1000, 1),
      "  josta sähkövero"               = g(function(x) ky * x$vero_kaytto["Sahkovero"])
    ))
  )
  list(t = t, taulukot = taulukot)
}

aja_laskelma <- function(inv, rakennusvuodet = P$rakennusvuodet, p = P) {
  p$rakennusvuodet <- rakennusvuodet
  tt <- tulostaulukot(inv, p)
  t <- tt$t
  ky <- p$kayttovuodet

  cat("\n=====================================================================\n")
  cat(sprintf(" DATAKESKUSINVESTOINTI %s MRD. € - VAIKUTUKSET SUOMEN TALOUTEEN\n", fmt(inv, 2)))
  cat("=====================================================================\n")
  cat(sprintf("Rakennusaika %d v, kumulatiivinen tarkastelu %d käyttövuotta.\n",
              p$rakennusvuodet, ky))
  cat(sprintf("Sähköteho %s MW, sähkönkulutus %s TWh/v (keskimmäinen skenaario).\n",
              fmt(t[[2]]$mw), fmt(t[[2]]$sahko_twh, 2)))

  for (tb in tt$taulukot) tulosta_taulukko(tb$otsikko, tb$rivit)

  cat("\nHUOMIOITA\n---------\n")
  cat("- Sähkövero on käyttövaiheen suurin yksittäinen verotulo alhaisessa ja\n")
  cat("  keskimmäisessä skenaariossa (n. 35-57 % kaikista käyttövaiheen\n")
  cat("  verotuloista), mutta korkeassa skenaariossa tulovero (koko\n")
  cat("  työllisyyspohjalta) nousee sitä suuremmaksi. Jos datakeskukset\n")
  cat("  verotetaan alemmassa sähköveroluokassa, muuta parametria P$sahkovero.\n")
  cat("- ALV-palautukset (brutto n. 75 M€ / mrd. €) eivät ole valtion tappio, sillä ne\n")
  cat("  palauttavat jo tilitetyn veron; laskelmassa käytetään netto-ALV:tä.\n")
  cat("- Kantaverkon vahvistuskustannuksia (Fingrid) ja sähkön hintavaikutusta\n")
  cat("  kotitalouksien kulutukseen ei ole kvantifioitu.\n")
  cat("- Laitteiston uusimisinvestoinnit (3-5 v sykli) ovat lähes kokonaan tuontia,\n")
  cat("  eikä niitä ole otettu BKT-vaikutukseen mukaan.\n")
  cat("- Muistion 12 mrd. € luvut skaalataan lineaarisesti; pienissä hankkeissa\n")
  cat("  mittakaavaedut ja kiinteät kustannukset voivat muuttaa suhdelukuja.\n")

  if (TALLENNA_CSV) {
    tulokset <- data.frame(
      skenaario = SKENAARIOT,
      investointi_mrd = inv,
      bkt_rakennus_yht = sapply(t, `[[`, "bkt_rak"),
      bkt_rakennus_v = sapply(t, `[[`, "bkt_rak_v"),
      bkt_kaytto_v = sapply(t, `[[`, "bkt_kaytto"),
      htv_rakennus_yht = sapply(t, `[[`, "rak_htv"),
      htv_kaytto_v = sapply(t, `[[`, "kaytto_htv"),
      verot_rakennus_yht = sapply(t, function(x) sum(x$vero_rak)),
      verot_kaytto_v = sapply(t, function(x) sum(x$vero_kaytto))
    )
    tiedosto <- "datakeskus_vaikutukset_tulokset.csv"
    write.csv2(tulokset, tiedosto, row.names = FALSE)
    cat(sprintf("\nTulokset tallennettu tiedostoon %s\n", tiedosto))
  }

  invisible(t)
}

# -----------------------------------------------------------------------------
# AJO (ohitetaan, kun tiedosto ladataan Shiny-sovellukseen:
# options(datakeskus.vain_funktiot = TRUE))
# -----------------------------------------------------------------------------
if (!isTRUE(getOption("datakeskus.vain_funktiot"))) {
argumentit <- commandArgs(trailingOnly = TRUE)
if (length(argumentit) >= 1) {
  investointi <- jasenna_luku(argumentit[1])
  if (is.na(investointi) || investointi <= 0) stop("Investoinnin on oltava positiivinen luku (mrd. €).")
  rakennusaika <- if (length(argumentit) >= 2) round(jasenna_luku(argumentit[2])) else P$rakennusvuodet
} else {
  investointi <- kysy_investointi()
  rakennusaika <- kysy_rakennusaika(P$rakennusvuodet)
}

tulokset <- aja_laskelma(investointi, rakennusaika)
}
