# Game Design Document — Ancient Survival (Vertical Slice)

## 1. High-Level Concept

- **Genre:** 2D Pixel Art 3/4 Top-Down Open-World Survival & Action-Crafting
- **Perspective:** 3/4 Top-Down (Stardew Valley style) with strict Y-Sorting
- **Theme:** Ancient World — overgrown megalithic ruins, primordial forests, stone-and-bronze crafting, and awakened ancient guardians
- **Engine:** Godot 4 (GDScript)

### Core Gameplay Loop (Vertical Slice)

1. **Explore** the Ancient Forest clearing and surrounding ruin trails.
2. **Gather** natural resources (chop trees for wood, mine rocks for stone and ancient shards).
3. **Manage** items in the Inventory and equip tools/weapons via the Hotbar.
4. **Craft** upgraded tools, weapons, and healing items on a Minecraft-style 3x3 Crafting Table.
5. **Fight** roaming regular enemies to gather rare drops and test combat mechanics.
6. **Challenge & Defeat** the Ancient Boss guarding the ruined sanctuary to complete the Vertical Slice.

---

## 2. Vertical Slice Scope

The Vertical Slice proves the end-to-end loop in one compact, playable slice.

### 2.1 World: Ancient Forest Zone (1 Small Zone)

- **Layout:** A single hand-crafted map (~64×64 to 96×96 tiles at 16×16 px per tile) divided into three connected landmarks:
  1. **Starter Clearing:** Safe spawn area with basic twigs/pebbles, a few trees/rocks, and space to place or use a Crafting Table.
  2. **Overgrown Woods:** Denser resource nodes (trees, boulders, ancient ore outcrops) patrolled by regular enemies.
  3. **Sunken Sanctuary (Boss Arena):** An ancient stone-ringed clearing at the far end of the zone where the Ancient Boss awakens.
- **Visual & Spatial Standard:**
  - 3/4 top-down pixel art with crisp nearest-neighbor filtering.
  - World entities (player, trees, rocks, crafting table, enemies, boss, dropped items) share Y-sorted rendering so characters naturally walk in front of and behind tall trunks, ruins, and creatures.
  - Solid boundaries (cliffs, dense ancient walls, water) enclose the playable zone cleanly.

### 2.2 Player & Movement

- **8-Directional Movement:** Smooth, normalized movement in 8 directions (`W/A/S/D` or Arrow keys) using `CharacterBody2D` in `MOTION_MODE_FLOATING`.
- **Facing & Animation:** 4-way or 8-way directional facing (minimum 4 cardinal sprite directions: Down, Up, Left, Right) for Idle, Walk, Gather/Attack, Hurt, and Death states.
- **Core Stats:** Health (HP), Movement Speed, Attack/Tool Swing cooldown, and brief invulnerability frames (i-frames) on hit.
- **Interaction & Combat:**
  - Primary Action (Left Click / Action Key): Use currently selected Hotbar item (swing axe/pickaxe/sword, consume food/potion, or interact).
  - Secondary Action / Interact (`E` or Right Click): Open Crafting Table, pick up or interact with world objects.
  - Quick Dodge/Dash (optional stretch for Vertical Slice if needed for boss readability; otherwise standard movement speed tuned to dodge telegraphs).

### 2.3 Resource Gathering

- **Gatherable Nodes:**
  - **Ancient Pine / Oak Trees:** Chopped with hands (slow/low yield) or an Axe (fast/full yield). Drops `Wood` and `Plant Fiber` / `Stick`.
  - **Mossy Rocks & Rune Boulders:** Mined with a Pickaxe. Drops `Stone` and `Ancient Shard`.
- **Feedback:**
  - Each node has HP, hit flash/shake feedback, and breaks into physical world item pickups that can be collected into the player's inventory.
  - Tool tier/type determines damage efficiency against matching node types (e.g., Axe bonus vs. Trees, Pickaxe bonus vs. Rocks).

### 2.4 Inventory & Hotbar

