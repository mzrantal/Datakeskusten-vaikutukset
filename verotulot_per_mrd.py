# Julkisen talouden verotulot per 1 mrd. € datakeskusinvestointia (keskimmäinen skenaario)
# sekä verotulojen muutos, jos yksittäistä veroparametria muutetaan.
# Parametrit = datakeskus_vaikutukset.R:n P-lista (keskim.), inv = 1 mrd. €.
# Tulosteet: verotulot_per_mrd.png, verotulot_muutokset_per_mrd.png (+ _valk.png esikatselu), .csv
import csv
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import matplotlib.ticker
from matplotlib import font_manager

# ---- Parametrit (keskimmäinen skenaario) -------------------------------------------
inv = 1.0                       # mrd. €
k = inv / 12                    # skaalaus muistion 12 mrd. €:n peruslukuihin
rak_vuodet = 2
mw = inv * 30                   # MW / mrd. €
mwh = mw * 0.85 * 8760          # sähkönkulutus, MWh/v
sahkon_hinta = 60               # €/MWh
SUORAT_SKAALA = 2000 / 2750           # käyttövaiheen suora työllisyys 2 750 -> 2 000 htv / 33 mrd. €
henkilosto = k * 1000 * SUORAT_SKAALA * 100_000 / 1e6   # suorat htv × 100 t€, M€
opex = mwh * sahkon_hinta / 1e6 + henkilosto
voittolisa = 0.05
yhteisoveroaste = 0.18
verotusarvo = k * 1750          # M€
kv_pros = 0.0125
sahkovero = 22.66               # €/MWh (veroluokka I)

kv_v = verotusarvo * kv_pros
rak = {
    "Tulovero": k * 82.98,
    "Yhteisövero": k * 33.75,
    "Arvonlisävero (netto)": k * 33,
    "Kiinteistövero": kv_v * 0.5 * rak_vuodet,
    "Sähkövero": 0.0,
}
kaytto = {
    "Tulovero": k * 44.22 * SUORAT_SKAALA,
    "Yhteisövero": opex * voittolisa * yhteisoveroaste,
    "Arvonlisävero (netto)": k * 7,
    "Kiinteistövero": kv_v,
    "Sähkövero": mwh * sahkovero / 1e6,
}

# ---- Muutokset (käyttövaihe, M€/v per mrd. €, ero nykytilaan) ------------------------
poistot = 0.75 * 1000 / 5 + 0.25 * 1000 / 25   # IT-laitteet 5 v, rakennukset 25 v, M€/v
muutokset = [
    ("Kiinteistövero 1,25 % → 3,10 %\n(voimalaitosten yläraja)", verotusarvo * (0.031 - kv_pros)),
    ("Siirtohinnoittelu: poistot mukaan\nkustannuspohjaan¹", poistot * voittolisa * yhteisoveroaste),
    ("Kiinteistövero 1,25 % → 2,00 %\n(yleinen yläraja)", verotusarvo * (0.02 - kv_pros)),
    ("Sähkövero +10 %", mwh * sahkovero * 0.10 / 1e6),
    ("Siirtohinnoittelun voittolisä\n5 % → 8 %", opex * (0.08 - voittolisa) * yhteisoveroaste),
    ("Riski: paluu sähköveroluokkaan II\n(0,5 €/MWh)", mwh * (0.5 - sahkovero) / 1e6),
]

# ---- Tyyli (VM katsaus -profiili) ---------------------------------------------------
for f in ["/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
          "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"]:
    font_manager.fontManager.addfont(f)
plt.rcParams.update({"font.family": "Liberation Sans",  # Arialin metriikkayhteensopiva
                     "font.size": 13, "text.color": "black",
                     "axes.labelcolor": "black", "xtick.color": "black", "ytick.color": "black"})
PAL = ["#006475", "#C48903", "#0098E8", "#9DA8A6", "#1B396D"]
W, H, DPI = 977 / 100, 638 / 100, 100


def fi(x, d=1):
    return f"{x:.{d}f}".replace(".", ",").replace("-", "−")


def kehys(fig, title, subtitle, source):
    fig.text(0.02, 0.955, title, fontsize=17, fontweight="bold", va="top")
    fig.text(0.02, 0.895, subtitle, fontsize=13, va="top")
    fig.text(0.02, 0.025, source, fontsize=11, va="bottom")


def tallenna(fig, nimi):
    fig.savefig(f"{nimi}.png", dpi=DPI, transparent=True)
    fig.savefig(f"{nimi}_valk.png", dpi=DPI, facecolor="white")
    plt.close(fig)


