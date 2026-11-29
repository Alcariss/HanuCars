# Duplo Racer — design (schváleno uživatelem 2026-11-29)

## Záměr
Domácí závodní hra inspirovaná Re-Volt (RC auta, hravé prostředí, pickupy), kde jezdí auta z Lega Duplo, která uživatel nafotil a my je namodelovali. Hraje se doma s kamarády na jednom počítači (split screen). Nic se nevydává ani neprodává.

## Cíle
- Hratelná vertikální řez: jedna trať, 7 aut k výběru, 2 hráči split screen, závod na 3 kola s měřením času a kontrolními body.
- RC pocit z jízdy: rychlé zrychlení, drift, lehké převrácení, auto se vrací na trať.
- Modely aut z `~/projects/duplo-cars/out/*.glb` se používají přímo.

## Ne-cíle (zatím)
- Online multiplayer, vydání hry, editor tratí, převzetí kódu nebo assetů Re-Volt.
- Pickupy, další tratě, soupeři řízení počítačem jsou až po první hratelné verzi.

## Anti-cíle
- Hra, která vypadá jako kopie Re-Volt z původních souborů. Prostředí je vlastní.
- Realistická fyzika vozidel, která se špatně ladí. Důležitý je pocit, ne realismus.

## Omezení
- Nástroje: Godot 4 (stáhnout přenosnou binárku do `~/.local`, sudo nejde), GDScript.
- Stroj: jen Intel UHD 620, takže jednoduché materiály a stíny, cíl 60 FPS při split screenu.
- Modely: osa Y nahoru, auto jede v +Z, měřítko v metrech (auta mají asi 6–11 cm), kola jsou uzly `wheel_FL/FR/RL/RR`. Barvy jsou PBR materiály.

## Přístupy
1. **Vlastní hra v Godotu (zvoleno).** Plná kontrola, čisté právně i technicky, modely jdou přímo.
2. Mod pro RVGL: auta jako add-on. Hra zůstává Re-Volt, vyžaduje původní soubory, není to naše hra.
3. Fork enginu RVGL: zdrojáky enginu se nepodařilo potvrdit, zůstávají práva k původním assetům.

## Rozhodnutí
- **Fyzika aut:** jedna `RigidBody3D` koule jako pohonné těleso, model se naklání podle normály povrchu. `VehicleBody3D` se nepoužije (dokumentace ho nedoporučuje pro arkádu).
- **Měřítko ve hře:** auta se zvětší na rozumnou velikost scény (konstanta v jednom místě), rozměry modelů se nemění.
- **První trať:** vlastní, obří domácnost nebo dětský pokoj v duchu „Toys in the Hood“. Trať je ze základních tvarů, bez cizích textur.
- **Split screen:** dva `SubViewport` vedle sebe, každý s vlastní kamerou. Ovládání: hráč 1 klávesnice, hráč 2 gamepad nebo druhá sada kláves.

## Zbývá na stavitele
- Přesné ladění jízdy (zrychlení, tření, převrácení, obnova polohy).
- Tvar trati, kontrolní body, UI časů a výběru auta.
- Zpracování modelů v enginu (zjednodušení kolizí, stíny).
- Jak zacházet se známými nedokonalostmi modelů: car4 má 28 860 trojúhelníků, hák a drážky kol jsou zjednodušené, car7 a car8 nemají potisk obličeje.
