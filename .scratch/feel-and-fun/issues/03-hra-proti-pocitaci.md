# 03: Hra proti počítači

**What to build:** V menu hráč zvolí jednoho nebo dva hráče. Na startovní mřížce stojí hráči a další auta řízená počítačem, celkem 4 až 6. Auta počítače jedou po trati, projíždějí zatáčky, nezasekávají se a vracejí se na trať, když uvíznou nebo se převrátí. HUD každého hráče ukazuje živé pořadí (například 3/6). U jednoho hráče je obrazovka celá.

**Blocked by:** 01

**Status:** ready-for-agent

- [ ] Test: závod se 4 auty počítače bez lidských hráčů dojede všech 4 přes všechny kontrolní body a vyhlásí konec závodu.
- [ ] Test: auto počítače, které uvízne (rychlost téměř nulová po dobu delší než mez), se vrátí na trať a dojede.
- [ ] Test: živé pořadí odpovídá postupu po trati (auto, které vede o kolo, je první).
- [ ] Test: menu nabízí volbu jednoho a dvou hráčů a při jednom hráči jsou na mřížce aspoň 3 auta počítače.
- [ ] Test: při jednom hráči je viewport přes celou obrazovku.
