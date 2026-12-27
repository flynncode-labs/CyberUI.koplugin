# Předání: issue #14, jednotné rohy na všech obrazovkách

**Stav:** na pokyn Flynna sloučeno do `main` přes PR #15 a nasazeno na Apollu (27. 12. 2026) z `f1a24c4`. Součty všech 326 souborů sedí a všech 201 lua souborů se na zařízení načte. Felix revizi schválil. KOReader při nasazení neběžel, vzhled na e-inku zatím nikdo nevyzkoušel.

**Navazující oprava:** větev `claude/issue-14-schod`, na pokyn Flynna sloučeno do `main` a nasazeno na Apollu (27. 12. 2026) z `624b92f`, součty všech 326 souborů sedí. Na e-inku zatím nevyzkoušeno. Flynn si na Apollu všiml schodu na vnitřní straně zkosených rohů. Šikmá čára je širší než rovná a u svislé hrany končila moc brzo; chyba byla už v původním kreslení, r2 ji o pixel zvětšila. `Paint.chamferFrame` teď čáru dotáhne, až se vnitřní hrany potkají.

## Změny

- `cyberui/ui/outline.lua` (nový): sedm pojmenovaných obrysů a dvě hloubky zkosení. Pravidla, záměrné výjimky a seznam obrazovek jsou v [docs/OUTLINES.md](docs/OUTLINES.md).
- `cyberui/ui/button.lua`, `panel.lua`, `cover.lua`, `avatar.lua`, `statusrow.lua`, `cyberui/host.lua`: tvar určuje role. Výběr, stisk ani nedostupnost ho nemění a stín i stisk kopírují obrys.
- `cyberui/gfx/paint.lua`: `keepCorners` nechá pod zkosením to, co tam bylo, a `chamferInvert` invertuje jen tvar tlačítka. Boční závorky odpadly. Tah diagonály leží uvnitř stejné masky jako výplň, stín a stisk (výhrada z review, dřív ji o pixel přesahoval).
- Obrazovky a vzhled dialogů KOReaderu: ručně zadané rohy nahradily role. Cancel a Close jsou všude obrysové tlačítko.
- `tests/lint.lua` hlásí rohy zadané ručně, `tests/features.lua` hlídá role a čistotu rohů i v nočním režimu, `tests/e2e/corners.lua` (nový) fotí obrazovky a vypisuje rozměry všech prvků.

## Ověření

KOReader nightly v2026.07.2-451 pro macOS, bez okna, 1272 × 1696.

- r1 #14 | T2: rozměry a poloha všech 5431 prvků na 51 snímcích shodné s verzí před změnou (`84786b7`); po sjednocení hloubky ikon porovnáno znovu, liší se jen volné místo na disku, náhodné ID a cesta běhu | `corners` 44 PASS / 0 FAIL; `activefile` (#10) 113 / 0; `coverfit` (#2) 8 / 0; `topbarlooks` (#4) 5 / 0; `pressed` 25 / 0; `skins` 21 / 0; `skininput` 14 / 0; `ownkeyboard` 10 / 0; sady widgets, screens, features, typing, stats, install 2210 / 0; lint a překlady 0 problémů | bugs 0
- r2 #14 (oprava masky diagonály po review) | T2: nový pixelový test všech sedmi obrysů ve dne i v noci (obrys = stisk = stín), na `b93f7de` selže, po opravě projde; rozměry 5431 prvků beze změny, na snímcích se posunuly jen diagonály o pixel | sady 2266 / 0; všech osm scénářů z r1 znovu se stejnými počty, 0 FAIL; lint a překlady 0 problémů | bugs 1 (opraveno)
- r3 #14 (schod v rohu) | T2: nový test, že se vnitřní hrana v rohu láme bez skoku a roh je souměrný, na `f185d26` selže na všech devíti rozích, po opravě projde; rohy v knihovně a potvrzovacím dialogu prohlédnuté zvětšené | sady 2284 / 0; všech osm scénářů z r1 se stejnými počty, 0 FAIL; lint a překlady 0 problémů | bugs 1 (opraveno)
- Noční režim: domovská obrazovka, sbírky, launcher, diagnostika, ID karta a jeden jack-in prohlédnuté na snímcích.
- Jen ve zdrojáku: shards, koš, ořez fotky, Deck, karty vydání, nákup v obchodě a část dialogů KOReaderu (slovník, světlo, síť, řazení, stav knihy). Používají stejné prvky.

Snímky v `docs/issue-14/`: `screens.png` a `panels.png` (před a po), `settings-night.png`. Jsou z revize `b93f7de`, pixelový posun diagonál na nich není.

## K posouzení

- ID karta na domovské obrazovce leží levým horním rohem přesně na černé dlaždici s datem, takže tam její zkosení splývá. Jinde vidět je.

## Zkouška na Apollu

1. Domů, Library, Caches, Log, System a SYS: tlačítka a ikony mají zkosený pravý horní a levý dolní roh, karty a filtry pravý horní.
2. Přepni filtr, mřížku a seznam: tvar ani poloha se nezmění.
3. Search: klávesy jsou hranaté, zkosený je jen SEARCH. Cancel vypadá jako ostatní tlačítka.
4. Klepni na avatar a kartu zavři: v rozích nesmí zůstat stopy.
5. Krátce stiskni několik tlačítek, i v nočním režimu: invertuje se celé tlačítko včetně šikmé hrany.

Návrat: ukonči KOReader a v `koreader/` nahraď `plugins/CyberUI.koplugin` složkou `cyberui-backup/84786b7-rohy/CyberUI.koplugin`. Nastavení z doby před nasazením je vedle v `settings`.

## Z dřívějška

- Issue #10 (stálé rozložení ACTIVE_FILE, PR #12) a oprava invertovaného avataru (PR #13) jsou v `main` i na Apollu. Vzhled #10 Flynn potvrdil, u #13 zbývá zkusit na e-inku avatar a podržení HISTORY.
- `tests/e2e/homefit.lua` selže i s pluginem 1.6.1: hledá sloupec, který domovská obrazovka už nemá.
- KOReader pro testy je na Aresu v hlavním checkoutu `~/Flynncode/CyberUI.koplugin/tests/emulator`, mimo git.
- Issues #1 až #4 a oprava avataru (PR #9) jsou v `main` i na Apollu; podrobnosti v historii tohoto souboru.
- PR #11: aktualizace se nabízejí jen z `flynncode-labs/CyberUI.koplugin`, kde zatím žádné vydání není. Vydání musí mít tag vyšší než `v1.6.1`, stejnou verzi v `cyberui/version.lua` a přiložený zip z `tools/build-release.sh`. Verze z původního repa je potřeba převzít ručně.
- Zálohy na Apollu jsou v `koreader/cyberui-backup` (stav před #10 a #11 v `ef989fb-aktivni-kniha`: pět vyměněných souborů a nastavení; stav před PR #13 v `a1315b5-avatar-inverze`: `app.lua` a nastavení; stav před #14 v `84786b7-rohy`: celý plugin a nastavení; stav před opravou schodu v `f1a24c4-schod`: `paint.lua` a nastavení), verze 1.6.1 s nastavením i na Aresu v `~/Flynncode/Backups/Apollo`.
- U #4 zůstal neověřený zapnutý WireGuard a vypnutý `apollo-ssh`.
