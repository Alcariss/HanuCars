# Spec: Pocit z jízdy a zábava (kolize, smyk, soupeři, zbraně, lepší trať)

**Stav:** koncept k potvrzení testovacího rozhraní (viz Testing Decisions). Tracker není nastavený (`/setup-matt-pocock-skills` v repu neběželo), proto je spec lokální soubor.

## Problem Statement

Hráč, který hru vyzkoušel s kamarádem na rozdělené obrazovce, řekl, že není zábavná: „jsou pouze kostky lega co jedou po trati dokola.“ Konkrétně:

- Když narazí do soupeře, **téměř se zastaví a soupeřovo auto se nepohne**. Srážka nic nedělá.
- **Smyky a driftování** skoro nefungují, auto se po boku téměř nedrží.
- Na trati není nic kromě silnice, žádní soupeři řízení počítačem, žádné zbraně a žádný cíl kromě času.

Hra tak nenaplňuje svůj záměr (RC auta jako v Re-Volt), kde zábava vzniká ze srážek, z driftu, ze zbraní, ze skoků a z honění soupeřů.

## Solution

Hra se změní z „měření času na prázdné smyčce“ na závod, ve kterém se dějí věci:

- Auta mezi sebou **sdílejí hybnost**: náraz odhodí soupeře a přibrzdí útočníka, těžší auto víc odhazuje.
- Auto **driftuje a smýká se** při zatáčení a s ruční brzdou, smyk trvá a dá se řídit.
- Na trati jsou **soupeři řízení počítačem**, startovní mřížka a živé pořadí.
- Na trati leží **bedny se zbraněmi** (turbo, štít, bomba, raketa), které hráč sbírá a používá.
- Trať má **skoky, zkratku a překážky**.

## User Stories

1. Jako hráč chci při nárazu do soupeře vidět, že se jeho auto odhodí, abych cítil váhu srážky.
2. Jako hráč chci, aby se při nárazu zpomalilo i moje auto, ale nezastavilo úplně, aby srážka byla znát, ale hra se nezasekla.
3. Jako hráč chci, aby těžší auto odhodilo lehčí víc než naopak, aby se výběr auta projevil v souboji.
4. Jako hráč chci, aby se auta při srážce od sebe odrazila, aby se nelepila.
5. Jako hráč chci, aby se auto při nárazu do zdi odrazilo a nezastavilo jako přibité, aby jízda plynula.
6. Jako hráč chci, aby mě náraz ze strany otočil nebo odhodil, aby se dala soupeřova auta „podrazit“.
7. Jako hráč chci při zatáčení ve velké rychlosti driftovat, aby se zatáčky cítily jako v RC autě.
8. Jako hráč chci s ruční brzdou zahodit zadek auta a smyk dál ovládat, abych si mohl vybrat stopu.
9. Jako hráč chci, aby smyk trval znatelnou chvíli po uvolnění ruční brzdy, abych se po něm stihl srovnat.
10. Jako hráč chci po smyku dostat krátké turbo (ne nutně vždy), aby se drift vyplatil.
11. Jako hráč chci při jízdě proti sobě 3 až 5 aut řízených počítačem, aby závod byl závodem.
12. Jako hráč chci, aby auta počítače jela po trati, projížděla zatáčky a nezasekávala se, aby závod byl důvěryhodný.
13. Jako hráč chci, aby se soupeř po zaseknutí nebo převrácení vrátil na trať, aby závod nestál.
14. Jako hráč chci při startu vidět mřížku s více auty, abych cítil, že závodím.
15. Jako hráč chci během závodu vidět své aktuální pořadí (třeba 3/6), abych věděl, jak si vedu.
16. Jako hráč chci na konci vidět výsledkovou tabulku s pořadím všech aut, abych viděl, kdo vyhrál.
17. Jako hráč chci v menu zvolit, zda hraje jeden, nebo dva hráči, aby šlo hrát i samotnému.
18. Jako hráč chci při hře samotném celou obrazovku, aby na mě nezbyla jen půlka.
19. Jako hráč chci na trati vidět bedny se zbraněmi, aby se vyplatilo je sbírat.
20. Jako hráč chci, aby se bedna po sebrání po chvíli obnovila, aby zbraně na trati byly pořád.
21. Jako hráč chci po sebrání bedny dostat jednu zbraň, kterou vidím v rohu obrazovky, abych věděl, co držím.
22. Jako hráč chci zbraň použít jedním tlačítkem, aby se ovládání nekomplikovalo.
23. Jako hráč chci turbo, které mě krátce urychlí, abych mohl dohnat soupeře nebo ujet.
24. Jako hráč chci štít, který mě na chvíli ochrání před zbraněmi a srážkami, abych se mohl bránit.
25. Jako hráč chci bombu, kterou položím za sebe, aby do ní soupeř najel a odletěl.
26. Jako hráč chci raketu, která letí dopředu za soupeřem, abych mohl zasáhnout vedoucí auto.
27. Jako hráč chci, aby hráč na posledním místě dostával častěji silné zbraně a vedoucí slabé, aby závod zůstal napínavý.
28. Jako hráč chci, aby auta počítače také sbírala a používala zbraně, aby se bojovalo se všemi.
29. Jako hráč chci na trati skoky z rampy, aby jízda měla vzrušení a výšky.
30. Jako hráč chci při doskoku nepřijít o auto, ale cítit náraz, aby skok měl váhu.
31. Jako hráč chci na trati zkratku přes nábytek a hračky, kterou se vyplatí zkusit, ale nemusí vyjít.
32. Jako hráč chci na trati překážky (třeba pohyblivé kostky nebo koule), které narušují jízdu, aby se musel zpozorovat okolí.
33. Jako hráč chci, aby se po vyhození mimo trať auto vrátilo na poslední kontrolní bod, aby mě chyba nevyřadila.
34. Jako hráč chci, aby okolí trati vypadalo jako herna s hračkami, ne prázdná plocha, aby se mi tam chtělo jezdit.
35. Jako vlastník hry chci, aby vše běželo plynule na Intel UHD 620, aby se dalo hrát doma na tomto počítači.
36. Jako vlastník hry chci mít automatické testy fyziky a pravidel, aby se při ladění nerozbilo, co už funguje.