lahde = "Lähde: VM:n laskelma (datakeskus_vaikutukset.R, keskimmäinen skenaario)"

# ---- Kuvio 1: verotulot vaiheittain, pinottu ----------------------------------------
lajit = list(rak)
fig, ax = plt.subplots(figsize=(W, H), dpi=DPI)
fig.subplots_adjust(left=0.08, right=0.98, top=0.80, bottom=0.22)
xlab = ["Rakennusvaihe\n(kertaluonteinen, yhteensä)", "Käyttövaihe\n(joka vuosi)"]
pohja = [0.0, 0.0]
for i, laji in enumerate(lajit):
    arvot = [rak[laji], kaytto[laji]]
    ax.bar(xlab, arvot, bottom=pohja, width=0.5, color=PAL[i], edgecolor="white",
           linewidth=1.2, label=laji)
    for j, v in enumerate(arvot):
        if v >= 0.9:
            ax.text(j, pohja[j] + v / 2, fi(v), ha="center", va="center",
                    color="white" if PAL[i] != "#9DA8A6" else "black", fontsize=12)
    pohja = [pohja[0] + arvot[0], pohja[1] + arvot[1]]
for j, s in enumerate(pohja):
    ax.text(j, s + 0.3, f"Yhteensä {fi(s)}", ha="center", va="bottom", fontweight="bold")
ax.set_ylim(0, 17)
ax.yaxis.grid(True, color="#F3F3F1", linewidth=0.5)
ax.set_axisbelow(True)
for sp in ["top", "right", "left"]:
    ax.spines[sp].set_visible(False)
ax.spines["bottom"].set_linewidth(0.5)
ax.tick_params(length=0)
ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.17), ncol=5, frameon=False, fontsize=12)
kehys(fig, "Julkisen talouden verotulot datakeskusinvestoinnista",
      "Milj. € jokaista investoitua miljardia euroa kohden", lahde)
tallenna(fig, "verotulot_per_mrd")

# ---- Kuvio 2: muutosvaihtoehdot ------------------------------------------------------
fig, ax = plt.subplots(figsize=(W, H), dpi=DPI)
fig.subplots_adjust(left=0.30, right=0.95, top=0.82, bottom=0.14)
labels = [m[0] for m in muutokset][::-1]
vals = [m[1] for m in muutokset][::-1]
cols = [PAL[1] if v < 0 else PAL[0] for v in vals]
ax.barh(labels, vals, color=cols, height=0.6)
for y, v in enumerate(vals):
    ax.text(v + (0.08 if v >= 0 else -0.08), y, ("+" if v > 0 else "") + fi(v, 2),
            va="center", ha="left" if v >= 0 else "right", fontsize=12)
ax.axvline(0, color="black", linewidth=0.8)
ax.set_xlim(-6.2, 3.6)
ax.xaxis.grid(True, color="#F3F3F1", linewidth=0.5)
ax.set_axisbelow(True)
for sp in ["top", "right", "left", "bottom"]:
    ax.spines[sp].set_visible(False)
ax.tick_params(length=0, labelsize=12)
kehys(fig, "Verotulojen muutos käyttövaiheessa, jos veroperustetta muutetaan",
      f"Milj. € vuodessa per investoitu mrd. €, ero nykytilaan "
      f"(käyttövaiheen verotulot nyt {fi(sum(kaytto.values()))} milj. €/v)",
      "¹ Havainnollistava: IT-laitteiden (75 %) poistot 5 v, rakennusten 25 v; malli laskee voittolisän "
      "vain sähkö- ja henkilöstökuluille.\n" + lahde)
tallenna(fig, "verotulot_muutokset_per_mrd")

# ---- Kuviot 2a/2b: muutokset eroteltuna suoriin ja epäsuoriin ----------------------
# Suorien osuus tuloverosta: käyttövaiheessa palkkasumman suhteessa (suorat 84, muut 100,8
# M€ / 12 mrd. €), rakennusvaiheessa 1/2,2 (Deloitte: epäsuora+indusoitu = 1,2 × suora).
# ALV syntyy kokonaan palkkojen kulutuksesta -> luetaan epäsuoraksi/kerrannaisvaikutukseksi.
os_suora_k = 1 / 2.2  # suorien palkkojen osuus (70 vs 84 M€ × skaala)
tv_suora_k = kaytto["Tulovero"] * os_suora_k
tv_epas_k = kaytto["Tulovero"] - tv_suora_k
alv_epas_tyontek = kaytto["Arvonlisävero (netto)"] * (1 - os_suora_k)  # epäsuorien työntekijöiden kulutus
suora_k = kaytto["Sähkövero"] + kaytto["Kiinteistövero"] + kaytto["Yhteisövero"] + tv_suora_k
epas_k = tv_epas_k + kaytto["Arvonlisävero (netto)"]

