# Duplo Racer Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Hratelný řez hry: jedna trať, 7 Duplo aut k výběru, 2 hráči split screen, závod na 3 kola s časy a kontrolními body.

**Architecture:** Godot 4 projekt v GDScriptu. Čistá logika (jízdní model, počítání kol, rozdělení obrazovky, katalog aut) je v malých třídách bez závislosti na scéně a testuje se headless. Auto je `RigidBody3D` koule s modelem, který se naklání podle povrchu. Scény (trať, závod, výběr) jen skládají tyto třídy.

**Tech Stack:** Godot 4.x stable (portable binárka v `~/.local/opt/godot`, bez sudo), GDScript, `.glb` modely z `~/projects/duplo-cars/out/`.

**Spec:** `docs/superpowers/specs/2026-11-29-duplo-racer-design.md`

## Global Constraints

- Hra je domácí, split screen na jednom počítači pro 2 hráče; žádný online multiplayer, žádné vydání.
- Žádné soubory, kód ani assety z Re-Volt; trať a prostředí jsou vlastní, ze základních tvarů.
- Modely: osa Y nahoru, auto jede v +Z, měřítko v metrech (auta ~6–11 cm), kola jsou uzly `wheel_FL`, `wheel_FR`, `wheel_RL`, `wheel_RR` s `_tyre` a `_hub` uzly (např. `wheel_FL_tyre`).
- Fyzika: jedna `RigidBody3D` koule jako pohon, `VehicleBody3D` se nepoužije.
- Měřítko aut ve hře: jedna konstanta `GAME_SCALE` v `scripts/game_config.gd`.
- Stroj: Intel UHD 620 bez GPU ovladače NVIDIA, cíl 60 FPS při split screenu; jednoduché materiály a stíny.
- Ovládání: hráč 1 klávesnice (WASD + mezerník), hráč 2 gamepad, pokud není připojen, šipky + pravý Ctrl.
- Testy se spouští headless: `~/.local/opt/godot/godot --headless --path . -s tests/run_tests.gd` (konec s kódem 1 při chybě).

## Review Focus

- Auto spadne mimo trať nebo vyletí z mapy: za 3 s se vrátí na poslední kontrolní bod.
- Auto se převrátí na střechu: ručně i automaticky se obnoví do polohy kolama dolů.
- Jízda zpět nebo přeskočení kontrolních bodů nesmí dát kolo.
- Oba hráči vyberou stejné auto: obě instance fungují nezávisle.
- Gamepad není připojen nebo se odpojí během jízdy: hráč 2 dál ovládá klávesnicí.
- Model nemá některý uzel kola (chyba v GLB): načtení selže s jasnou chybou, ne tichým pádem.
- Změna velikosti okna nebo jiný poměr stran: viewporty zůstanou rozdělené přesně napůl.
- Vstup před koncem odpočtu: auto se nesmí rozjet.

---

### Task 1: Projekt, Godot a katalog aut

**Files:**
- Create: `project.godot`, `scripts/game_config.gd`, `scripts/car_catalog.gd`, `tests/run_tests.gd`, `tests/t.gd`, `tests/test_car_catalog.gd`, `tools/install_godot.sh`, `tools/sync_cars.sh`, `assets/cars/*.glb`, `.gitignore`

**Interfaces:**
- Produces: `GameConfig.GAME_SCALE: float` (const, výchozí 12.0), `GameConfig.LAPS := 3`.
- Produces: `CarCatalog.IDS: Array[String]` (`["car2","car3","car4","car6","car7","car8","car9"]`), `CarCatalog.model_path(id: String) -> String`, `CarCatalog.instantiate(id: String) -> Node3D` (škálovaný o `GAME_SCALE`; vyvolá chybu, pokud chybí kterýkoli ze 4 uzlů `wheel_XX_tyre` nebo `wheel_XX_hub`), `CarCatalog.WHEEL_NAMES := ["wheel_FL","wheel_FR","wheel_RL","wheel_RR"]`.
- Produces: testovací helper `T` s `eq(actual, expected, msg)` a `ok(cond, msg)`; runner načte všechny `tests/test_*.gd`, zavolá každou metodu `test_*` a vrátí kód 1 při jakémkoli selhání.

