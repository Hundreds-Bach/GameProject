# Godot 4 Game Architecture Rules (Mandatory)

These rules are **strictly enforced** for every future task, script, scene, and resource in this project. Any code or scene that violates these rules must be rejected and refactored before completion.

---

## 1. Data-Driven Design (Custom Resources)

- **All game data MUST be defined as Godot Custom Resources (`class_name ... extends Resource`) saved as `.tres` files.**
  - Items (`ItemData`), tools/weapons, consumables
  - Crafting recipes (`CraftingRecipeData` — 3×3 shaped/shapeless grid + output)
  - Resource node definitions (`GatherableData` — HP, required tool type, loot table)
  - Enemy and Boss stats (`EnemyStatsData` — HP, speed, damage, aggro radius, drops)
- **Never hard-code** item properties, crafting matrices, damage numbers, drop tables, or enemy stats directly inside gameplay scripts.
- Scripts must reference `@export var data: SomeResourceData` so designers can balance and add content purely by creating or editing `.tres` files.

---

## 2. Strict Separation of Concerns (`EventBus`)

- **Gameplay systems and UI MUST be completely decoupled** via a global `EventBus` autoload.
- **`EventBus` contains ONLY `signal` declarations.**
  - No mutable state variables.
  - No business logic or helper methods that mutate game state.
  - No node references.
- **Communication flow:**
  - Gameplay systems (Player, Inventory, Crafting, Combat, Boss) emit signals on `EventBus` when state changes (e.g., `EventBus.inventory_updated.emit(...)`, `EventBus.player_health_changed.emit(...)`, `EventBus.boss_encounter_started.emit(...)`).
  - UI scenes listen to `EventBus` signals to update visuals, and trigger player/system actions through dedicated request signals or explicit controller interfaces.
  - Gameplay scripts MUST NOT call `get_node()` into UI nodes. UI scripts MUST NOT directly reach into and mutate gameplay entities.

---

## 3. Finite State Machine (FSM)

- **Player, Regular Enemies, and Bosses MUST use an explicit Finite State Machine.**
- **Boolean flag spaghetti is strictly forbidden.** Do NOT use combinations of flags such as `is_attacking`, `is_moving`, `is_hurt`, `is_dashing`, `is_dead`, or `can_move` to gate mutually exclusive behaviors in `_physics_process()`.
- **Required FSM structure:**
  - A reusable `StateMachine` node managing `current_state: State` and `transition_to(state_name: StringName, context: Dictionary = {}) -> void`.
  - Dedicated `State` base class (`enter(context: Dictionary) -> void`, `exit() -> void`, `update(delta: float) -> void`, `physics_update(delta: float) -> void`, `handle_input(event: InputEvent) -> void`).
  - Each distinct behavior (e.g., `IdleState`, `MoveState`, `AttackState`, `HurtState`, `DeadState`, `ChaseState`, `SlamWindupState`) is its own focused script.

---

## 4. 3/4 Top-Down Standard (Stardew Valley Perspective)

All world scenes and entities MUST follow these spatial conventions:

1. **Y-Sorting Enabled:**
   - The main world entity container and any nested entity/prop groups MUST set `y_sort_enabled = true`.
   - TileMap layers that contain tall/blocking objects (or separate Y-sorted object layers) MUST also have `y_sort_enabled = true`.
2. **Origin at Feet/Base:**
   - Every entity's root node origin `(0, 0)` MUST sit at its **feet / ground contact base** (not the visual center of the sprite).
   - Offset the `Sprite2D` / `AnimatedSprite2D` upward (negative `Y`) so the bottom of the feet/trunk aligns with `(0, 0)`.
3. **Foot-Only World Collision:**
   - Solid body `CollisionShape2D` nodes MUST be placed **only at the feet/base** of characters, trees, rocks, and props.
   - Never cover the upper body, head, or tree canopy with solid movement colliders; players must be able to walk behind tall sprites naturally.
   - Separate `Area2D` hitboxes/hurtboxes may cover the visual body for combat/gathering detection, clearly isolated via dedicated collision layers/masks.
4. **Floating Motion Mode:**
   - Every `CharacterBody2D` MUST use `CharacterBody2D.MOTION_MODE_FLOATING` (`motion_mode = 1` in `.tscn` or `motion_mode = CharacterBody2D.MOTION_MODE_FLOATING` in code). Never use `MOTION_MODE_GROUNDED` for top-down movement.

---

## 5. Strict Static Typing (GDScript 2.0)

- **Every GDScript file MUST use explicit static typing throughout:**
  - Variables: `var move_speed: float = 120.0` (never untyped `var move_speed = 120.0`).
  - Constants & Exports: `@export var stats: EnemyStatsData`
  - Functions: `func apply_damage(amount: int, source: Node2D) -> void:` (always specify parameter types and return type, including `-> void`).
  - Collections: Use typed arrays (`var slots: Array[InventorySlot] = []`) wherever applicable.
  - Signals: Typed signal parameters (`signal health_changed(current: int, maximum: int)`).
- Avoid untyped `Variant` unless an engine API explicitly requires it.

---

## 6. Surgical Editing & Scope Discipline

- **Plan before editing:** Before creating or modifying any files, always list the exact files planned for creation or modification.
- **Strict scope lock:** Never modify files outside the current task's explicit scope. Do not opportunistically refactor unrelated scripts, scenes, or `project.godot`.
- **Non-destructive edits:** Make targeted, minimal changes that preserve existing logic, naming conventions, and scene structure.
- **Godot `.import` tracking:** Never add `*.import` to `.gitignore`; Godot 4 requires `.import` metadata files to be version-controlled while `.godot/` remains ignored.

---

## 7. Recommended Project Structure

Keep assets, data resources, and scripts cleanly separated:

```text
res://
├── .agent/rules/          # AI agent architecture rules
├── docs/                  # Design docs (GDD, technical specs)
├── assets/                # Sprites, tilesets, fonts, SFX
├── data/                  # Custom Resource instances (.tres)
│   ├── items/
│   ├── recipes/
│   ├── gatherables/
│   └── enemies/
└── src/                   # Scripts (.gd) and Scenes (.tscn)
    ├── autoloads/         # EventBus.gd, etc.
    ├── core/              # Reusable base classes (StateMachine, State, Hitbox/Hurtbox)
    ├── resources/         # Custom Resource class definitions (.gd)
    ├── entities/          # Player, Enemies, Boss, Gatherables
    ├── systems/           # Inventory, Crafting, Loot
    ├── world/             # Zone scenes, TileMaps
    └── ui/                # HUD, Hotbar, Inventory UI, Crafting UI, Boss Bar
```