muutokset_epas = [
    ("Paikalliset huolto- ja palvelu-\nhankinnat: kerroin 1,2 → 1,5", (tv_epas_k + alv_epas_tyontek) * (1.5 / 1.2 - 1)),
    ("Riski: tulovero korjataan\ntyötulovähennyksellä (−23 %)²", -tv_epas_k * 0.23),
    ("Riski: puolet epäsuorista työn-\ntekijöistä siirtyy muista töistä³", -(tv_epas_k + alv_epas_tyontek) * 0.5),
]


def muutoskuva(rivit, nimi, title, subtitle, alaviite, xlim):
    fig, ax = plt.subplots(figsize=(W, H), dpi=DPI)
    fig.subplots_adjust(left=0.30, right=0.95, top=0.82, bottom=0.16)
    labels = [m[0] for m in rivit][::-1]
    vals = [m[1] for m in rivit][::-1]
    ax.barh(labels, vals, color=[PAL[1] if v < 0 else PAL[0] for v in vals],
            height=0.6 if len(rivit) > 3 else 0.45)
    for y, v in enumerate(vals):
        ax.text(v + (0.06 if v >= 0 else -0.06), y, ("+" if v > 0 else "") + fi(v, 2),
                va="center", ha="left" if v >= 0 else "right", fontsize=12)
    ax.axvline(0, color="black", linewidth=0.8)
    ax.set_xlim(*xlim)
    ax.xaxis.set_major_formatter(matplotlib.ticker.FuncFormatter(
        lambda x, _: fi(x, 0) if float(x).is_integer() else fi(x, 1)))
    ax.xaxis.grid(True, color="#F3F3F1", linewidth=0.5)
    ax.set_axisbelow(True)
    for sp in ["top", "right", "left", "bottom"]:
        ax.spines[sp].set_visible(False)
    ax.tick_params(length=0, labelsize=12)
    kehys(fig, title, subtitle, alaviite + lahde)
    tallenna(fig, nimi)


muutoskuva(muutokset, "verotulot_muutokset_suorat",
           "Suorat verotulot: muutos käyttövaiheessa",
           f"Milj. € vuodessa per investoitu mrd. €, ero nykytilaan (suorat verotulot nyt {fi(suora_k)} milj. €/v)",
           "¹ Havainnollistava: IT-laitteiden (75 %) poistot 5 v, rakennusten 25 v; malli laskee voittolisän "
           "vain sähkö- ja henkilöstökuluille.\n", (-6.2, 3.6))
muutoskuva(muutokset_epas, "verotulot_muutokset_epasuorat",
           "Epäsuorat ja kerrannaisverotulot: muutos käyttövaiheessa",
           f"Milj. € vuodessa per investoitu mrd. €, ero nykytilaan (epäsuorat verotulot nyt {fi(epas_k)} milj. €/v)",
           "² Rakennusvaiheen tuloveroon tehty korjaus, jota käyttövaiheeseen ei ole vielä tehty. "
           "³ Vain palkkaero synnyttäisi uutta tuloa.\n", (-1.8, 1.0))

print("suora_k", round(suora_k, 2), "epas_k", round(epas_k, 2))
for n, v in muutokset_epas:
    print(n.replace("\n", " "), round(v, 2))

# ---- Kuviot 1a/1b: verotulot vaiheittain eroteltuna suoriin ja epäsuoriin -----------
tv_suora_r = rak["Tulovero"] / 2.2
rak_suora = {"Tulovero": tv_suora_r, "Yhteisövero": rak["Yhteisövero"], "Arvonlisävero (netto)": 0.0,
             "Kiinteistövero": rak["Kiinteistövero"], "Sähkövero": 0.0}
rak_epas = {"Tulovero": rak["Tulovero"] - tv_suora_r, "Yhteisövero": 0.0,
            "Arvonlisävero (netto)": rak["Arvonlisävero (netto)"], "Kiinteistövero": 0.0, "Sähkövero": 0.0}
