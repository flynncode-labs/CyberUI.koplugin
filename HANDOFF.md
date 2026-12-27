# Předání: issue #10, stálé rozložení ACTIVE_FILE a obálka na celou výšku

**Stav:** hotovo, na pokyn Flynna sloučeno do `main` přes PR #12 a nasazeno na Apollu (27. 12. 2026) spolu s PR #11. Felix schválil revizi `46ca989` (testy sám neopakoval). Flynn to na Apollu potvrdil, issue #10 je uzavřené.

## Změny

- `cyberui/screens/home.lua`: název má vždy místo na dva řádky a jednořádkový sedí dole u autora. Výšku panelu určuje sloupec s údaji, který je u každé knihy stejně vysoký. Obálka má stejnou výšku a poměr stran 2 : 3.
- `cyberui/data/covers.lua`, `cyberui/ui/cover.lua`: obálka si může vynutit Fill and crop (`whole = "fill"`) bez ohledu na nastavení. Používá to jen panel ACTIVE_FILE, nastavení ani jiné obrazovky se nemění.
- `cyberui/ui/label.lua`: text jde zarovnat ke spodku svého místa (`valign = "bottom"`).
- `tests/e2e/activefile.lua` (nový scénář), jedna kontrola v `tests/features.lua`, CHANGELOG.

## Rozměry na Apollu (1272 × 1696)

| | Před, 1 řádek | Před, 2 řádky | Teď, vždy |
|---|---|---|---|
| Výška panelu | 440 px | 502 px | 502 px |
| Obálka | 221 × 323 | 221 × 323 | 294 × 442 |
| Začátek RECENT_FILES a menu | 869 | 931 | 931 |

Výška je tedy dnešní dvouřádková. U knih s krátkým názvem začíná menu o 62 px níž než dřív a jeho tlačítka jsou o něco nižší.

## Ověření

KOReader nightly v2026.07.2-451 pro macOS, bez okna, displej bez barev.

- r1 #10 | T2: poloha všech částí u šesti knih (1 a 2 řádky, velmi dlouhý název i autor s diakritikou, bez autora, bez obálky, široká a úzká obálka), ASCII styl, klepnutí na obálku a RESUME | `activefile` 113 PASS / 0 FAIL; `coverfit` 8 / 0; sady widgets, screens, features, typing, stats, install 2179 / 0; lint a překlady 0 problémů | na původním kódu `activefile` 40 FAIL = reprodukce (PRODUCT, opraveno) | bugs 1
- `tests/e2e/homefit.lua` selže (TEST): hledá sloupec, který domovská obrazovka už nemá. Stejně selže i s pluginem 1.6.1, neopravoval jsem ho.
- Názvy `1 Jurský park` a `Dům v blankytně modrém moři` jsou v testu dosazené ke zkušebním knihám s kreslenými obálkami.
- Na Apollu: součty všech 325 souborů sedí a všech 200 souborů Lua se v tamním LuaJITu načte bez chyby.
- Flynn na Apollu potvrdil vzhled i se skutečnými obálkami.

Snímky v `docs/issue-10/`: `before.png`, `after.png`, `edge-cases.png`. Spuštění: `tests/emulator/bin/e2e <repo> tests/e2e/activefile.lua` (KOReader pro testy je na Aresu v hlavním checkoutu `~/Flynncode/CyberUI.koplugin/tests/emulator`, mimo git).

## Zkouška na Apollu

1. V RECENT_FILES klepni na `1 Jurský park`, pak na `Dům v blankytně modrém moři`: autor, průběh, Resume, seznam i menu zůstanou na místě.
2. Obálka sahá od horního okraje názvu po spodek Resume, není zdeformovaná a má zkosený roh.
3. Spodní položka menu i patička jsou celé vidět.
4. Resume otevře knihu, klepnutí na obálku její detail.

## Navazující oprava: invertovaný avatar na e-inku

**Stav:** na pokyn Flynna sloučeno do `main` přes PR #13 a nasazeno na Apollu (27. 12. 2026), součty všech 325 souborů sedí. Felix to nekontroloval. Chování na skutečném e-inku zatím nikdo nevyzkoušel.

- Flynn na Apollu zjistil, že po klepnutí na avatar a zavření karty zůstane avatar invertovaný. Na screenshotu to vidět není, protože paměť displeje je správně.
- Příčina (už z 1.6.1): stisk prvek na panelu invertuje, ale otevření dialogu pak obnovilo jen plochu dialogu. Týkalo se to každého prvku, který otevře dialog jinde na obrazovce.
- Oprava: `dirty` v `cyberui/app.lua` obnoví i stisknutý prvek, když leží mimo obnovovanou plochu.
- r2 | T2: scénář `tests/e2e/pressed.lua` napodobuje e-ink, tedy porovnává paměť s tím, co se na panel opravdu poslalo; pět prvků na domovské obrazovce | 25 PASS / 0 FAIL, na původním kódu 10 FAIL = reprodukce (PRODUCT, opraveno); `activefile` 113 / 0; sady 2179 / 0; lint a překlady 0 problémů | bugs 1
- Zkouška na Apollu: klepni na avatar a zavři kartu, podrž prst na tlačítku HISTORY a zavři dotaz. Nic nesmí zůstat tmavé.

## Z dřívějška

- Issues #1 až #4 a oprava avataru (PR #9) jsou v `main` i na Apollu; podrobnosti v historii tohoto souboru.
- PR #11: aktualizace se nabízejí jen z `flynncode-labs/CyberUI.koplugin`, kde zatím žádné vydání není. Vydání musí mít tag vyšší než `v1.6.1`, stejnou verzi v `cyberui/version.lua` a přiložený zip z `tools/build-release.sh`. Verze z původního repa je potřeba převzít ručně.
- Zálohy na Apollu jsou v `koreader/cyberui-backup` (stav před #10 a #11 v `ef989fb-aktivni-kniha`: pět vyměněných souborů a nastavení; stav před PR #13 v `a1315b5-avatar-inverze`: `app.lua` a nastavení), verze 1.6.1 s nastavením i na Aresu v `~/Flynncode/Backups/Apollo`.
- U #4 zůstal neověřený zapnutý WireGuard a vypnutý `apollo-ssh`.
