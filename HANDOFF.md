# Předání: issue #2, režimy obálek

**Stav:** hotovo, na pokyn Flynna sloučeno do `main` přes PR #6 bez předchozí zkoušky na Apollu a bez Felixova potvrzení druhého kola (opravený nález z prvního). Nasazení a zkouška na Apollu zbývají, stejně jako u issue #1 (PR #5).

## Změny

- `cyberui/data/covers.lua`: `Covers.fit()` vrací `contain`, `fill` nebo `stretch` z nového nastavení `cover_fit`. Když chybí, platí staré `cover_stretch`. Režim Fill vyřízne střed originálu (bez kopie v paměti) a zmenší ho přesně na vnitřek rámečku. Klíč cache obsahuje režim i rozměry.
- `cyberui/gfx/ascii.lua`: klíč ASCII cache nově obsahuje režim a rozměry. Dřív se spoléhal na adresu obrázku, která se po uvolnění může vrátit.
- `cyberui/screens/settings.lua`: System → Covers → Fit in the frame (Whole cover / Fill and crop / Stretch) místo přepínače Stretch covers.
- `cyberui/ui/cover.lua`: volba `whole`. Detail knihy a stav knihy v KOReaderu v režimu Fill obálku neořezávají, ukážou ji celou. Ostatní místa (knihovna, seznam, domů, gigy, kolekce, karta při otevírání) ořezávají.
- Překlady do všech deseti jazyků.

Výchozí zůstává celá obálka, Fill je potřeba zapnout.

## Ověření

KOReader nightly v2026.07.2-451 pro macOS, bez okna. Na Apollu neověřeno.

- Sady widgets, screens, features, typing, stats, install: 1065 kontrol, 0 selhání. Lint a překlady bez problémů, `luacheck` lokálně neběžel.
- Nové testy hlídají rovnoměrné měřítko a střed výřezu u obálek na výšku, na šířku i čtvercových, kreslení mimo rámeček, prázdné pruhy, noční režim a migraci. Na verzi s vypnutým výřezem a starým klíčem ASCII spadnou (12 selhání).
- Felix v revizi `08586fd` našel čtení za koncem paměti u výřezu ze strany bez zmenšení (400 × 300 → 200 × 300). Opraveno, regresní test na původní verzi selhal.
- `tests/e2e/coverfit.lua` (1272 × 1696): 8 z 8, volba klepnutím se zapsala do souboru. `librarylayout.lua`: 14 z 14.
- Snímky v `docs/issue-2/`.

KOReader pro testy je na Aresu v `~/Flynncode/CyberUI.koplugin/tests/emulator` (mimo git, návod v jeho `README.md`).

## Zkouška na Apollu

1. System → Covers: styl Image, Fit in the frame → Fill and crop.
2. Knihovna: obálky vyplní rámeček bez bílých pruhů a bez deformace, odznaky a složky jsou v pořádku.
3. Detail knihy ukáže celou obálku.
4. Volba zůstane i po restartu KOReaderu.
5. Z issue #1: nahoře v knihovně nejsou drobečky, ve složce ano. Author under titles přidá autora pod název.