kaytto_suora = {"Tulovero": tv_suora_k, "Yhteisövero": kaytto["Yhteisövero"], "Arvonlisävero (netto)": 0.0,
                "Kiinteistövero": kaytto["Kiinteistövero"], "Sähkövero": kaytto["Sähkövero"]}
kaytto_epas = {"Tulovero": tv_epas_k, "Yhteisövero": 0.0,
               "Arvonlisävero (netto)": kaytto["Arvonlisävero (netto)"], "Kiinteistövero": 0.0, "Sähkövero": 0.0}


def pinottu(r, kk, nimi, title, subtitle, alaviite, ymax=10, bottom=0.25):
    fig, ax = plt.subplots(figsize=(W, H), dpi=DPI)
    fig.subplots_adjust(left=0.08, right=0.98, top=0.80, bottom=bottom)
    pohja = [0.0, 0.0]
    nakyvat = [l for l in lajit if r[l] > 0 or kk[l] > 0]
    for laji in nakyvat:
        i = lajit.index(laji)  # sama väri verolajille kaikissa kuvissa
        arvot = [r[laji], kk[laji]]
        ax.bar(xlab, arvot, bottom=pohja, width=0.5, color=PAL[i], edgecolor="white",
               linewidth=1.2, label=laji)
        for j, v in enumerate(arvot):
            if v >= 0.6:
                ax.text(j, pohja[j] + v / 2, fi(v), ha="center", va="center",
                        color="white" if PAL[i] != "#9DA8A6" else "black", fontsize=12)
        pohja = [pohja[0] + arvot[0], pohja[1] + arvot[1]]
    for j, t in enumerate(pohja):
        ax.text(j, t + 0.2, f"Yhteensä {fi(t)}", ha="center", va="bottom", fontweight="bold")
    ax.set_ylim(0, ymax)
    ax.yaxis.grid(True, color="#F3F3F1", linewidth=0.5)
    ax.set_axisbelow(True)
    for sp in ["top", "right", "left"]:
        ax.spines[sp].set_visible(False)
    ax.spines["bottom"].set_linewidth(0.5)
    ax.tick_params(length=0)
    ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.17), ncol=len(nakyvat), frameon=False, fontsize=12)
    kehys(fig, title, subtitle, alaviite + lahde)
    tallenna(fig, nimi)


pinottu(rak_suora, kaytto_suora, "verotulot_per_mrd_suorat",
        "Suorat verotulot datakeskusinvestoinnista",
        "Milj. € jokaista investoitua miljardia euroa kohden",
        "Suorat: datakeskuksen ja urakoitsijoiden verot sekä suorien työntekijöiden tulovero.\n")
pinottu(rak_epas, kaytto_epas, "verotulot_per_mrd_epasuorat",
        "Epäsuorat ja kerrannaisverotulot datakeskusinvestoinnista",
        "Milj. € jokaista investoitua miljardia euroa kohden",
        "Epäsuorat: alihankintaketjun ja kulutuksen kautta syntyneiden työpaikkojen tulovero sekä "
        "palkkojen kulutuksen ALV.\nSyrjäytymistä ei ole vähennetty.\n", bottom=0.29)

# ---- Data CSV -----------------------------------------------------------------------
with open("verotulot_per_mrd.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f, delimiter=";")
    w.writerow(["osa", "erä", "milj_eur_per_mrd"])
    for l in lajit:
        w.writerow(["rakennusvaihe_yhteensa", l, round(rak[l], 3)])
    for l in lajit:
        w.writerow(["kayttovaihe_vuodessa", l, round(kaytto[l], 3)])
    for osa, d in [("rakennusvaihe_suorat", rak_suora), ("rakennusvaihe_epasuorat", rak_epas),
                   ("kayttovaihe_suorat_vuodessa", kaytto_suora), ("kayttovaihe_epasuorat_vuodessa", kaytto_epas)]:
        for l in lajit:
            w.writerow([osa, l, round(d[l], 3)])
    for n, v in muutokset:
        w.writerow(["muutos_suorat_kayttovaihe_vuodessa", n.replace("\n", " "), round(v, 3)])
    for n, v in muutokset_epas:
        w.writerow(["muutos_epasuorat_kayttovaihe_vuodessa", n.replace("\n", " "), round(v, 3)])

print("rak", {a: round(b, 2) for a, b in rak.items()}, round(sum(rak.values()), 2))
print("kaytto", {a: round(b, 2) for a, b in kaytto.items()}, round(sum(kaytto.values()), 2))
for n, v in muutokset:
    print(n.replace("\n", " "), round(v, 2))
