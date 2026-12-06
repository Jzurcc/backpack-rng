# Deep Research Study: Deckbuilding Autobattlers, Strategy Hero Builders & Placement-Based Item/Synergy Systems

> **Purpose:** Reference architecture and game design synthesis for building a deep, replayable, Roblox-native strategy autobattler / item-placement hero builder. All game-specific mechanics in this report are verified against current documentation, wikis, and design analyses.

---

## Table of Contents

1. [Core Reference Games Deep-Dive](#1-core-reference-games-deep-dive)
   - [1.1 The Bazaar (Tempo Storm)](#11-the-bazaar-tempo-storm)
   - [1.2 Backpack Battles (PlayWithFurcifer) — Item & Combat Engine Focus](#12-backpack-battles-playwithfurcifer--item--combat-engine-focus)
   - [1.3 Turnbound (1TK / Gambit Digital)](#13-turnbound-1tk--gambit-digital)
   - [1.4 Adjacent Pillars: Super Auto Pets, Teamfight Tactics, Balatro & Slay the Spire](#14-adjacent-pillars-super-auto-pets-teamfight-tactics-balatro--slay-the-spire)
2. [Exhaustive Taxonomy of Autobattler & Item Placement Mechanics](#2-exhaustive-taxonomy-of-autobattler--item-placement-mechanics)
   - [2.1 Board & Slot Geometry](#21-board--slot-geometry)
   - [2.2 Combat Resolution Models](#22-combat-resolution-models)
   - [2.3 Trigger & Synergy Architecture](#23-trigger--synergy-architecture)
   - [2.4 Economy, Drafting & Progression Loops](#24-economy-drafting--progression-loops)
   - [2.5 Hero / Class Identity & Meta-Progression](#25-hero--class-identity--meta-progression)
3. [Translating Autobattler & Placement Depth to Roblox](#3-translating-autobattler--placement-depth-to-roblox)
   - [3.1 Asynchronous PvP Ghosts on Roblox (MemoryStore + DataStore)](#31-asynchronous-pvp-ghosts-on-roblox-memorystore--datastore)
   - [3.2 Deterministic, Server-Authoritative Combat Simulation](#32-deterministic-server-authoritative-combat-simulation)
   - [3.3 Session Length, Mobile Ergonomics & Pacing for Roblox Audiences](#33-session-length-mobile-ergonomics--pacing-for-roblox-audiences)
   - [3.4 Bridging RNG Dopamine with Tactical Buildcrafting](#34-bridging-rng-dopamine-with-tactical-buildcrafting)
4. [Actionable Options Matrix & Architectural Recommendation](#4-actionable-options-matrix--architectural-recommendation)
   - [4.1 Comparative Architecture Matrix](#41-comparative-architecture-matrix)
   - [4.2 Trade-Off Deep-Dive & Recommendation for Roblox](#42-trade-off-deep-dive--recommendation-for-roblox)

---

## 1. Core Reference Games Deep-Dive

### 1.1 The Bazaar (Tempo Storm)

**The Bazaar** is an asynchronous, real-time cooldown-based hero-builder where players draft items and passive skills across a multi-day galactic marketplace run, assembling a 1D linear engine that battles PvE monsters and other players' saved ghost boards.

#### Board Geometry & Item Sizing
- **Dynamic 1D Linear Mat (Up to 10 Slots):** Players begin runs with a smaller active board that expands dynamically as their hero gains XP and levels up (scaling from **6 -> 8 -> 10 slots** wide), alongside an off-board stash for holding economic, transform, or pivot items.
- **Three Item Footprints:**
  - **Small (1 slot):** Fast cooldowns, cheap triggers, utility/haste/charge enablers, and synergy glue.
  - **Medium (2 horizontal slots):** Bread-and-butter scaling engines, hybrid weapons, and mid-size shields.
  - **Large (3 horizontal slots):** High-impact "build-around" anchor pieces or win conditions that dictate the rest of the board's composition.
- **Positional Significance in 1D:** Even on a single horizontal strip, positioning creates meaningful tactical decisions: adjacency triggers (*"when an adjacent item is used..."*, *"items to the left/right of this..."*), slot-specific buffs (e.g., Jules's Heated/Chilled slots), and item-size constraints create constant trade-offs between fitting one Large anchor versus three Small trigger-spam pieces.

#### Hero Asymmetry
Each hero carries an exclusive item pool, unique passive skills, and distinct mechanical identity:
- **Vanessa:** Swashbuckling pirate focused on aggressive weapons, rapid-fire **Ammo** mechanics (items that stop charging once ammo is depleted until reloaded or combat ends), multi-weapon burst, Crit, and Aquatic synergies.
- **Pygmalien:** Merchant/economic juggernaut scaling **Gold**, item sell values, **Max HP**, **Shields**, and **Heal** engines into overwhelming late-game survivability.
- **Dooley:** Tech/automaton hero built around a central **Core** item and automated companion/friend triggers, heavily favoring Small items and rapid positional charge chains.
- **Mak:** Alchemist/mystic built around **Reagents**, **Potions**, quests, and transforming or **Enchanting** items mid-run.

#### Real-Time Cooldown & Combat Keyword Engine
Combat is fully automated on a continuous timeline where each item fills its own cooldown bar independently:
- **Haste:** Doubles an item's cooldown charge rate (**2x speed**, effectively halving remaining cooldown time while active).
- **Slow:** Halves an item's cooldown charge rate (**0.5x speed**, doubling time to ready). *(Note: Items with the "Flying" property halve incoming Slow and Freeze durations.)*
- **Freeze:** Completely halts an item's cooldown bar (**0x speed**) — it cannot charge or activate while frozen, though active Slow timers continue ticking down.
- **Charge:** Instantly advances an item's cooldown bar by a flat duration (e.g., *"Charge 2 seconds"*), enabling explosive loop chains when paired with triggers.
- **Internal Cooldown (ICD) Safeguard (~0.2s):** To prevent infinite zero-time loops or server/client hangs when rapid Charge/Haste/Multicast chains interact, trigger chains are throttled by an internal cooldown (~0.2 seconds per trigger cycle).
- **Burn:** Deals damage **twice per second**. Each tick decays the stack slightly (by ~3% or a minimum of 1 stack). **Shield** is strongly effective against Burn (absorbing Burn at a 2:1 efficiency / halving Burn impact), and **Heal** cleanses a percentage of Burn stacks.
- **Poison:** Deals damage **once per second**. Unlike Burn, Poison **does not decay** over time and **completely ignores Shields**, creating a classic rock-paper-scissors triangle (Shield counters Burn/Weapons -> Poison bypasses Shield -> Fast Weapon Burst/Heal beats slow Poison).
- **Crit:** Doubles damage, shield, or heal output on proc; heavily amplified by skills, enchantments, and Vanessa/weapon synergies.
- **Sandstorm (Overtime Sudden Death):** Around the **30-second mark** in prolonged fights, a Sandstorm activates and deals escalating ticking damage to both players simultaneously to guarantee match resolution and punish pure stall boards.

#### Run Pacing: Days, Hours, Prestige & Economy
- **Day / Hour Encounter Loop:** Runs advance through **Days**, each divided into discrete **Hours**. Instead of a single static shop screen, each Hour offers a curated choice among **3 encounter nodes**: specialized merchants (e.g., Small items only, Weapons only, Skills vendor, Upgrade anvil), economic/stat events, **PvE Monster Battles** (mid-day milestone fights that drop gold, XP, and unique monster items/skills), and an end-of-day **Asynchronous PvP Ghost Battle** against another player from the exact same Day.
- **Tiers & Upgrades:** Items and skills progress across four tiers — **Bronze, Silver, Gold, and Diamond** — upgraded via matching duplicates, upgrade merchants, or level-up rewards.
- **Prestige System (Run Lives):** Players start with **20 Prestige** and aim for **10 PvP Wins**. Losing a PvP fight deducts Prestige equal to the **current Day number** (early Day 1–3 losses are cheap; Day 10+ losses are catastrophic). Dropping to 0 Prestige triggers a **Last Chance / Second Wind** save event (often granting a powerful enchantment or comeback buff) before final elimination.
- **Enchantments & Skills:**
  - **Enchantments** (max 1 per item; applying a new one overwrites the old) dramatically alter an item's win condition. The core pool includes: **Fiery** (adds Burn), **Toxic** (adds Poison), **Shielded** (adds/doubles Shield), **Restorative** (adds Heal), **Heavy** (adds Slow), **Icy** (adds Freeze), **Turbo** (adds Haste), **Deadly** (adds Crit chance, e.g. +50%), **Obsidian** (doubles/adds Weapon Damage), **Shiny** (adds Multicast / double triggers), **Radiant** (Slow/Freeze immunity or resistance), **Golden** (doubles value/gold output), and **Mossy** (Regen).
  - **Skills** are board-wide passive rules drafted from skill merchants, level-ups, or monster drops (e.g., reducing reroll costs, buffing Large/Medium items, granting start-of-combat Haste/Shield/Crit).

---

### 1.2 Backpack Battles (PlayWithFurcifer) — Item & Combat Engine Focus

**Backpack Battles** pairs a 2D polyomino spatial puzzle (fitting irregularly shaped items inside expandable bag containers) with a finely tuned real-time resource/cooldown autobattler engine.

#### Real-Time Stamina Economy vs. Cooldowns
- **Base Stamina Generation:** Every player starts with a flat **1.0 Stamina/second** regeneration rate, expandable via **Topaz gems**, **Bananas** (~0.2 stamina/sec average), **Stamina/Heroic Potions**, or stamina-generating pets/bags.
- **Stamina Deficit ("Starvation"):** Weapons consume Stamina on every swing. If total weapon Stamina-Per-Second (SPS) exceeds generation, weapons run dry, fail to fire (signaled by an iconic *"honk"* audio cue), and dramatically tank DPS. This creates a hard economic ceiling on "just stacking 6 big weapons," forcing players to balance high-SPS carries with zero-stamina Food/Pets/Daggers or dedicated stamina engines.
- **Multiplicative Cooldown Formula:** Lower cooldown = faster activation. Speed modifiers stack **multiplicatively across distinct categories**:
  1. *Internal* (e.g., Food gaining +10% speed per unique adjacent Food, or item-specific star buffs),
  2. *External* (e.g., Fanny Pack bag cells granting +10% speed, Gloves),
  3. *In-Battle* dynamic buffs/debuffs (**Heat** and **Cold**).

#### Spatial Mechanics: Bags, Star-Trigger Chains & Crafting Lines
- **Container Bags:** Players expand their 2D inventory by buying shaped Bags (e.g., Leather Bag, Fanny Pack, Stamina Sack, Potion Belt, class-exclusive bags like Ranger Bag or Storage Coffin) that grant passive modifiers to items placed on their cells.
- **Star-Trigger Chains:** Items display **star (`★`)** or **diamond (`◆`)** indicator cells around their footprint. Some grant passive aura buffs to starred neighbors; others run **event-driven charge counters**. For example, **Goobert** (a 2×2 pet) has no independent timer — it activates only after **5 or 6 activations** of adjacent starred items, then heals/blocks/buffs weapons in its diamond slots and resets. Placing fast-cooldown items (like Daggers, Bananas, or Herbs) on Goobert's stars creates a spatial clockwork engine.
- **Shop-Phase Crafting Recipes (Visual Affordance):** Hovering over an item draws **blue preview lines** to valid recipe partners anywhere in the shop or bag. Placing the two ingredients adjacent to one another turns the line **yellow/gold**, confirming the recipe will fuse automatically **at the end of the current shop phase / round transition**.

#### Buff & Debuff Ecosystem (Verified Wiki Mechanics)
| Category | Status | Exact Mechanical Effect |
| :--- | :--- | :--- |
| **Buff** | **Heat** | All items trigger **+2% faster** per stack. |
| **Buff** | **Luck** | Increases weapon accuracy by **+5% per stack** (and fuels crit/chance-based item synergies). |
| **Buff** | **Empower** | Increases Melee and Ranged weapon damage by **+1 per stack**. |
| **Buff** | **Vampirism** | Heals **1 HP per stack** on Melee weapon hit (capped at 100% of damage dealt). |
| **Buff** | **Thorns (Spikes)** | Reflects **1 damage per stack** when hit by a Melee weapon (capped at 100% of incoming damage). |
| **Buff** | **Regeneration** | Restores **1 HP per stack every 2 seconds**. |
| **Buff** | **Mana** | Spendable resource consumed by magic items, wands, and spell triggers. |
| **Debuff** | **Cold (Frost)** | All items trigger **2% slower** per stack (counterpart to Heat). |
| **Debuff** | **Blind** | Decreases opponent weapon accuracy by **5% per stack** (causes misses). |
| **Debuff** | **Poison** | Deals **1 damage per stack every 2 seconds**, bypassing Armor/Block. |

#### Fatigue / Overtime Sudden Death
- At exactly **17 seconds** into combat, *"Fatigue sets in..."*. Both players begin taking unblockable true damage every second that escalates linearly per tick (**1, 2, 3, 4... damage per second**) until one combatant dies. This enforces a tight ~15–25 second fight window and enables specialized "Fatigue/Sustain" builds (Regen + Armor + Vampirism) that deliberately win in overtime.

#### Classes, Round 8 Subclasses & Shop Rarity Odds
- **Classes:** **Ranger** (Luck/Crit/Nature), **Reaper** (Poison/Potions/Debuffs), **Berserker** (Battle Rage/Stamina/Forging), **Pyromancer** (Heat/Flame), **Mage** (Mana/Spells), and **Adventurer** (Flexible cross-class combinations).
- **Round 8 Subclass Pivot:** On **Round 8**, players are offered a **Unique Class Subclass Item** (e.g., Ranger's *Piercing Arrow* or *Yggdrasil Leaf*, Berserker's *Deerwood Guardian* or *Anvil*) that locks in their late-game archetype and reshapes their spatial layout mid-run.
- **Shop Rarity Odds Curve (5 Shop Slots per Round):**

| Round | Common | Rare | Epic | Legendary | Godly | Unique* |
| :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **1** | 90% | 10% | 0% | 0% | 0% | 0% |
| **2** | 84% | 15% | 1% | 0% | 0% | 0% |
| **3** | 75% | 20% | 5% | 0% | 0% | 0% |
| **4** | 64% | 25% | 10% | 1% | 0% | 2% |
| **5** | 45% | 35% | 15% | 5% | 0% | 2% |
| **6** | 29% | 40% | 20% | 10% | 1% | 2% |
| **7** | 20% | 35% | 25% | 15% | 5% | 2% |
| **8** | 20% | 30% | 25% | 15% | 10% | 2% |
| **9** | 20% | 28% | 25% | 15% | 12% | 2% |
| **10** | 20% | 25% | 25% | 15% | 15% | 2% |
| **11** | 20% | 23% | 23% | 17% | 17% | 2% |
| **12–18** | 20% | 20% | 20% | 20% | 20% | 2% |

*\*Unique items appear only on the first automatic shop roll after a battle (not on manual rerolls), starting at Round 4.*

- **Asynchronous Ranked PvP:** Standard runs target **10 wins** before **5 losses** (with an optional Survival extension to Round 18 for extra rank points). Zero turn timer during the shop phase eliminates real-time lobby friction.

---

### 1.3 Turnbound (1TK / Gambit Digital)

**Turnbound** is a cursed-board-game, tile-based inventory-management autobattler that demonstrates how **deterministic spatial sweep order** and **unlockable grid topology** create an entirely different tactical puzzle from real-time cooldown engines.

#### Grid Architecture & Spatial Puzzle
- **Permanent 7×6 Unlockable Grid:** Rather than buying movable bags like *Backpack Battles*, players operate on a fixed **7×6 board** where additional cells must be **unlocked with Gold** during the shop phase.
- **Polyomino Tiles & Directional Adjacency Arrows:** Items occupy varying Tetris-like shapes and display explicit **directional arrows** indicating which neighboring tiles they buff, charge, protect, or trigger.
- **The Weight of Empty Space:** Empty (unfilled or locked) cells are not neutral—they actively **break adjacency chains**, punishing careless layouts and creating tension between spending Gold on new items versus unlocking bridge cells to connect combo networks.
- **Hero Tile as Core Objective:** A physical **Hero Tile** sits directly on your grid. Combat ends the instant either player's Hero Tile is reduced to 0 HP—making Hero Tile positioning, protection, and synergy piping central to board design.

#### Structured Round Loop & Deterministic Combat Sweep
Each run challenges the player to survive and win **10 Chambers** before extinguishing all of their **Spirit Flames** (run lives). Every Chamber follows a strict 6-step loop:
1. **Hero Pick (Run Start):** Locked in for the run.
2. **Shop Phase:** Spend gold from base income and victory bonuses to buy tiles/trinkets, unlock grid slots, purchase shop abilities, fuse duplicates (fusing upgrades the item and grants a bonus random item), or reroll.
3. **Placement Phase:** Arrange polyomino tiles, aligning directional arrows and trigger order.
4. **Coin Flip / Initiative:** Determines which player's board initiates the auto-combat sequence.
5. **Auto-Combat (Strict Top-Right to Bottom-Left Sweep):** Tiles resolve sequentially in a **deterministic top-right to bottom-left order**. Because early triggers execute before downstream tiles, players must place resource generators, combo openers, and primary kill-pieces near the top-right rather than burying them behind defensive tiles.
6. **Replay, Ghost Upload & Chamber Advancement:** Review combat playback to diagnose sequencing flaws; your board is saved asynchronously for other players matched on the exact same **Chamber + Shop Count**.

#### Heroes, Keywords & Meta-Progression
- **Hero Archetypes (Public-Domain Folklore Cast):** Divided into *flexible generalists* (**Sun Wukong**, **Robin Hood**) that adapt cleanly to broad physical/status pools, and *core-item/engine-dependent* specialists (**Alice**, **Kitsune**) that demand tight grid choreography, plus unlockable roster characters (such as the **Game Master**).
- **Combat Keywords:** **Taunt** (redirects enemy attacks onto specific tiles), **Thorns**, **Poison**, **Charge**, **Ammo**, and **Destroy** (capable of disabling/breaking enemy grid elements).
- **Meta Loop & Community Tools:** Winning chambers levels heroes through branching ability trees, unlocking signature tiles and cosmetics. A standout feature is **Shareable Build Codes + Duel Mode**, letting players copy any board state as a compact string and pit it directly against friends or community hard-counters.
- **Verified Design Lessons from Community Reception:** Players heavily praise the tactile "plinky" audio-visual polish, stress-free async pacing, and spatial sequencing clarity. However, recurring critiques highlight three balance pitfalls to avoid in our own design:
  1. *Economy squeeze* when grid expansion competes directly with buying/rerolling items in the same gold pool;
  2. *Adjacency-buff homogeneity* if too many items simply add flat stats to neighbors instead of introducing distinct trigger behaviors;
  3. *Steep late-game one-shot spikes* when multiplicative top-right combos delete the opposing Hero Tile before the defender's board can even cycle.

---

### 1.4 Adjacent Pillars: Super Auto Pets, Teamfight Tactics, Balatro & Slay the Spire

These four titles define the foundational grammar of modern deckbuilding and placement autobattlers:

| Pillar Title | Core Geometry & Resolution | Signature Synergy & Scaling Lessons |
| :--- | :--- | :--- |
| **Super Auto Pets (SAP)** | **5-slot 1D horizontal queue.** Front pet clashes with enemy front pet sequentially; Start-of-Battle effects resolve in order of **highest Attack to lowest**. | **Event-hook clarity:** *Start-of-Battle*, *Hurt* (only triggers if actual damage > 0 passes Melon/Garlic), *Faint* (0 HP or Sleeping Pill in shop), *Buy/Sell*. **Single-slot overwriteable Perks** (Melon, Garlic, Honey, Chili, Steak). **Duplicate Merging** (3 Exp = Lv2, 6 Exp = Lv3) awards a **free next-tier shop discovery**, creating exhilarating tempo spikes. Pure Async PvP ghosts. |
| **Teamfight Tactics (TFT)** | **4×7 player hex board** (8×7 shared battlefield). Real-time pathing, range, aggro, and mana-bar casting. | **Shared-pool drafting & interest macro:** +1g per 10g saved (capped at **+5g at 50g**) + **Win/Loss Streaks** create deep risk-reward economy play. **3-of-a-kind starring** (3× 1★ -> 2★; 9× 1★ -> 3★). **Trait Breakpoints** (2/4/6/8) reward vertical commitment vs. flexible pivoting. **Silver/Gold/Prismatic Augments** (Stages 2, 3, 4) inject massive run-to-run variance and build-around hooks. |
| **Balatro** | **1D left-to-right scoring pipeline:** Played Cards -> Cards Held in Hand -> Jokers. | **Order-of-Operations Math:** $\text{Score} = \text{Total Chips} \times \text{Total Mult}$. Placing **additive `+Mult` on the left** and **multiplicative `×Mult` on the right** dramatically changes output (e.g., $(2+10)\times 2 = 24$ vs. $(2\times 2)+10 = 14$). Proves that even a tiny 5-slot linear row creates intense, readable math puzzles when execution order interacts with non-commutative operators. |
| **Slay the Spire** | **Deck + Relic Bar** (turn-based card drafting + passive global rule modifiers). | **Relics as System-Level Rule Benders:** Individual items are modest alone, but cross-mechanic relic intersections create legendary engines — e.g., *Kunai + Shuriken + Ornamental Fan* (0-cost attack spam scales permanent Block & Strength), *Mummified Hand + Bird-Faced Urn* (Power-card sustain loop), *Tingsha + Tough Bandages* (Discard = AoE Nuke + Block), *Membership Card + Courier* (economy break). |

---

## 2. Exhaustive Taxonomy of Autobattler & Item Placement Mechanics

### 2.1 Board & Slot Geometry

Board geometry is the single highest-leverage architectural choice—it dictates UI ergonomics, mobile viability, spatial puzzle depth, and network serialization size.

```mermaid
flowchart LR
    G["Board Geometry Choice"] --> L["1D Linear Strip"]
    G --> P["2D Polyomino Grid"]
    G --> H["2D Battlefield / Hex Grid"]

    L --> L1["Fixed Slots (SAP: 5, Balatro: 5)"]
    L --> L2["Variable Width Items (Bazaar: 10 slots, S/M/L = 1/2/3)"]

    P --> P1["Expandable Container Bags (Backpack Battles)"]
    P --> P2["Unlockable Fixed Matrix (Turnbound: 7x6)"]

    H --> H1["Unit Pathing & Aggro (TFT: 4x7 Hex)"]
    H --> H2["Tile-Directed Lanes (Plants vs Zombies / Clash Mini)"]
```

| Geometry Type | Examples | Spatial Puzzle Mechanics | Mobile / Touch Ergonomics | Balance & Visual Complexity |
| :--- | :--- | :--- | :--- | :--- |
| **1D Fixed-Slot Strip** | Super Auto Pets, Balatro | Left-to-right execution order, front/back tanking, immediate neighbor buffs (`i-1`, `i+1`). | **Excellent** — large tap/drag targets, trivial single-row layout. | **Low** — easy to read at a glance and clean to balance. |
| **1D Variable-Footprint Mat** | The Bazaar | Footprint budgeting (1/2/3 slots), left/right adjacency, slot modifiers, board expansion over run. | **Very Good** — horizontal scrolling or compact 10-slot strip fits landscape mobile cleanly. | **Medium** — high synergy density without 2D rotation friction. |
| **2D Polyomino Grid (Bags / Matrix)** | Backpack Battles, Turnbound | Rotation, Tetris packing, 2D star/arrow adjacency graphs, dead-space penalties, bag-cell overlays. | **Challenging** — small touch targets and drag+rotate gestures require careful tap-to-rotate/snap UX. | **High** — explosive combinatorial adjacency space; harder to inspect enemy ghost quickly. |
| **2D Battlefield / Hex Grid** | TFT, Auto Chess | Pathfinding, melee wrapping, ranged kiting, AoE clumping, assassin backline jumps. | **Moderate** — works on mobile (TFT Mobile), but requires 3D camera/unit clarity and slower round cadence. | **Very High** — pathfinding bugs, targeting edge cases, and animation-coupled combat. |

---

### 2.2 Combat Resolution Models

#### 1. Continuous Real-Time Cooldown Engine (+ Time Manipulation)
- **Used by:** *The Bazaar*, *Backpack Battles*.
- **How it works:** Every placed item maintains an internal timer `progress` advancing toward `cooldown` on a fixed simulation tick (e.g., `dt = 0.05s` or `0.1s`). When `progress >= cooldown`, the item fires, resets `progress`, and emits combat events.
- **Design levers:** Speed multipliers (**Haste/Heat**, **Slow/Cold**), hard halts (**Freeze**), instant progress jumps (**Charge**), and resource gates (**Stamina**, **Ammo**, **Mana**).
- **Pros:** High visceral energy; visual cooldown sweeps feel alive and legible; speed-manipulation archetypes (Freeze lock, Haste hyper-engine) feel genuinely distinct from raw stat scaling.
- **Cons:** Needs explicit **anti-stall sudden death** (Fatigue at 17s / Sandstorm at 30s) and **infinite-loop throttles** (0.2s internal cooldown on charge loops).

#### 2. Strict Turn-Based / Deterministic Spatial Sweep
- **Used by:** *Turnbound* (top-right -> bottom-left sweep), *Super Auto Pets* (front-to-back clash + Attack-ordered start triggers), *Balatro* (left-to-right scoring pass).
- **How it works:** Combat advances in discrete beats or passes. Items activate one by one in a deterministic positional or stat-sorted order.
- **Pros:** Maximum mathematical clarity; players can mentally trace *why* a combo fired in a specific sequence; trivial to pause, step-through, or animate cleanly without overlapping visual chaos.
- **Cons:** Can feel slower or more binary (first-mover advantage requires a Coin Flip or alternating turns, and extreme alpha-strikes can one-shot before the defender reacts).

#### 3. Tick-Based Hybrid (Continuous Cooldowns + Deterministic Event Queue)
- **Best practice for engines like Roblox:** Internally runs fixed discrete ticks (e.g., 20 ticks/sec = `50ms` per tick), with a **strict deterministic tie-breaker** (e.g., Left-to-Right slot index, then Player A / Player B alternating or initiative-based) whenever two items hit `progress >= cooldown` on the same tick. This combines the exhilarating kinetic feel of real-time cooldowns with 100% reproducible, replayable determinism.

---

### 2.3 Trigger & Synergy Architecture

Great autobattlers separate **Generators** (create triggers/resources), **Converters/Engines** (translate one event into another), and **Payoffs/Finishers** (scale multiplicatively to end combat).

| Trigger Category | Concrete Example | Design Role |
| :--- | :--- | :--- |
| **On-Cooldown (Timer)** | *"Every 4.0s: Deal 15 damage."* | Baseline combat heartbeat. |
| **On-Adjacent-Use / Star-Chain** | *Goobert* (5 starred activations) / *The Bazaar* ("When adjacent item is used, Charge 1s"). | Forces spatial choreography; rewards pairing fast Small items next to slow Large payoffs. |
| **On-Hit / On-Crit / On-Hurt / On-Faint** | *SAP* Hurt/Faint chains; *Bazaar* "When you Crit, Haste an item 1s"; *Thorns* on melee hit. | Creates reactive counter-synergies (multi-hit spam vs. Thorns; Crit loops). |
| **On-Status-Applied** | *"Whenever you inflict Poison, gain 2 Shield"* or *"When you Slow an enemy, Charge 1s."* | Bridges status families into hybrid archetypes. |
| **Start-of-Combat** | *SAP* Start-of-Battle (Attack order); *Bazaar* Skills ("At start of fight, Haste leftmost item 3s"). | Enables tempo/opener builds and disrupts slow scaling boards. |
| **Threshold / Low-HP** | *"The first time you drop below 50% HP, gain 100 Shield and Haste all items 3s."* | Creates dramatic comeback moments and punishes glass-cannon burst. |
| **Charge-Loop Engines** | Item A triggers Item B via Charge; Item B hastes/charges Item A. | High-skill "exodia" chase builds that define streaming/clip-worthy dopamine moments. |

#### Essential Infinite-Loop & Degeneracy Safeguards
1. **Per-Item Internal Cooldown (ICD):** Cap how frequently any single item can trigger via external Charge/reactions (e.g., `0.2s` minimum interval, as in *The Bazaar*).
2. **Per-Tick Reaction Depth Cap:** Limit nested event-bus recursion per tick (e.g., max 16 cascaded triggers per tick, deferring overflow to the next tick).
3. **Resource Friction Gates:** Use **Stamina** (weapons), **Ammo** (limited charges), or **Mana** so high-output pieces require dedicated fuel items instead of free infinite scaling.
4. **Hard Sudden-Death Escalation:** Mandatory Fatigue/Sandstorm starting at **17–30 seconds**, dealing unstoppable escalating damage (`1, 2, 3...` or exponential ticks) so no combat ever hangs in an infinite Shield/Heal stalemate.

---

### 2.4 Economy, Drafting & Progression Loops

#### Shop Paradigms
1. **Classic Reroll + Lock + Sell Shop** (*Backpack Battles*, *SAP*, *TFT*):
   - Fixed shop bar (3–5 slots), gold cost to reroll, ability to **Lock/Freeze** desirable items across rounds, and partial sell-back (e.g., 50% sell value in *Backpack Battles* or flat 1g in *SAP*) to encourage pivoting without making buying completely risk-free.
   - **Rarity Odds Progression Curve:** Early rounds heavily weight Common/Rare items to teach fundamentals and prevent Round 1 blowouts; mid/late rounds unlock Epic/Legendary/Godly/Unique build-definers.
2. **Curated Node / Merchant Encounter Graph** (*The Bazaar*):
   - Instead of one generic shop, players pick **1 of 3 encounter nodes per Hour** (e.g., *Weapon Smith*, *Small-Item Peddler*, *Skill Trainer*, *Enchant Altar*, *Free Gold/Max HP Event*).
   - **Why it works so well:** Dramatically reduces raw RNG frustration. Even if the exact item doesn't appear, choosing the *Poison Merchant* or *Medium Item Shop* gives the player strong directional agency over their draft pool.

#### Upgrade, Crafting & Modifier Loops
- **Duplicate Merging / Starring:** 3-of-a-kind (*TFT*), Exp merging + tier-up discovery (*SAP*), pair fusion + bonus item (*Turnbound*), or Bronze -> Silver -> Gold -> Diamond upgrades (*The Bazaar*).
- **Recipe Crafting:** Adjacent ingredient pairing during shop phase (*Backpack Battles* blue -> gold preview lines) creates an exhilarating mini-quest inside the shop (*"I have Wooden Sword; if I roll Whetstone, I spike into Hero Sword!"*).
- **Rule-Bending Modifiers (Enchantments / Perks / Augments):** Single-slot overlays (*Bazaar* Enchantments, *SAP* Perks) and run-wide passives (*TFT* Augments, *Bazaar* Skills, *StS* Relics) multiply build permutations exponentially without requiring 10× more base item art assets.

#### PvE Farm Waves vs. Asynchronous PvP Ghosts
- **Pure Async PvP** (*Backpack Battles*, *SAP*, *Turnbound*): Fast, crisp, every fight tests your build against real human creativity on the exact same Round/Chamber.
- **Hybrid PvE + Async PvP** (*The Bazaar*): Mid-day PvE monster fights act as **controlled risk/reward farming encounters** (choose Easy / Medium / Hard monster for scaled XP, Gold, and boss-exclusive loot drops), providing breathing room and targeted loot hunting between high-stakes end-of-day PvP ghost battles.

---

### 2.5 Hero / Class Identity & Meta-Progression

- **Starting Loadout & Passive Identity:** Every hero should immediately answer *"how do I break the rules?"* via 1 unique starting anchor item/bag + 1 signature hero passive + a dedicated class item pool blended with a shared neutral pool.
- **Mid-Run Subclass Specialization:** Offering a major branching choice mid-run (e.g., *Backpack Battles* Round 8 Unique Subclass Item, or *TFT* Stage 2/3/4 Augments) ensures that playing the same Hero twice feels completely different based on early drops.
- **Fair Ranked Parity vs. Meta-Progression:**
  - **Golden Rule:** Never lock raw statistical power behind grind/paywalls in ranked async PvP — fighting ghosts with "+20% permanent account damage" kills competitive trust.
  - **Safe Meta-Progression:** Unlock **new Heroes**, **horizontal item packs** (opt-in themed pools, like *SAP* packs), **cosmetic boards/hero skins/VFX finishers**, **build-code Duel challenges**, and **mastery badges/ranks**.

---

## 3. Translating Autobattler & Placement Depth to Roblox

Roblox is uniquely well-suited for asynchronous strategy autobattlers: high social discovery, built-in cross-platform play (PC, Mobile, Tablet, Console), zero install friction, and server-side Luau services ideal for authoritative combat and ghost matchmaking.

### 3.1 Asynchronous PvP Ghosts on Roblox (MemoryStore + DataStore)

Using Roblox's `MemoryStoreService` and `DataStoreService` together creates a fast, cheap, and self-healing async ghost matchmaking backend.

#### Verified Roblox Platform Quotas & Constraints
- **`MemoryStoreSortedMap`:**
  - Max value size: **32 KB per entry**; max key & sort-key length: **128 characters**.
  - Mandatory TTL expiration: up to **45 days** max (shorter TTLs like 3–7 days keep ghost pools fresh with current-patch builds!).
  - Global request quota: **`1000 + (120 * CCU)` requests per minute**.
- **`DataStoreService`:**
  - Max value size: **4 MB per key**.
  - Per-server request budget (classic baseline): **`60 + (10 * numPlayers)` requests per minute** (with higher unified experience budgets rolling out on modern endpoints).

#### Compact Ghost Payload Schema (~0.5–1.5 KB JSON)
A complete ghost snapshot requires **under 1.5 KB**—leaving >20× headroom under the 32 KB `MemoryStoreSortedMap` limit:
```lua
-- Example compact serialized ghost (stored as JSON / packed array)
local ghostSnapshot = {
    v = 1,                  -- Schema/balance patch version (discard stale patches!)
    u = 123456789,          -- UserId (for display name / avatar thumbnail)
    h = "vanessa",          -- HeroId
    r = 6,                  -- Round / Day number
    w = 4,                  -- Wins so far
    mmr = 1240,             -- Rating / MMR bucket
    hp = 1200,              -- Max HP at round start
    sk = { 14, 29, 41 },    -- Passive Skill IDs (integer lookup table)
    -- Items: { itemId, tier, slotX, slotY, rot, enchantId, bonusDmg, bonusCd }
    it = {
        { 102, 2, 0, 0, 0, 3, 15, 0 },
        { 205, 1, 2, 0, 0, 0,  0, 0 },
    },
}
```

#### Two-Tier Async Ghost Architecture

```mermaid
flowchart TD
    P["Player Finishes Shop & Clicks Fight"] --> S["Roblox Game Server"]
    S -->|"1. Fetch Ghost (Round r, MMR Bucket)"| MS["MemoryStoreSortedMap (Hot Ghost Pool, 7-day TTL)"]
    MS -->|"Cache Hit (Current Patch v)"| SIM["Deterministic Server Combat Engine"]
    MS -->|"Cold Start / Empty Bucket"| FB["Built-In Curated NPC / Seed Ghosts"]
    FB --> SIM
    S -->|"2. Upload Player's New Ghost (Async)"| MS
    SIM -->|"3. Return Seed + Event Log + Verdict"| C["Client Visual Replay (1x / 2x / 4x)"]
    SIM -->|"4. Persist Run State & Meta Progress"| DS["DataStoreService (Player Profile & Resumable Run)"]
```

- **Key Design Patterns:**
  1. **Patch-Versioned Map Names:** Name your `MemoryStoreSortedMap` with the balance version (e.g., `Ghosts_v14_R6`), or filter by `v`. When you nerf an overpowered item, stale ghosts instantly vanish from matchmaking without breaking runs.
  2. **Composite Sort Keys:** Store ghosts under `Round_{r}` maps using a sort key combining MMR bucket + random salt (e.g., `string.format("%04d_%04d", mmrBucket, math.random(1, 9999))`). A single `GetRangeAsync` returns a diverse batch of skill-matched ghosts in one API call, which the server caches locally in RAM for 30–60 seconds to save quota.
  3. **Seeded Fallback Pool:** Ship 3–5 hand-crafted or dev-recorded NPC/bot ghost builds per Round inside `ReplicatedStorage` so new experiences (or obscure Round 15+ MMR buckets) *never* stall waiting for matchmaking.
  4. **Shareable Build Codes:** Encode `ghostSnapshot` via Base64/compact string (inspired by *Turnbound*'s Duel Mode) so players can paste codes into chat/Discord to challenge friends' exact boards!

---

### 3.2 Deterministic, Server-Authoritative Combat Simulation

Never trust the client to report whether it won a battle. Because autobattler combat has **zero player input after clicking "Fight"**, the server can simulate an entire 30-second fight in **< 2 milliseconds** of Luau CPU time.

#### Implementation Blueprint
1. **Shared Pure-Luau Simulation Module (`ReplicatedStorage/CombatSim`):** Write combat simulation with **zero dependency** on Roblox Instances, `task.wait`, or `RunService`. It accepts `(boardA, boardB, rngSeed)` and runs a fixed-timestep integer tick loop (e.g., `TICK_MS = 50`, `20 Hz`, max `1200 ticks = 60s`).
2. **Integer / Fixed-Point Math:** Store cooldowns, Haste/Slow durations, and progress in **milliseconds (integers)** rather than floating-point seconds to avoid floating-point drift across architectures.
3. **Seeded PRNG (`Random.new(seed)`):** Drive every Crit roll, Blind miss roll, and random-target proc exclusively through a deterministic `Random` object instantiated from a server-generated `seed`.
4. **Server Verdict + Event Timeline:**
   - The server validates the player's shop purchases, gold balance, and legal item placements during the shop phase.
   - When the player hits **Fight**, the server runs `CombatSim.Run(playerBoard, ghostBoard, seed)`, immediately records win/loss/Prestige/MMR changes, and sends `{ ghostBoard, seed, expectedWinner }` (or the compact event timeline) to the client.
   - The client plays back the exact same combat locally with lush 2D/3D animations, floating damage numbers, particle bursts, sound effects, **1x / 2x / 4x speed toggles**, and **post-battle damage/heal/DPS breakdown charts** (crucial for player learning!).

---

### 3.3 Session Length, Mobile Ergonomics & Pacing for Roblox Audiences

PC roguelike autobattlers like *The Bazaar* and *TFT* routinely run **30–45 minutes** per match. On Roblox—where a huge share of players are on **mobile/tablet** and expect quick gratification—session architecture must adapt without sacrificing strategic depth:

- **Target Run Length: 7–10 Minutes (7–8 Wins / 3–4 Lives):** Keep core runs punchy (e.g., 7 wins to complete a Standard Run, with an optional *Endless/Overtime* mode for hardcore leaderboard chasers).
- **Resumable Async Runs:** Because PvP is asynchronous, save the active run state to `DataStoreService` after every round. If a mobile player closes the app on Round 5 during a bus ride, they resume seamlessly on Round 5 later with zero penalty.
- **Mobile-First Placement UX:**
  - In 2D polyomino grids, drag-and-rotate on a 6-inch phone screen can feel fiddly. If using a 2D grid, support **Tap-to-Select -> Tap-Grid-to-Place + Floating Rotate Button**, generous magnetic snapping, and auto-swap when dropping onto a single occupied item.
  - A **1D Linear Mat** (*The Bazaar*) or **2-Row Fixed Rack** eliminates rotation completely, giving mobile players huge, effortless drag/tap targets while retaining full adjacency/ordering depth.
- **Zero-Wait Instant Pacing:** Provide a **2x / 4x Battle Speed** button unlocked from Round 1, plus a concise "Skip to Result" option only if desired (though watching your synergy engine pop off is the core emotional payoff, so keep default fights snappy at **8–18 seconds**!).

---

### 3.4 Bridging RNG Dopamine with Tactical Buildcrafting

Roblox audiences love **high-roll dopamine spikes** (the thrill of hitting a rare drop, shiny upgrade, or explosive chain reaction), while strategy players demand **skill expression and agency**. The sweet spot bridges both:

1. **Controlled High-Roll Moments:**
   - **Enchantments / Shiny Modifiers** (*The Bazaar*): Turning a modest item into a *Fiery*, *Toxic*, or *Shiny (Multicast)* powerhouse delivers massive gacha-like excitement *earned purely through gameplay decisions*.
   - **Triple-Merge / Tier-Up Discoveries** (*SAP* / *TFT*): Merging duplicates triggers a burst animation and lets you pick 1-of-3 higher-tier items.
   - **Crafting Recipe Previews** (*Backpack Battles*): Glowing gold connection lines give immediate visual dopamine when you spot a hidden recipe in the shop.
2. **Anti-Frustration Agency Valves:**
   - **Curated Merchants / Targeted Nodes** (*The Bazaar*): Let players choose *"Visit Fire Merchant"* vs. *"Visit Shield Forge"* vs. *"Upgrade an Item"* so bad RNG never bricks a run completely.
   - **Transparent Odds & Damage Meters:** Show exact shop tier probabilities per round and a post-fight DPS/Shield/Status breakdown so players learn *why* they lost and immediately want to run it back.
3. **Sensory "Juice" on Triggers:**
   - Follow *Balatro* and *Turnbound*'s audio-visual playbook: **escalating pitch tones** as consecutive triggers/charges chain together, subtle screen shake on Crits, visual projectiles flying between adjacent buffing items, and snappy cooldown fill glows.

---

## 4. Actionable Options Matrix & Architectural Recommendation

### 4.1 Comparative Architecture Matrix

| Dimension | Option A: Bazaar-Style 1D Linear Real-Time Engine | Option B: Backpack Battles 2D Polyomino + Stamina Engine | Option C: Turnbound-Style 2D Grid + Directional Sweep | Option D: Hybrid "2-Row Tactical Rack" (Linear-Plus) |
| :--- | :--- | :--- | :--- | :--- |
| **Board Geometry** | 1D mat scaling 6 -> 8 -> 10 slots; Small (1), Medium (2), Large (3) items. | 2D grid built from movable polyomino Bags; rotatable Tetris items + star cells. | Permanent 7×6 grid; spend gold to unlock cells; Hero Tile sits on board. | Fixed **2×5 (10-slot)** or **1×8** uniform/S-M-L rack with orthogonal adjacency links (up/down/left/right). |
| **Combat Model** | Continuous real-time cooldowns (20 Hz fixed tick) + Haste/Slow/Freeze/Charge + 30s Sandstorm. | Continuous real-time cooldowns + Stamina/sec economy + Star-activation counters + 17s Fatigue. | Discrete deterministic sweep (Top-Right -> Bottom-Left) + Coin Flip initiative. | Continuous real-time cooldowns (20 Hz) + Left-to-Right tie-breaking + 20s Fatigue + optional Energy/Ammo gate. |
| **Draft & Economy** | Curated 3-node Hour choices (Merchants, PvE Monsters, Events) -> End-of-Day PvP Ghost. | 5-slot shop + reroll/lock + Rarity-odds curve + End-of-round crafting + Round 8 Subclass. | Shop for tiles + grid-cell unlocks + duplicate fusion + Chamber PvP Ghosts + Duel Codes. | Hybrid: Curated Merchant choice + 4-slot shop + Crafting/Enchantment milestones + Async PvP Ghosts. |
| **Mobile / Touch Ergonomics** | **9/10** — No rotation; clean horizontal strip; easy drag/tap. | **5/10** — Tight touch targets + rotation UX requires heavy polish on phones. | **6/10** — Polyominoes + arrows need clear zoom/highlight UX on small screens. | **9/10** — Large square/rectangular tiles, zero rotation, readable 2D adjacency. |
| **Engineering Complexity** | **Medium** — Clean 1D array placement; main work is flexible event/trigger bus & ICD safeguards. | **High** — 2D collision/rotation matrix, bag-layer overlays, recipe graph solver, stamina & star engine. | **Medium-High** — 2D unlockable matrix, directional arrow graph, Hero Tile targeting, replay scrubber. | **Medium** — Simple fixed 2D `[row][col]` array (no rotation/polyomino collision) + rich trigger bus. |
| **Balance Difficulty** | **High** — Charge/Haste/Freeze infinite loops require strict ICDs and careful keyword tuning. | **Medium-High** — Stamina deficit naturally self-regulates weapon spam, but star/bag stacking needs auditing. | **Medium-High** — Must guard against alpha-strike one-shots and grid-unlock economy squeeze. | **Medium** — Fixed slot economy + clean orthogonal adjacency makes math caps easier to enforce. |
| **Visual Readability & Juice** | **9/10** — Cooldown sweeps, bouncing item cards, projectiles, and Burn/Poison/Shield bars pop immediately. | **8/10** — Satisfying crafting lines & star pulses, though dense 2D bags can look busy to spectators. | **8/10** — Sequential top-right -> bottom-left pops are super clear and rhythmic. | **9/10** — Instant opponent board legibility + satisfying 2D laser/pulse links between rows. |
| **Fun Factor & Replayability** | **Very High** — Hero asymmetry + Enchantments + PvE boss loot create massive run variety. | **Very High** — Spatial Tetris + recipe hunting + Round 8 subclass pivots are deeply addictive. | **High** — Clever spatial ordering puzzle + build-code Duel mode. | **Very High** — Captures 85% of 2D adjacency magic + Bazaar kinetic speed with zero mobile friction. |
| **Ghost Payload Size** | **Tiny (~0.6 KB)** — 1D slot index list. | **Small (~1.5 KB)** — Bag coordinates + item `(x, y, rot)`. | **Small (~1.2 KB)** — Unlocked bitmask + tile `(x, y, rot)`. | **Tiny (~0.8 KB)** — Fixed 10-cell grid array. |

---

### 4.2 Trade-Off Deep-Dive & Recommendation for Roblox

#### When to Choose Each Architecture
- **Choose Option A (Bazaar-Style 1D Linear Engine)** if your core fantasy is **kinetic hero-builder combo crafting** with wildly asymmetric heroes, curated merchant/PvE encounters, and dramatic Enchantment/Skill high-rolls. It is dramatically easier to play on mobile than a 2D polyomino bag while delivering equal or deeper buildcraft ceiling.
- **Choose Option B (Backpack Battles 2D Polyomino Engine)** if your core hook is **tactile inventory Tetris + recipe crafting** and you are targeting primarily PC/Tablet players (or willing to invest heavily in custom mobile snap/rotate UX). Its Stamina economy and 17s Fatigue clock are arguably the tightest self-balancing combat mechanics in the genre.
- **Choose Option C (Turnbound-Style Deterministic Sweep)** if you want **maximum chess-like transparency** where players study exact trigger sequencing, share Build Codes, and iterate on counter-layouts in Duel Mode—just be sure to decouple grid expansion from item gold (e.g., auto-unlock 2–3 grid cells per Chamber instead of charging gold for empty space) and add damage/turn caps to prevent Round 8+ instant one-shots.
- **Choose Option D (Hybrid "2-Row Tactical Rack" — Recommended Best Fit for Roblox):**
  - Combines a **2×5 (10-slot) Grid Rack** (front row = Vanguard/Weapons/Shields; back row = Support/Engines/Relics, or S/M/L horizontal footprints across two rows) with **zero piece rotation** for effortless mobile + PC ergonomics.
  - Uses a **20 Hz deterministic server-authoritative cooldown engine** (*The Bazaar* / *Backpack Battles*) with **Haste, Slow, Freeze, Charge** (0.2s ICD), a clean **5-status core** (*Burn, Poison, Shield, Regen, Crit*), and **20s escalating Fatigue**.
  - Borrows **Backpack Battles' visual crafting lines** (adjacent items light up gold and fuse at round end) and **Mid-Run Subclass Choice** (Round 4 or 5 in a 7-win Roblox run), plus **The Bazaar's Curated Merchant Choices** and **1-slot Enchantments** for massive RNG dopamine with strong player agency.
  - Borrows **Turnbound's Shareable Build Codes + Duel Mode** for viral Roblox social play (friends challenging each other's winning boards directly in-server!).

#### Suggested Phased MVP Build Path (Roblox)
1. **Phase 1 — Deterministic Core Engine:** Build pure-Luau `CombatSim` (20 Hz integer tick loop, seeded `Random`, 10-slot linear or 2×5 rack, 0.2s ICD, 20s Fatigue, 20 prototype items across 4 archetypes: Weapon/Crit, Shield/Thorns, Burn/Haste, Poison/Regen). Verify server/client replay determinism with automated Luau tests.
2. **Phase 2 — Shop, Upgrades & Synergy Affordances:** Add 7-win / 4-life run loop, rarity-odds progression curve, 3-node curated shop choices, visual adjacency/crafting highlights, 1-slot Enchantments, and post-battle DPS/effect breakdown modal.
3. **Phase 3 — Async Ghost Backend & Social Hooks:** Wire up patch-versioned `MemoryStoreSortedMap` ghost buckets + seeded fallback bots, `DataStoreService` resumable runs, 2x/4x combat speed toggle, and shareable Build Codes for Friend Duels.
4. **Phase 4 — Hero Asymmetry & Content Scaling:** Expand to 3–4 asymmetric Heroes (each with 1 unique passive + exclusive item pool + mid-run Subclass pick), PvE milestone boss encounters, and ranked seasonal ladders.
