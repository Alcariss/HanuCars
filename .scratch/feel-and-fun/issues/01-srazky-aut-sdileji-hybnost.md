# 01: Srážky aut sdílejí hybnost

**What to build:** Když jedno auto narazí do druhého, soupeřovo auto se znatelně odhodí a útočník se přibrzdí, ale nezastaví. Těžší model odhodí lehčí víc než naopak. Auta se od sebe odrazí a nelepí se, náraz do zdi neznamená přibití na místě. Příčina je změřená: auto je koule se zamčenou rotací a velkým třením o zem, které ničí každý ráz. Kontaktní tření o zem se zruší a přilnavost zajistí jízdní model auta.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] Test ve fyzikálním světě: auto narazí rychlostí asi 12 m/s do stojícího auta stejné hmotnosti; cíl dosáhne aspoň poloviny rychlosti útočníka před nárazem a útočník si ponechá aspoň čtvrtinu. Test nejdřív selže na dnešním kódu.
- [ ] Test: těžší model odhodí lehčí víc než naopak (stejný náraz, různé hmotnosti).
- [ ] Test: dvě auta se po nárazu od sebe vzdálí (nezůstanou slepená) a žádné z nich nezůstane stát na místě déle než zlomek sekundy po nárazu rychlostí nad 8 m/s.
- [ ] Test: náraz čelně do zdi odrazí auto (rychlost po nárazu má opačné znaménko) a auto po odrazu znovu zrychlí.
- [ ] Ostatní testy projdou (jízda, závod, autopilot projede kolo).