- [ ] **Step 1: Stáhnout Godot** — `tools/install_godot.sh` stáhne aktuální stabilní linuxovou binárku z oficiálních GitHub releases godotengine/godot do `~/.local/opt/godot/godot` a vypíše verzi. Spustit; ověřit `godot --version`.
- [ ] **Step 2: Zkopírovat modely** — `tools/sync_cars.sh` zkopíruje `~/projects/duplo-cars/out/car{2,3,4,6,7,8,9}.glb` do `assets/cars/`.
- [ ] **Step 3: Napsat selhávající test** — `test_car_catalog.gd`: `test_all_ids_have_files` (každé `model_path` existuje), `test_every_car_has_four_wheels` (po `instantiate` existují všechny `WHEEL_NAMES` + `_tyre` a `_hub`), `test_scale_applied` (AABB výšky car9 je v rozmezí `0.109 * GAME_SCALE ± 5 %`), `test_missing_wheel_reports_error` (instancovat uměle poškozenou scénu bez `wheel_RR_tyre` → vrátí `null` a chyba je zaznamenána).
- [ ] **Step 4: Spustit test** — Expected: FAIL (`CarCatalog` neexistuje).
- [ ] **Step 5: Implementovat** `CarCatalog` a `GameConfig` podle signatur výše; načítání přes `load(path).instantiate()`.
- [ ] **Step 6: Spustit testy** — Expected: PASS, exit 0.
- [ ] **Step 7: Commit** `chore: godot project, car catalog and test runner`

### Task 2: Jízdní model (čistá logika)

**Files:**
- Create: `scripts/drive_model.gd`, `tests/test_drive_model.gd`

**Interfaces:**
- Produces: `DriveModel.MAX_SPEED := 14.0` (m/s ve světě hry), `DriveModel.engine_force(throttle: float, speed: float) -> float` (0 při `speed >= MAX_SPEED`, lineárně klesá, záporný throttle brzdí/couvá), `DriveModel.steer_angle(steer_input: float, speed: float) -> float` (radiány, se rychlostí klesá, max ±0.6 při stání), `DriveModel.lateral_grip(speed: float, handbrake: bool) -> float` (0..1, při ruční brzdě klesne na ≤ 0.3).

- [ ] **Step 1: Test** — `test_engine_force_zero_at_max_speed`, `test_engine_force_positive_when_slow`, `test_reverse_when_negative_throttle_and_stopped`, `test_steer_decreases_with_speed` (|angle(1,0)| > |angle(1,MAX_SPEED)|), `test_steer_is_symmetric`, `test_handbrake_reduces_grip`.
- [ ] **Step 2: Spustit** — Expected: FAIL.
- [ ] **Step 3: Implementovat** `DriveModel` jako statické funkce; hodnoty ladit jen tak, aby testy prošly.
- [ ] **Step 4: Spustit** — Expected: PASS.
- [ ] **Step 5: Commit** `feat: drive model`

### Task 3: Auto (RigidBody koule + model)

**Files:**
- Create: `scripts/rc_car.gd`, `scenes/rc_car.tscn`, `tests/test_rc_car.gd`

**Interfaces:**
- Consumes: `CarCatalog.instantiate`, `CarCatalog.WHEEL_NAMES`, `DriveModel.*`, `GameConfig.GAME_SCALE`.
- Produces: `class_name RcCar extends RigidBody3D` s metodami `setup(car_id: String) -> void`, `set_input(throttle: float, steer: float, handbrake: bool) -> void`, `speed() -> float`, `is_upright() -> bool`, `reset_to(t: Transform3D) -> void` (nuluje rychlosti, srovná do polohy kolama dolů), `lock() -> void` / `unlock() -> void` (blokují pohon, nezastavují fyziku), `signal flipped`. Pokud `throttle`/`steer` mimo ⟨-1,1⟩, ořízne se. Model se po jízdě otáčí podle normály povrchu (raycast dolů); kola se točí podle rychlosti, přední zatáčejí.

