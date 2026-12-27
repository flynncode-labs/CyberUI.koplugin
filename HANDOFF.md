# Předání: issue #1, kompaktní rozložení knihovny

**Stav:** hotovo, sloučeno do `main` přes PR #5 na pokyn Flynna bez předchozí zkoušky na Apollu. Nasazení a zkouška na Apollu zbývají.

## Změny

- `cyberui/screens/library.lua`: drobečky jen uvnitř složek (a ve výběru cílové složky), filtry se posunuly na jejich místo.
- `cyberui/ui/filterbar.lua` (nový): filtry a přepínač mřížka/seznam v jednom řádku; když se nevejdou, nejdřív se zúží, pak zalomí.
- `cyberui/ui/booktile.lua`: název až na dva řádky, volitelně autor; všechny dlaždice drží stejnou geometrii.
- `cyberui/ui/grid.lua`: `extra_h` a `squeeze`. Řádky si berou volné místo a druhý řádek názvu nikdy neubere řadu knih.
- `cyberui/screens/settings.lua`: System → Covers → Author under titles (`library_author`, výchozí vypnuto).
- `cyberui/gfx/text.lua`: oprava, slovo širší než řádek přetékalo ve víceřádkovém textu.

Pro #2 a #3: výšku obálky určuje `coverHeight()` v `booktile.lua`, vykreslování obálek ani odznaky se neměnily.

## Ověření

KOReader nightly v2026.07.2-451 pro macOS, bez okna, testovací knihovna s českými názvy. Na Apollu neověřeno.

- Sady widgets, screens, features, typing, stats, install: 996 kontrol, 0 selhání (z toho 20 nových). Lint a překlady bez problémů, `luacheck` lokálně neběžel.
- `tests/e2e/librarylayout.lua` v běžícím KOReaderu, 1272 × 1696: 14 z 14.
- `tests/e2e/explorer.lua` v tomto prostředí neprojde, a to stejně na původní verzi (driver nenajde mezerník), takže přesun knih do složky klepáním ověřený není.
- Nastavení přežilo nový proces.

## Zkouška na Apollu

1. Knihovna nahoře: žádný řádek „Library“ pod titulkem, filtry hned pod ním.
2. Otevřít složku: drobečky se objeví, klepnutí na první vrátí nahoru.
3. Dlouhé názvy mají dva řádky, obálky a proužky postupu jsou v řadě.
4. System → Covers → Author under titles: autor se objeví pod názvem a zůstane i po restartu KOReaderu.
