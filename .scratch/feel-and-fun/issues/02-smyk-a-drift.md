# 02: Smyk a drift

**What to build:** Auto se při zatáčení ve velké rychlosti a s ruční brzdou smýká. Smyk trvá znatelnou chvíli i po uvolnění ruční brzdy, dá se řídit a přilnavost se vrací postupně, ne skokem. Volitelně krátké turbo po dlouhém smyku.

**Blocked by:** 01 (sdílí model tření a přilnavosti)

**Status:** ready-for-agent

- [ ] Test: auto jedoucí rychlostí aspoň 10 m/s s ruční brzdou a plným zatočením má po 0,3 s měřitelnou boční složku rychlosti oproti směru jízdy. Test nejdřív selže na dnešním kódu.
- [ ] Test: po uvolnění ruční brzdy boční rychlost klesá postupně a po 0,5 s je pořád větší než nula, ne okamžitě vynulovaná.
- [ ] Test: bez ruční brzdy a při pomalé jízdě se auto nesmýká (boční rychlost zanedbatelná).
- [ ] Test: při smyku jde auto dál řídit (zatáčením se mění směr jízdy).
- [ ] (Volitelně) Test: po smyku delším než zvolená mez dostane auto krátký nárůst rychlosti.