- **Inventory:** Fixed-slot grid (e.g., 20–24 slots) supporting item stacking (up to each item's `max_stack`), drag-and-drop / click-to-move, splitting stacks, and tooltip inspection.
- **Hotbar:** Bottom HUD bar (e.g., 6–8 slots) mapped to number keys (`1`–`8`) and mouse wheel scroll.
- **Item Categories (Data-Driven):**
  - **Resources:** Wood, Stick, Stone, Ancient Shard, Monster Essence, Herb.
  - **Tools:** Wooden Axe, Wooden Pickaxe, Stone Axe, Stone Pickaxe.
  - **Weapons:** Wooden Club / Stone Sword / Relic Blade.
  - **Consumables:** Forest Berry, Ancient Tonic (restores HP).
  - **Placeables:** Crafting Table.

### 2.5 Crafting Table (3×3 Grid)

- **Minecraft-Style 3×3 Grid:**
  - Interacting with a Crafting Table opens the Inventory alongside a 3×3 input grid and a single output slot.
  - Supports **shaped** recipes (exact relative pattern match within the 3×3 grid, allowing pattern offset) and **shapeless** recipes (matching required ingredients regardless of position).
  - Clicking the output slot consumes 1 set of input ingredients and gives the crafted item to the cursor/inventory.
- **Vertical Slice Progression Chain:**
  - Gather `Wood` → craft `Planks` / `Sticks` → craft `Crafting Table` (or use starter Crafting Table) → craft `Wooden Pickaxe` → mine `Stone` & `Ancient Shards` → craft `Stone Sword`, `Stone Tools`, and `Ancient Tonic` → fight Boss.

### 2.6 Enemies (1 Regular Enemy)

- **Mossback Stalker** (Ancient Forest Creature)
  - **Role:** Roams the Overgrown Woods, tests basic melee combat, and drops `Monster Essence` (used for stronger gear/tonics).
  - **FSM States:** `Idle`, `Wander`, `Chase`, `Windup`, `Attack`, `Hurt`, `Dead`.
  - **Behavior:** Patrols/wanders near its spawn area; detects player within aggro radius, chases, telegraphs a short lunge/bite (`Windup`), strikes (`Attack`), and returns to patrol if the player disengages far away.

### 2.7 Ancient Boss (1 Boss)

- **Elder Stone Guardian** (Protector of the Sunken Sanctuary)
  - **Role:** Climax of the Vertical Slice; requires crafted stone/relic gear and healing items to defeat reliably.
  - **Arena:** Awakens when the player enters the Sunken Sanctuary (displays a Boss Health Bar via UI signals).
  - **FSM States:** `Dormant`, `Awaken`, `Idle`, `Chase`, `SlamWindup`, `SlamAttack`, `ChargeWindup`, `ChargeAttack`, `Staggered`, `Dead`.
  - **Phases:**
    - **Phase 1 (100%–50% HP):** Alternates between pursuing the player, a telegraphed ground **Slam** (radial AoE shockwave), and a telegraphed **Stone Charge** across the arena.
    - **Phase 2 (<50% HP):** Faster attack cadence, shorter windup recovery, and double-slam or enraged charge patterns.
  - **Victory Condition:** Defeating the Elder Stone Guardian drops the `Ancient Heart` relic and triggers the Vertical Slice completion banner.

---

## 3. Controls Summary

| Input | Action |
| --- | --- |
| `W / A / S / D` or Arrow Keys | 8-directional movement |
| `Left Click` / `Space` | Use equipped Hotbar item (gather / attack / consume) |
| `E` / `Right Click` | Interact (open Crafting Table, pick up) |
| `I` / `Tab` | Toggle Inventory screen |
| `1`–`8` / `Mouse Wheel` | Select Hotbar slot |
| `Esc` | Close active UI panel / Pause |

---

## 4. Explicit Non-Goals (Out of Scope for Vertical Slice)

To keep the Vertical Slice focused and shippable, the following are **excluded** until after the slice is complete:

- Infinite procedural world generation or multiple biomes
- Save/Load file persistence
- Day/night cycle, weather, hunger/thirst meters
- Farming, animal husbandry, or NPC dialogue/quests
- Multiplayer / networking
- Full audio soundtrack (basic placeholder SFX only when polishing)

---

## 5. Vertical Slice Definition of Done

The Vertical Slice is complete when a player can in one continuous session:

1. Move in 8 directions around the Ancient Forest with accurate 3/4 top-down Y-Sorting and foot-based collisions.
2. Chop trees and mine rocks to collect resource pickups into the Inventory and Hotbar.
3. Open a Crafting Table, arrange items in the 3×3 grid to craft at least a Pickaxe, a Sword, and a healing item.
4. Fight and defeat a Mossback Stalker using FSM-driven combat.
5. Enter the Sunken Sanctuary, fight the Elder Stone Guardian across both phases, and defeat it to receive the victory state.
