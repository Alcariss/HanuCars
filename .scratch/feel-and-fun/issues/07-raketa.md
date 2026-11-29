# 07: Raketa

**What to build:** Zbraň „raketa“ vyletí dopředu a letí po trati k nejbližšímu autu před hráčem. Zasažené auto je odhozeno jako při výbuchu. Pokud před hráčem žádné auto není, raketa doletí na konec dosahu a zmizí.

**Blocked by:** 04

**Status:** partial — shield criterion waits for ticket 05 (a skipped placeholder test exists, must become a real test)

- [ ] Test: raketa vystřelená za autem, které jede před hráčem, ho zasáhne.
- [ ] Test: bez cíle před hráčem raketa po dosahu zmizí a nikoho nezasáhne.
- [ ] Test: raketa nezasáhne majitele.
- [ ] Test: auto se štítem raketu přežije a štít zmizí.
