# Předání: issue #3, průběh čtení a odznaky na obálkách

**Stav:** hotovo v PR #7, Felix schválil revizi `a8f33cb` bez výhrad (testy sám neopakoval). Čeká na Flynnovo schválení. Nesloučeno, na Apollu nenasazeno ani nezkoušeno. Na zkoušku na Apollu čekají i issues #1 a #2, ty už jsou v `main`.

## Změny

- `cyberui/ui/cover.lua`: rozečtená kniha má na spodním okraji obálky proužek s ukazatelem a procenty. Titulní karta kvůli němu posune název a autora výš. Odznak HOLD je jen obrys.
- `cyberui/ui/booktile.lua`: zmizela čárka pod názvem, její místo dostala obálka. Stejná dlaždice je i v ročním cíli (LOG).
- `cyberui/data/books.lua`: `badge`, `progress` a `mark` (text pro seznam) se řídí nastavením `book_badges`. `statusText` pro domovskou obrazovku na něm nezávisí. `status` a `state`, tedy filtry a statistiky, jsou beze změny.
- `cyberui/screens/settings.lua`: System → Covers → Book badges:
  - **Off**: obálky i seznam bez značek a bez průběhu,
  - **Started and done** (výchozí): průběh, DONE a HOLD,
  - **All, with unread**: navíc UNREAD, a READING u rozečtené knihy bez průběhu.
- Nepřečtená kniha se jmenuje UNREAD místo NEW i na domovské obrazovce a v detailu.
- Odznaky PICKED a TAP při výběru na nastavení nezávisí.
- Překlady do všech deseti jazyků.

## Odloženo: skutečné NEW podle data přidání

CoverBrowser ukládá jen `filemtime` a ten zadání jako zdroj zakazuje. CyberUI vlastní záznam o prvním spatření knihy nemá. Potřeboval by nový datový model: seznam známých knih, jednorázové označení celé stávající knihovny za starou a sledování přesunů a přejmenování. Patří do samostatného issue, pokud o to Flynn bude stát.

## Ověření

KOReader nightly v2026.07.2-451 pro macOS, bez okna. Na Apollu neověřeno, `luacheck` lokálně není.

- r1 #3 | T2: stavy knih × nastavení, dlaždice, obrazovky, uložení | sady widgets, screens, features, typing, stats, install: 1137 PASS / 0 FAIL; lint a překlady 0 problémů | bugs 0
- `tests/e2e/badges.lua` (1272 × 1696): 17 z 17. Scénář otevře knihu, posune se v ní, vrátí se a průběh je na obálce. Volby vybírá klepnutím a kontroluje zápis do souboru. Dva předchozí pokusy selhaly kvůli chybám ve scénáři (knihy mimo první stránku, špatný očekávaný počet), ne v pluginu.
- `librarylayout.lua` 14 z 14, `coverfit.lua` 8 z 8.
- Prohlédnuté snímky: mřížka, seznam, výběr, Fill, karty, ASCII v nočním režimu, nastavení, domů. Výběr v `docs/issue-3/`.

KOReader pro testy je na Aresu v `~/Flynncode/CyberUI.koplugin/tests/emulator` (mimo git, návod v jeho `README.md`).

## Zkouška na Apollu

1. Knihovna: nepřečtené knihy mají čistou obálku, rozečtené proužek s procenty, dočtené DONE, odložené HOLD.
2. Proužek je na e-inku čitelný i na tmavé obálce.
3. Otevři knihu, posuň se o kus a vrať se do knihovny: procenta se změnila.
4. System → Covers → Book badges: vyzkoušej všechny tři volby, poslední musí přežít restart KOReaderu.
5. Z issue #2: Fit in the frame → Fill and crop vyplní rámeček bez deformace, detail knihy ukáže celou obálku.
6. Z issue #1: nahoře v knihovně nejsou drobečky, ve složce ano. Author under titles přidá autora pod název.