- [ ] **Step 1: Test** — v headless scéně s podlahou: `test_accelerates_forward` (po 60 fyzikálních krocích s `throttle=1` je `speed() > 1`), `test_speed_capped` (po 600 krocích `speed() <= MAX_SPEED * 1.05`), `test_input_clamped` (`throttle=5` se chová jako 1), `test_reset_clears_velocity`, `test_flip_detected_emits_signal` (otočit o 180° kolem Z, po krocích signál `flipped`), `test_no_input_while_locked` (`lock()` blokuje pohon, `unlock()` ho povolí).
- [ ] **Step 2: Spustit** — Expected: FAIL.
- [ ] **Step 3: Implementovat** `RcCar` (koule poloměr úměrný `GAME_SCALE`, nízké těžiště, `angular_damp`, model jako potomek nesledující rotaci koule). Pohon silou ve směru modelu, boční tření podle `lateral_grip`.
- [ ] **Step 4: Spustit** — Expected: PASS.
- [ ] **Step 5: Ručně ověřit** — jednoduchá zkušební scéna (`scenes/dev_drive.tscn`): jízda, zatáčení, drift, převrácení; zkontrolovat, že všech 7 aut jede stejně dobře.
- [ ] **Step 6: Commit** `feat: rc car with sphere physics`

### Task 4: Počítání kol

**Files:**
- Create: `scripts/lap_tracker.gd`, `tests/test_lap_tracker.gd`

**Interfaces:**
- Produces: `class_name LapTracker extends RefCounted`; `_init(checkpoint_count: int, laps: int)`; `pass_checkpoint(index: int, time: float) -> void`; `current_lap -> int` (od 1); `finished -> bool`; `lap_times -> Array[float]`; `best_lap() -> float`. Pravidlo: index 0 je cíl; kolo se započítá jen při průjezdu 0 po průjezdu všech ostatních v pořadí.

- [ ] **Step 1: Test** — `test_full_lap_counts`, `test_skipping_checkpoint_does_not_count`, `test_reverse_order_does_not_count`, `test_repeated_checkpoint_ignored`, `test_race_finishes_after_laps`, `test_lap_times_recorded`, `test_best_lap`, `test_passing_after_finish_is_ignored`.
- [ ] **Step 2: Spustit** — Expected: FAIL.
- [ ] **Step 3: Implementovat** `LapTracker` jako stavový automat.
- [ ] **Step 4: Spustit** — Expected: PASS.
- [ ] **Step 5: Commit** `feat: lap tracker`

### Task 5: Trať (domácnost)

**Files:**
- Create: `scripts/track_builder.gd`, `scenes/track_livingroom.tscn`, `tests/test_track_builder.gd`

**Interfaces:**
- Produces: `TrackBuilder.build(waypoints: Array[Vector3], width: float) -> Node3D` (silnice, zábrany, `Area3D` kontrolní body s metadaty `index`), `TrackBuilder.checkpoint_count(root: Node3D) -> int`, `TrackBuilder.start_transforms(root: Node3D, count: int) -> Array[Transform3D]`, `TrackBuilder.nearest_checkpoint_transform(root: Node3D, index: int) -> Transform3D`. Signál `checkpoint_passed(index, body)` na kořeni.

- [ ] **Step 1: Test** — `test_checkpoint_count_matches_waypoints`, `test_start_transforms_are_unique_and_on_road`, `test_closed_loop_last_connects_to_first`, `test_rejects_fewer_than_3_waypoints`.
- [ ] **Step 2: Spustit** — Expected: FAIL.
- [ ] **Step 3: Implementovat** `TrackBuilder`; první trať má asi 12 bodů v uzavřené smyčce, kolem ní nábytek z krabic a válců a neviditelné zdi, ať auto nevypadne. Vzít jen základní tvary a materiály.
- [ ] **Step 4: Spustit** — Expected: PASS.
- [ ] **Step 5: Ručně ověřit** — projet celou trať jedním autem, nikde se neuvíznout; zdokumentovat případné slepé úhly.
- [ ] **Step 6: Commit** `feat: living room track`

### Task 6: Průběh závodu

**Files:**
- Create: `scripts/race_controller.gd`, `scenes/race.tscn`, `tests/test_race_controller.gd`

