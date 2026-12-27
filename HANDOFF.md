# Předání: issue #4, horní lišta 2.0 a motivy pro e-ink

**Stav:** hotovo, na pokyn Flynna sloučeno do `main` přes PR #8 a nasazeno na Apollu (27. 12. 2026) spolu s issues #1 až #3. Felix schválil revizi `5863da5` ve druhém kole (testy sám neopakoval). Flynn na Apollu potvrdil vzhled lišty, knihovnu a obálky, issues #1 až #4 jsou uzavřené. Oprava rohu avataru, chyby už z 1.6.1, je v PR #9 a na Apollu také.

## Změny

- `cyberui/ui/statusrow.lua` (nový): lišta jako jeden prvek ve čtyřech rozloženích, `legacy`, `compact`, `hud`, `terminal`. Změří údaje, a když se nevejdou, vynechá poslední a napíše jejich počet („+2“). Dlouhý tag nebo jméno zkrátí. Legacy zůstává výchozí, má dál strop šest a počet vynechaných ukazuje jen editor.
- `cyberui/ui/statusbar.lua`: údaje, výběr rozložení (`topbar_layout`), minutové tikání. Uložené `topbar` a `topbar_tag` se nemění.
- `cyberui/data/netstate.lua` (nový): signál, IP, SSH, WireGuard a jméno zařízení z `/proc`, `/sys` a `getifaddrs`. Nespouští shell a nic neposílá do sítě.
- `cyberui/screens/topbar.lua`: výběr rozložení se skutečnými lištami jako náhledem, stránkování, označení „NO ROOM“ u údajů, které se nevešly.
- `cyberui/theme/eink.lua` (nový), `theme.lua`, `theme/registry.lua`: rozestup šedí u barevných motivů na displeji bez barev.
- `cyberui/ui/controls.lua`: na displeji bez barev má vypnutý přepínač jen obrys.
- Překlady do všech deseti jazyků.

## Co nové údaje znamenají

| Údaj | Zdroj | Neznámý stav |
|---|---|---|
| SSH server | naslouchající port 22, 2222 nebo port z KOReaderu v `/proc/net/tcp` a `tcp6`, bez ohledu na to, kdo server spustil; loopback se nepočítá | `?` |
| WireGuard | rozhraní typu wireguard nebo `wg*` v `/sys/class/net`: UP, DOWN, OFF | `?` |
| Signál Wi-Fi | `/proc/net/wireless`, jinak na Kindlu `signalStrength` od wifid; drží se 30 s | údaj zmizí |
| IP | adresa rozhraní Wi-Fi | údaj zmizí |
| Teplota světla, jméno, cíl | KOReader, jádro, statistiky | údaj zmizí |

- Je to stav v zařízení, ne dostupnost zvenku. Rozpoznává se port, ne program za ním.
- Server SSH na jiném portu a WireGuard bez vlastního síťového rozhraní (celý v programu) se ukážou jako OFF.
- Každou minutu se čte i IP, SSH a WireGuard; lišta se překreslí, jen když je změna vidět (údaj, na který nezbylo místo, překreslení nevyvolá). Signál sám překreslení nevyvolá, leda když zmizí nebo se objeví.
- OFF a DOWN platí jen tehdy, když šlo přečíst všechno potřebné; jinak je v liště `?`. Nalezený server nebo zapnutý tunel má přednost.
- SSID se v liště nezobrazuje, je v diagnostice.

## Audit motivů v 16 šedích

| Motiv | Zjištění | Úprava |
|---|---|---|
| Mono, Graphite | v pořádku, světlý i tmavý | žádná |
| Neon, Amber | tmavý: tichý text skoro jako běžný (1,7 a 1,2 : 1), linky slabé | ano |
| Synthwave | světlý: akcent 3,5 : 1, měkká tlačítka splývají; tmavý: tichý text 1,45 : 1 | ano |
| Terminal | světlý: měkká tlačítka splývají; tmavý: tichý text 1,4 : 1 | ano |
| Bloodline | tmavý: akcent 3,3 : 1 | ano |
| Custom | světlý akcent (žlutá) 1,6 : 1, tedy nečitelný | ano, uložená barva zůstává |

