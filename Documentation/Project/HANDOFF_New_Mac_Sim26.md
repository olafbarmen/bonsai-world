# Handoff — ny Mac + Simulator 26

**For agenten på ny Mac:** Les denne filen før du endrer Home eller laster opp TestFlight.  
**For grower (Olaf):** Lim inn i ny chat: *«Les `Documentation/Project/HANDOFF_New_Mac_Sim26.md` og fortsett derfra.»*

---

## Hvorfor denne maskinen endrer alt

På den gamle Intel-Macen hadde vi **ikke** en pålitelig iPhone-simulator for rask UI-iterasjon. Nesten hver Home-endring måtte **arkiveres og lastes opp til TestFlight** før Olaf så resultatet. Det gjorde layout-arbeid dyrt, tregt og feilutsatt: agenten «løste» krav i kode uten å ha sett skjermen, og én dårlig opplasting (build **25**) ødela forsiden visuelt.

**Ny Mac har Cursor + Xcode + Simulator 26.** Det er den avtalte måten å gå videre på:

1. **Mock / skisse først** (bilde eller HTML) → Olaf sier ja/nei  
2. **Kode liten bit** (én skjerm / én sone)  
3. **Vis i Simulator 26** → Olaf vurderer  
4. **TestFlight bare** når noe er godkjent for telefon  

**Ikke** last opp TestFlight for hver layout-justering. Simulator er kilden til sannhet for UI-iterasjon fremover.

---

## Prosessregler (ikke bryt)

- **Discuss design first** — ingen nye labels, seksjonsrekkefølge eller layout-valg uten konkret valg fra Olaf (`A`/`B`/`C`, eller «ja»).  
- **Confirm before coding** — kort plan, så implementer når han har valgt (valg = go).  
- **Mac is source of truth** — når Mac og iPhone viser det samme, følg Mac.  
- **Én sone om gangen** på Home — ikke redesign hele forsiden + Knowledge + potter i samme runde.  
- Agenten er sterk på struktur, **svak på rom/visuell intensjon**. Olaf er øyet. Mock før kode.

---

## Home — hva som skjedde (kritisk)

### Intensjon
- Beholde **4 glass-bokser** øverst (tall + etikett, **uten** bilder i boksene).  
- Trevask (`FaloBonsaiWash`) skal **skinne gjennom** som glass.  
- **Bort fra listetung forside** — heller bokser i ulike størrelser under.  
- Valg **A** ble testet: rad med **Attention (foto) · Today · Calendar**.

### Hva gikk galt (build 25)
- «Glass» via `ultraThinMaterial` ble **grå/tett** — treet bak synes nesten ikke.  
- Attention-boksen med foto **tok nesten hele bredden**; Calendar ble en **smal stripe**.  
- Olaf: «fullstendig krise» → **stopp Home-eksperiment**, ikke mer app-UI før ny Mac med sim.

### Tilbakestilling i kode
- `Bonsai World Mobile/MobileHomeView.swift` og `MobileTreeImage.swift` ble **`git checkout HEAD`** (siste commit).  
- Det er en **eldre list-Home** («Bonsai World» large title, Attention/Tasks/worlds-lister) — ikke den midlertidige pulse/glass-versjonen.  
- **Build 25** på TestFlight er fortsatt den ødelagte UI-en til den evt. erstattes. **Build 24** var siste «brukbare» opplasting før krisen.

### Når Home tas opp igjen (på Simulator 26)
1. Vis mock av **kun** de 4 glass-boksene (ingen foto inni).  
2. Olaf godkjenner.  
3. Implementer → sim.  
4. Først deretter sone under (bokser, ikke Browse-list-rot).  
5. Unngå `ultraThinMaterial` alene som «glass» uten å verifisere på sim — vurder svært lav opacity / tydelig gjennomskinnelig fill som faktisk viser wash.

---

## TestFlight / Xcode (fortsatt gyldig)

- Daglig Mac-arbeid: systemets Xcode.  
- **iOS App Store / TestFlight-arkiv:** bruk flyten i `.cursor/rules/testflight-ios-upload.mdc` (på gammel Mac: Xcode 26.3 i `~/Downloads`). På **ny Mac med Xcode 26** kan arkiv/sim følge den installerte toolchain — **bekreft lokal regel** før første archive.  
- Scripts: `Scripts/archive_ios_xcode26.sh`, `Scripts/build_and_launch_ios_sim.sh` (bruk sim-scriptet nå).  
- Ikke be Olaf installere App Store Xcode på nytt uten grunn.

---

## Kravliste (håndskrevet) — status i korte trekk

Mye er **klassifisert i batcher**; ikke alt er ferdig. Prioritet fremover er **layout + sim**, ikke mer «kjør alle batcher blindt».

| Tema | Status |
|------|--------|
| Home: glass + bokser, bort fra liste | **Pause / tilbakestilt** — restart med sim + mock |
| Care: rullegardin i stedet for More | Gjort (kode; sjekk at det fortsatt er i working tree) |
| Location map race (mobil) | Fix i kode tidligere |
| Master vs personlige locations (seed) | Delvis (nye libs = 6 master; eksisterende data beholdes) |
| Bonsai-navn før art i lister | Delvis |
| Air layer separasjon / Transfer to Tree | Delvis |
| `?`-hjelp på sider | Delvis |
| Skriftstørrelse / tetthet / færre gjentakelser | Åpent |
| Knowledge + illustrasjoner (forsiktig, ikke AI-bildespray) | Åpent |
| Species Guide lag (art → sorter) | Åpent |
| Pot-liste Mac↔mobil + Pot Brands forenkle | Åpent |
| Master/bruker i alle lister + alfabetisk | Delvis / åpent |
| Verktøyliste (materiale, merke, pris, …) | Åpent |
| Tree Profile som Mac-bokser | Åpent |
| Arts-tidslinje / Care Calendar som Home-inngang | Åpent |
| Mobil bildemodul | Åpent |
| Garden mode / stauder | **Ikke nå** (sidespor) |
| Undo utover Delete Tree | Roadmap — spør Olaf (se `undo-roadmap.mdc`) |

Full håndskrevet liste ble gjennomgått i chat ~29–30 okt 2026. Agenten bommet ofte på **visuell intensjon** mens feature-listen ble «huket».

---

## Git / arbeidskopi

- Remote: `origin` → `https://github.com/olafbarmen/bonsai-world.git`  
- På gammel Mac var det **store mengder uncommitted** endringer utover Home-tilbakestillingen.  
- Hele **Development**-mappen er kopiert til ny Mac (~9 t). Jobb videre i **den** kopien.  
- Anbefaling: når Olaf er klar, **commit + push** fra ny Mac (uten `.derivedData*` / arkivmapper) så GitHub matcher virkeligheten.  
- Ikke commit DerivedData.

---

## Første melding Olaf kan bruke på ny Mac

```
Les Documentation/Project/HANDOFF_New_Mac_Sim26.md.

Vi har Simulator 26 — ingen TestFlight for layout-iterasjon.
Home er tilbakestilt etter mislykket glass/Attention-rad (build 25).
Start ikke Home-kode før mock er godkjent. Mac er source of truth.
```

---

*Sist oppdatert: 31 okt 2026 — handoff skrevet etter kopi til ny Mac og avtale om Sim 26 først.*