**Interfaces:**
- Consumes: `LapTracker`, `RcCar`, `TrackBuilder`, `GameConfig.LAPS`.
- Produces: `class_name RaceController extends Node` s `start(players: Array[RcCar]) -> void`, signály `countdown_tick(n: int)`, `race_started`, `lap_completed(player: int, time: float)`, `player_finished(player: int, place: int, total: float)`, `race_over`. Během odpočtu jsou auta `lock()`ovaná. Auto mimo trať nebo níž než `kill_y` se po 3 s vrátí na poslední kontrolní bod; převrácené auto se po 2 s obnoví.

- [ ] **Step 1: Test** — `test_cars_locked_during_countdown`, `test_race_started_after_countdown`, `test_out_of_bounds_car_is_reset_to_last_checkpoint`, `test_flipped_car_is_recovered`, `test_race_over_when_all_finish`, `test_places_assigned_in_finish_order`.
- [ ] **Step 2: Spustit** — Expected: FAIL.
- [ ] **Step 3: Implementovat** `RaceController`; čas řídit přes `_physics_process`, ne přes reálné hodiny (kvůli testům).
- [ ] **Step 4: Spustit** — Expected: PASS.
- [ ] **Step 5: Commit** `feat: race controller`

### Task 7: Ovládání a split screen

**Files:**
- Create: `scripts/input_setup.gd`, `scripts/split_screen.gd`, `scenes/main.tscn`, `tests/test_split_screen.gd`, `tests/test_input_setup.gd`

**Interfaces:**
- Produces: `InputSetup.install() -> void` (akce `p1_throttle`, `p1_brake`, `p1_left`, `p1_right`, `p1_handbrake`, `p1_reset`, totéž `p2_*`), `InputSetup.axes(player: int) -> Dictionary` (`{throttle, steer, handbrake}`), `InputSetup.p2_uses_gamepad() -> bool`.
- Produces: `class_name SplitScreen extends Control`, `add_player(index: int, car: RcCar) -> void` (vlastní `SubViewport` a kamera sledující auto), `layout(window_size: Vector2i) -> Array[Rect2]` (dva obdélníky přesně napůl; liché šířky: levý o 1 px širší).

- [ ] **Step 1: Test** — `test_layout_halves_even_width`, `test_layout_odd_width_covers_whole_window`, `test_layout_rectangles_do_not_overlap`, `test_axes_keyboard_p1`, `test_p2_falls_back_to_keyboard_without_gamepad`, `test_two_cars_same_id_independent` (dva `RcCar` stejného `car_id` mají různé uzly a jeden nehýbe druhým).
- [ ] **Step 2: Spustit** — Expected: FAIL.
- [ ] **Step 3: Implementovat** podle signatur; kamera sleduje auto zpoza s vyhlazením; `main.tscn` spojí trať, závod a dva viewporty.
- [ ] **Step 4: Spustit** — Expected: PASS.
- [ ] **Step 5: Ručně ověřit** — spustit `main.tscn`, ověřit, že oba hráči jedou nezávisle; změnit velikost okna.
- [ ] **Step 6: Commit** `feat: split screen and input`

### Task 8: Výběr aut, HUD a ověření výkonu

**Files:**
- Create: `scenes/car_select.tscn`, `scripts/car_select.gd`, `scripts/hud.gd`, `tests/test_car_select.gd`

**Interfaces:**
- Consumes: `CarCatalog.IDS`, `RaceController` signály.
- Produces: `CarSelect` s `selection_for(player: int) -> String` a signálem `confirmed(p1_id: String, p2_id: String)`; oba hráči mohou zvolit stejné auto. `Hud` zobrazuje odpočet, číslo kola, čas a pořadí pro svůj viewport.

- [ ] **Step 1: Test** — `test_defaults_are_first_two_cars`, `test_same_car_allowed_for_both`, `test_navigation_wraps_around`, `test_confirm_emits_both_ids`.
- [ ] **Step 2: Spustit** — Expected: FAIL.
- [ ] **Step 3: Implementovat** výběr (otáčející se náhled modelu) a HUD.
- [ ] **Step 4: Spustit testy** — Expected: PASS.
- [ ] **Step 5: Změřit výkon** — hrát celý závod ve dvou na tomto stroji; zaznamenat FPS (`Engine.get_frames_per_second()`) s car4 jako nejtěžším modelem. Pokud < 60 FPS, snížit stíny a rozlišení viewportů a uvést změnu v README.
- [ ] **Step 6: Commit** `feat: car select, hud and perf check`