Po úpravě vycházejí barevné motivy ve světlém režimu skoro stejně jako Graphite. Nabídka na mono displeji je proto dál jen Mono a Graphite, plus motiv, který je právě zapnutý; po přepnutí z něj už ho na Apollu vybrat nejde. Další motivy jsem nepřidával. Stavy (vybráno, vypnuto, průběh, odznaky, grafy) se liší výplní, obrysem, šrafou nebo textem; jediná slabina byl přepínač.

## Ověření

KOReader nightly v2026.07.2-451 pro macOS, bez okna, displej bez barev.

- r1 #4 | T2: rozložení × počet údajů × dlouhý tag, stav sítě, šedé motivů | widgets, screens, features, typing, stats, install: 2152 PASS / 0 FAIL; lint a překlady 0 problémů | bugs 0
- r2 #4 | T2: neznámý stav SSH a WireGuardu, překreslení kvůli skrytým údajům (výhrady Felixe, dada-029) | tytéž sady: 2171 PASS / 0 FAIL; lint a překlady 0 problémů; oba průchody níže zopakovány | bugs 2, opraveny; nové testy na původním kódu selžou desetkrát
- `tests/e2e/topbar.lua` (1272 × 1696): 23 z 23. Rozložení, přesun a přidání údaje klepáním, zápis do souboru, tikání hodin.
- `tests/e2e/topbarlooks.lua`: 5 z 5, noční režim a motivy.
- Čtení SSH a jména prošlo i na skutečných souborech z Artemis (Ubuntu). Hodnoty na snímcích (CPU, SSH, WG…) jsou v testu dosazené.
- Na Apollu: `netstate.lua` spuštěný v tamním LuaJITu vrátil SSH 22, WireGuard OFF, signál 100 % (wifid 5/5) a správnou IP i jméno; HUD s IP a signálem je vidět na Flynnově snímku.
- Neověřeno: zapnutý WireGuard a vypnutý `apollo-ssh`; `luacheck` lokálně není.
- Zálohy na Apollu jsou v `koreader/cyberui-backup`, verze 1.6.1 s nastavením i na Aresu v `~/Flynncode/Backups/Apollo`.
- Aktualizace nabízí plugin jen z `flynncode-labs/CyberUI.koplugin`, kde zatím žádné vydání není. Tahle změna (PR #11) je v `main`, na Apollo půjde s příští úpravou; do té doby tam aktualizaci neinstaluj. Vydání musí mít tag vyšší než `v1.6.1`, stejnou verzi v `cyberui/version.lua` a přiložený zip z `tools/build-release.sh`. Verze z původního repa je potřeba převzít ručně.

Snímky v `docs/issue-4/`. KOReader pro testy je na Aresu v `~/Flynncode/CyberUI.koplugin/tests/emulator` (mimo git, návod v jeho `README.md`).

## Zkouška na Apollu

1. Po instalaci vypadá lišta jako dřív a má stejné údaje i tag.
2. System → Home → Top bar: vyzkoušej Compact, HUD a Terminal. Údaje a tag zůstávají, volba přežije restart KOReaderu.
3. Přidej SSH server: při zapnutém `apollo-ssh` ukazuje `:22`, po vypnutí do minuty OFF.
4. Přidej WireGuard, signál a IP a porovnej je se skutečností. Když signál chybí, wifid ho na PW6 nedává.
5. Zapni všechno: lišta nic neořízne, ukáže „+N“ a editor označí, co se nevešlo.
6. Nech domovskou obrazovku pár minut ležet: překresluje se jen lišta, nejvýš jednou za minutu.
7. Noční režim a Graphite: lišta, přepínače i vybrané záložky jsou čitelné.
8. Z #1 až #3: knihovna bez drobečků nahoře, Fill and crop bez deformace, proužek průběhu na obálkách.
