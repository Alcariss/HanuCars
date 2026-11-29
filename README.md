# Duplo Racer

Domácí závodní hra inspirovaná Re-Volt s auty z Lega Duplo, která jsou namodelovaná z fotek
(`~/projects/duplo-cars`). Dva hráči, rozdělená obrazovka, trať „obývák“, 3 kola.

## Spuštění
```
tools/install_godot.sh                       # jednou: stáhne Godot do ~/.local/opt/godot (bez sudo)
~/.local/opt/godot/godot --path .            # hra (výběr aut → závod)
tools/test.sh [filtr-souboru]                # testy bez displeje
tools/sync_cars.sh                           # znovu zkopíruje modely z ~/projects/duplo-cars/out
```

## Ovládání
| | Hráč 1 | Hráč 2 |
|---|---|---|
| plyn / brzda | W / S | ↑ / ↓ nebo pravý/levý spoušť na gamepadu |
| zatáčení | A / D | ← / → nebo levá páčka |
| ruční brzda | mezerník | pravý Ctrl nebo X |
| vrátit auto | R | Enter nebo Y |

Výběr aut: P1 A/D a mezerník, P2 ←/→ a Enter. Oba mohou vybrat stejné auto.

## Co je ověřeno a co ne
- Logika (jízdní model, kola, kontrolní body, závod, rozložení obrazovky, výběr aut) má automatické testy.
- Autopilot v testu projede celé kolo na trati přes všechny kontrolní body.
- **Neověřeno na reálném displeji:** vykreslení split screenu, vzhled HUD, pocit z jízdy a snímky za sekundu na Intel UHD 620.
  Na stroji není virtuální displej, takže se to nepodařilo změřit. První spuštění by mělo ověřit hlavně:
  zobrazení obou polovin obrazovky, ladění jízdy (`scripts/drive_model.gd`, `scripts/rc_car.gd`) a plynulost
  s nejtěžším modelem car4 (≈29 000 trojúhelníků; obě poloviny obrazovky vykreslují celý svět).
- Pokud je FPS pod 60: vypnout stíny (už jsou vypnuté), snížit rozlišení viewportů nebo zjednodušit model car4 (`GameConfig.GAME_SCALE` velikost nemění cenu vykreslení).

## Známé nedokonalosti modelů
car4 je hladké tělo s velkým počtem trojúhelníků; háky a drážky v kolech jsou zjednodušené; car7 a car8 nemají potisk obličeje.