## Implementation Decisions

- **Příčina špatných srážek (naměřeno):** auto je koule se zamčenou rotací, která po zemi klouže s třením 0,6 a s dvojnásobnou gravitací. Tření tak brzdí každý ráz během desetin sekundy. Rozdíl při srážce rychlostí 12,5 m/s: s původním třením se útočník zastavil a soupeř dostal 0,5 m/s; s nulovým třením útočník držel asi 4,5 m/s a soupeř letěl asi 6,9 m/s. Totéž tření ničí smyky.
- **Fyzika těla:** kontaktní tření koule o zem se zruší a přilnavost (trakci) řeší jízdní model samotného auta. Pak se hybnost srážek i smyků zachová a dá se ladit jedním místem.
- **Srážky aut:** auta dostanou hmotnost podle vybraného modelu (lehké, střední, těžké), odrazivost kolem poloviny a vzájemný ráz podle relativní rychlosti. Hlavní kritérium: náraz rychlostí asi 12 m/s do stojícího auta stejné hmotnosti rozpohybuje cíl nejméně na polovinu rychlosti a útočník si ponechá aspoň čtvrtinu.
- **Smyk:** boční přilnavost klesá s rychlostí, se zatáčením a s ruční brzdou a po uvolnění se vrací postupně, ne skokem. Volitelné krátké turbo po dlouhém smyku.
- **Soupeři počítače:** jezdí po waypointech trati s předhledem, rychlost přizpůsobují zatáčkám, mají rozdílnou obtížnost a lehkou „gumu“ (dotahování), vracejí se na trať po zaseknutí a používají zbraně.
- **Pořadí:** živé pořadí podle kola a postupu po trati; po závodě výsledková tabulka všech aut.
- **Menu:** volba počtu hráčů (1 nebo 2); u jednoho hráče plná obrazovka, zbytek mřížky vyplní počítač.
- **Zbraně a bedny:** bedny na trati se po sebrání obnovují s prodlevou; držená zbraň je jedna naráz; ovládání jedním tlačítkem na hráče. Zbraně: turbo, štít, bomba (zůstane na trati a odhodí auto), raketa (letí dopředu a zasáhne auto před hráčem). Pořadí ovlivňuje pravděpodobnosti (zadní dostávají silnější).
- **Trať:** rozšířit nebo nahradit „obývák“ o skoky, zkratku a pohyblivé překážky a o víc vybavení kolem trati. Waypointy musí mít i alternativní větev pro zkratku, aby soupeři uměli jet oběma.
- **Převracení aut:** zůstává nerozhodnuto (viz Further Notes). Zatím zůstává podle návrhu: auto se nepřevrací.

## Testing Decisions

- **Dobrý test** zkoumá jen vnější chování ve fyzikálním světě: rychlosti a polohy aut, pořadí, signály závodu. Netestuje vnitřní proměnné ani implementaci.
- **Testovací rozhraní (seam), ke kontrole:** jedno společné — „bezhlavý fyzikální svět krokovaný po snímcích, pozorovaný přes veřejný stav aut (`speed`, poloha, převrácení) a signály závodu“. Už ho používají `test_rc_car`, `test_race_controller` a autopilot test kola. Navrhuji z něj udělat sdílený pomocný svět, aby nové testy nepsaly vlastní kopie. Čistá pravidla (jízdní model, počítání kol) zůstávají jednotkově testovaná.
- **Prahové hodnoty z měření** (srážka, smyk) jdou do testů jako pozitivní kontrola a každý test musí nejdřív selhat na současném kódu.
- **Co headless netestuje:** vykreslení, pocit z jízdy, FPS. Na to je ruční playtest s kontrolním seznamem po každé větší změně.

## Out of Scope

- Online multiplayer, editor tratí, nové modely aut a textury (obličeje na car7 a car8), vydání hry.
- Zvuk a hudba (důležité pro zábavu, ale samostatné téma).
- Převracení a kutálení aut jako v Re-Volt (čeká na rozhodnutí vlastníka).

## Further Notes

- Příčina špatných srážek a smyků byla zjištěna měřením, ne odhadem. Ladicí skript `tools/dbg/dbg_ram.gd` v repu to umí zopakovat.
- **Otevřené rozhodnutí vlastníka:** zda auta mají jít převrátit a kutálet. Dnešní koule se zamčenou rotací to neumí. Změna by vyžadovala jiné fyzikální těleso. Do té doby se s tím nepočítá.
- Vykreslení a výkon na Intel UHD 620 zůstávají neověřené v automatických testech. První ruční playtest už proběhl a hru označil za nezábavnou.
- Pořadí práce navržené po playtestu: nejdřív fyzika srážek a smyků (je to příčina nejhoršího dojmu), pak soupeři a zbraně, pak trať.
