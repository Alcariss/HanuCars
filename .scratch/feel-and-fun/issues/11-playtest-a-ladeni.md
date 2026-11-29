# 11: Ruční playtest a ladění

**What to build:** Člověk zahraje celý závod proti počítači i ve dvou na rozdělené obrazovce a prochází kontrolní seznam: obě poloviny obrazovky vidí správné auto a HUD, srážky a smyky jsou znát, zbraně dávají smysl, trať je zábavná, FPS je plynulé na Intel UHD 620 (hlavně s car4). Podle toho se doladí konstanty (zrychlení, přilnavost, hmotnosti, četnost beden).

**Blocked by:** 01, 02, 03, 04, 05, 06, 07, 08, 09, 10

**Status:** needs-human (nelze automaticky, v bezhlavém běhu se nic nevykresluje)

- [ ] Obě poloviny obrazovky a HUD vypadají správně.
- [ ] Náraz do soupeře a smyk jsou znát a baví.
- [ ] Zbraně jsou srozumitelné a vyvážené.
- [ ] FPS na tomto počítači s car4 nespadne pod 60 (jinak zjednodušit model nebo snížit rozlišení).
- [ ] Seznam doladěných konstant je zapsaný.
