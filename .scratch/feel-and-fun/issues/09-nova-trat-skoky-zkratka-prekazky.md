# 09: Nová trať se skoky, zkratkou a překážkami

**What to build:** Trať má několik skoků z rampy, zkratku přes nábytek a hračky, kterou se vyplatí zkusit, ale nemusí vyjít, a pohyblivé překážky (například kutálející se koule nebo posouvající se kostky), které narušují jízdu. Kolem trati je víc vybavení, aby místo vypadalo jako herna. Auta počítače umí jet hlavní trasou i zkratkou.

**Blocked by:** 01, 03

**Status:** ready-for-agent

- [ ] Test: auto jedoucí rychlostí aspoň 10 m/s přes rampu se zvedne nad silnici a bezpečně dosedne (neuvízne, nepropadne se).
- [ ] Test: autopilot projede celé kolo i s kontrolními body přes skoky.
- [ ] Test: auto, které vyjede zkratkou, nezíská kolo, pokud vynechá kontrolní body, a získá ho, když je splní.
- [ ] Test: pohyblivá překážka odhodí auto, které do ní narazí, a trať zůstane průjezdná po celé kolo.
- [ ] Test: všechna auta počítače dojedou kolo na nové trati.
