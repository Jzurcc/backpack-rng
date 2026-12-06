# Akira Template RNG — Full Codebase & Architecture Dissection

> **Source Place:** `Akira Template RNG.rbxl`  
> **Purpose:** Complete audit of every service, controller, config, UI hierarchy, asset, bug, and security issue in the template so we can cleanly dissect, strip unnecessary parts, and inject replacements.

---

## 1. High-Level Architecture

The template is built around a custom monolith framework called **`GameCore`** (`ReplicatedStorage.Main.GameCore`), which handles:
- Auto-discovery and lifecycle (`Init()` / `Start()`) of Server **Services** and Client **Controllers** (`GameCore.Auto()`).
- Networking via a shared `ReplicatedStorage.GameCore_Remotes` folder (`Net:Send`, `Net:Broadcast`, `GameCore.Fire`, `GameCore.Invoke`).
- Middleware, rate limiting, payload schema validation, scheduler (`GameCore.Sched`), internal event bus (`GameCore.Bus`), and an Anti-Cheat module (`GameCore.AC`).
- Utility sub-modules: `Promise`, `AsyncTasks`, `MathX`.

### Entry Points
| Location | Type | Responsibility |
|---|---|---|
| `ServerScriptService.GameStart` | `Script` | Creates `GameCore_Remotes`, configures `GameCore` + Anti-Cheat + rate limits, adds 0.20s middleware throttle on `RNGService`, calls `GameCore.Auto()`. |
| `ServerScriptService.GameStart.AntiCheatStart` | `Script` | Hooks `ac.event` logging, 30s snapshot dump, `TrackCharacter`, and `/stats` chat command. |
| `StarterPlayer.StarterPlayerScripts.GameStart` | `LocalScript` | Configures client `GameCore` roots and calls `GameCore.Auto()`. |
| `StarterPlayer.StarterPlayerScripts.LocalScript` | `LocalScript` | Requires `UIStrokeAdjuster` (scales UIStroke across resolutions). |
| `StarterGui.Main.UIManager` | `LocalScript` | Manages modal open/close transitions, left-side menu buttons, ShopCardFX stub, Escape key handling, and exposes `_G.UIManager`. |

---

## 2. Place Hierarchy & Assets

### `Workspace`
- `Baseplate` + `SpawnLocation` (blank template map)
- `Cards` (`Folder`) — runtime container where `CardPetService` spawns floating 3D orbiting card parts around players.

### `ServerStorage`
- `CardTemplate` (`Part`) — 3D card mesh/part with `Front` and `Back` `SurfaceGui`s (`Frame.ImageLabel`) cloned by `CardPetService`.
- `BuyButton` (`TextButton`), `DescText` (`TextLabel`) — unused/loose UI templates.
- `RBX_ANIMSAVES` (`Model` → `RPGAnims`) — leftover studio animation save artifact.

### `ReplicatedStorage.Main`
- `GameCore` (+ `AsyncTasks`, `Promise`, `MathX`, `Examples/MainServer`, `Examples/MainClient`)
- `Services/` (12 server modules)
- `Controllers/` (11 client modules)
- `Configs/` (11 config modules)
- `Modules/` (`KVStore`, `MarketClient`, `Shime`, `GetPlayerRegion`, `PingTimes` + `Postie`)
- `UI/` (`FrameAnimator`, `LeftButtonFX`, `ShopCardFX`)
- `Assets/SFX/UI` (3 sounds) and `Assets/SFX/Gameplay` (empty folder)

### `StarterGui.Main` (`ScreenGui`)
- `Left` — 7 menu buttons (`InventoryButton`, `BackpackButton`, `QuestsButton`, `ShopButton`, `SettingsButton`, `UpgradeButton`, `CodesButton`)
- `Bottom` — `LevelBar`, `RollButtonsHolder` (`RollButton`, `QuickRollButton`, `AutoRollButton`), `PotionsContainer`, `GameText` (version/region/server ID)
- `Menus` — 7 modal frames (`InventoryFrame` with `AttackFrame`/`SupportFrame`, `BackpackFrame`, `QuestsFrame`, `ShopFrame`, `SettingsFrame`, `UpgradesFrame`, `CodesFrame`)
- `RollFrame` — `MainRoll`, `QuickRoll`, `MultipleRoll` (with `Template`)
- `LeaderboardFrame` — in-game server leaderboard
- `ErrorsUI` — error toast label
- `Admin` — command bar frame
- `LoadingScreen` — splash frame

---

## 3. Module-by-Module Inventory

### Server Services (`ReplicatedStorage.Main.Services`)

| Service | DependsOn | Current Role | Notes / Coupling |
|---|---|---|---|
| **`DataService`** | — | Player profile load/save, autosave (35–65s), shutdown save, `leaderstats` (`Level`, `Rolls`), `GetPublic` remote function. | Uses `KVStore` (`StudioMock` in Studio, `DataStoreService` + `MemoryStoreService` in live). |
| **`RNGService`** | `EconomyService`, `CardService` | Handles `RequestRoll` (1–50 rolls), applies luck, grants cards to `d.Cards`, bumps rolls/quests/upgrades. | Tightly coupled to `CardsCfg`, `CardService`, `EconomyService`, `QuestService`, `UpgradeService`. |
| **`CardService`** | `DataService` | Stores card counts (`d.Cards[id]`), handles `RequestEquip` / `RequestUnequip` (flat cap of 4 total across `Attack`/`Support`), admin `GiveCard`. | Flat count-based inventory (no per-instance UID, grid position, or rotation). |
| **`CardPetService`** | — | Spawns floating 3D `CardTemplate` parts orbiting the player's character in `Workspace.Cards` (`Attack` inner ring, `Support` outer ring). | Purely cosmetic 3D card follower; reads equipped card IDs. |
| **`BackpackService`** | `DataService` | Simple stackable consumables bag (`d.Items[itemId] = count`). Supports `InstantRoll` (triggers 10x roll) and `LuckPotion` (timed `LuckMult`/`LuckExpire` attributes). | Also has a legacy/broken `RedeemCode` route duplicating `CodesService`. |
| **`EconomyService`** | `DataService` | Tracks `d.Rolls`, `d.Progress`, `d.Level` and sends `RollsUpdate` / `LevelUpdate`. | Leveling is purely roll-count based (`1000 * lvl^1.18`). |
| **`UpgradeService`** | — | Awards 1 upgrade point per `1000` rolls (`PointsPerRolls`), upgrades `Luck`, `RollSpeed`, `PotionDuration`. | Recalculates points dynamically from `floor(Rolls / 1000) + BonusPoints - PointsSpent`. |
| **`QuestService`** | `DataService` | Daily quests (`Rolls`, `PotionsUsed`, `OnlineSeconds`), 24h refresh, rewards consumables directly into `d.Items`. | Spawns a 1-second loop per player for `OnlineSeconds`. |
| **`MarketService`** | `DataService`, `EconomyService` | `ProcessReceipt` handler + GamePass ownership cache (60s TTL) + `PromptPass` / `PromptProduct`. | Receipts stored in `prof.MetaData.Receipts` (not inside `prof.Data`, so they are not persisted across sessions!). |
| **`LeaderboardService`** | `DataService` | Broadcasts top-50 in-server snapshot every 10s (`deckPow`, `rolled`). | Currently broken (`deckPow` always returns `0`). |
| **`CodesService`** | `BackpackService`, `DataService` | Global code redemption with expiration (`4D`, `1M`, etc.) and `globalMaxUses` via `GameCore.Data.Store("Codes")`. | Grants rewards via `BackpackService:GiveItem`. |
| **`AudioService`** | — | Server relay for SFX/Music/Volume routes. | **Unauthenticated broadcast relay** (see Security Issues). |

### Client Controllers (`ReplicatedStorage.Main.Controllers`)

| Controller | AutoRoutes | Current Role |
|---|---|---|
| **`RNGController`** | `EconomyService`, `RNGService`, `MarketService`, `UpgradeService` | Roll/QuickRoll/AutoRoll buttons, roll reveal animations (`MainRoll`, `QuickRoll`, `MultipleRoll`), pass/roll-gate checks (`AutoRoll` @ 150 rolls, `QuickRoll` @ 10,000 rolls), roll speed scaling. |
| **`InventoryController`** | `CardService` | Displays rolled cards, rarity gradients, Attack/Support equip slots. |
| **`BackpackController`** | `BackpackService`, `RNGService` | Displays stackable consumables (`InstantRoll`, `LuckPotion`), use buttons, active potion timer HUD (`PotionsContainer`). |
| **`LevelController`** | `EconomyService` | Tweens `Bottom.LevelBar` fill and level-up pulse. |
| **`UpgradesController`** | `UpgradeService`, `RNGService`, `EconomyService` | Renders upgrade rows (`+1`, `+5`, `+10`), upgrade point progress bar. |
| **`QuestController`** | `QuestService` | Renders daily quests, progress bars, claim buttons, refresh countdown. |
| **`LeaderboardController`** | `LeaderboardService` | Populates `LeaderboardFrame` from server snapshots. |
| **`CodesController`** | — | Invokes `CodesService.Redeem`, displays status and expiration countdown. |
| **`AdminCommandController`** | — | Custom autocomplete command bar UI (`StarterGui.Main.Admin`) gated by `Configs.Admin`. |
| **`AudioController`** | `AudioService` | Local SFX/Music registry, preloading, playback, volume groups. |
| **`GameTextController`** | — | Displays `v1.0.0 | Continent (CC Flag) | ServerShortId` in `Bottom.GameText`. |

### Configs (`ReplicatedStorage.Main.Configs`)

| Config | Contents |
|---|---|
| **`DataSchema`** | `VERSION = 1`, default keys: `Rolls`, `Level`, `Xp`, `Pity`, `Cards`, `Equip`, `Upgrades`. (Missing `Items`, `State`, `Quests`, `CodesUsed`, `Progress` which services tack on dynamically.) |
| **`RNG`** | `BANNER_ID = "default"`, `Pity` settings (unused), `MultiRollSizes = { x1=1, x10=10 }`, `AnimationMs = 450`. |
| **`Cards`** | 4 rarities (`Basic`, `Gold`, `AllBlue`, `Secret`), 2 unit types (`Attack`, `Support`), 4 placeholder anime cards (`goku_basic`, `naruto_gold`, `sakura_support`, `gojo_secret`) with `rollPower` denominators (`10`, `1200`, `4500`, `10000`). |
| **`Items`** | 2 consumables: `InstantRoll`, `LuckPotion` (`1.5x` luck for `60s`). |
| **`Upgrades`** | `PointsPerRolls = 1000`; `Luck` (100 lvls), `RollSpeed` (50 lvls), `PotionDuration` (60 lvls). |
| **`Leveling`** | `MaxLevel = 200`, `RollsPerLevel = { base = 1000, pow = 1.18 }`. |
| **`Quests`** | `RefreshSeconds = 86400`, `DailyCount = 5`, 4 sample daily quests (`roll_10`, `roll_50`, `use_potion_1`, `playtime_5`). |
| **`Codes`** | 3 sample codes: `WELCOME`, `LUCKYDAY`, `SECRET100`. |
| **`Monetization`** | Placeholder `0000000` GamePass IDs for `AutoRoll` and `QuickRoll`. |
| **`Admin` & `AdminCommands`** | Hardcoded `OwnerBypass = { [797399348] = true }` (original template creator's UserId!) + autocomplete command definitions. |

---

## 4. Critical Bugs & Security Vulnerabilities Found

These exist in the raw template and **must be fixed or removed** during dissection:

### Security / Exploits
1. **Unrestricted Quest Exploit (`QuestService.Routes.Increment`)**: Any client can fire `QuestService.Increment` with `{ statKey = "Rolls", amount = 999999 }` to instantly complete and claim all quests. This route should be removed (only server services should call `QuestService:Increment`).
2. **Global Audio Griefing (`AudioService.Routes.*`)**: Any client can invoke `PlaySFX`, `PlayAt`, `Music`, `StopMusic`, or `SetVolumes` and the server blindly broadcasts it to **every player in the server**.
3. **Hardcoded Template Creator Admin Backdoor**: UserId `797399348` is whitelisted in both `ServerScriptService.GameStart` (`AC.Whitelist`) and `Configs.Admin` (`OwnerBypass`). Must be removed/replaced with your own UserId.
4. **Non-Persistent Receipt Deduplication (`MarketService`)**: `prof.MetaData.Receipts[purchaseId]` is stored on `prof.MetaData`, while `DataService` only saves `prof.Data`. If a player rejoins before Roblox finishes receipt acknowledgement, a Developer Product could be double-granted.

### Functional Bugs
5. **Luck Multiplier Does Nothing (`RNGService.lua:71-77`)**: `drawerAllWithLuck(mult)` multiplies *every* item's weight by `mult`. Since weighted sampling divides by `total` (which is also multiplied by `mult`), `mult` cancels out completely (`(w * m) / (T * m) == w / T`).
6. **Pity System Is Dead Code**: `Configs.RNG.Pity` and `DataSchema.DEFAULT.Pity` exist, but `RNGService` never reads or updates `Pity`.
7. **Shallow-Cloned Default Profile (`DataService.lua:64`)**: `table.clone(Schema.DEFAULT)` only copies top-level keys. Nested tables (`Cards`, `Equip`, `Upgrades`, `Pity`) are **shared by reference across all new players** in the same server until they leave!
8. **Broken Session Locking (`KVStore.lua:33-38`)**: `acquireLock` calls `MemoryStore:SetAsync()` unconditionally without checking if another server holds the lock, and `DataService` never calls `renewLock` before the 90s TTL expires.
9. **Broken Leaderboard Power (`LeaderboardService.lua:14-28`)**: Reads `d.Inventory.Equipped` and `CardIndex[cardId]` instead of `d.Equip` and `CardsCfg.ById[cardId]`. `deckPow` is always `0`.
10. **Duplicate / Broken Code Redemption (`BackpackService.Routes.RedeemCode`)**: Conflicts with `CodesService.Functions.Redeem`, expects an older `CodesCfg` shape, and writes to `d.Codes` instead of `d.CodesUsed`.
11. **Schema Drift (`EconomyService` vs `DataSchema`)**: `DataSchema` defines `Xp`, while `EconomyService` reads/writes `d.Progress`. `Leveling.MaxLevel` is never enforced.
12. **UIManager Startup Sound Bug (`StarterGui.Main.UIManager:204`)**: `sfx("UI_Click")` is called inside the `for` loop during initialization instead of inside the `MouseButton1Click` handler, firing 7 click sounds on join. Also `ShopCardFX` `onBuyClick` is an unfinished `TODO` stub.
13. **PotionsUsed Quest Never Increments**: `Configs.Quests` has a `use_potion_1` quest (`statKey = "PotionsUsed"`), but `BackpackService` never calls `QuestService:Increment(plr, "PotionsUsed", 1)`.

---

## 5. Dissection Checklist (Keep vs. Replace vs. Remove)

Use this breakdown as our starting point when deciding what stays and what gets stripped or replaced:

| Category | Components | Recommendation |
|---|---|---|
| **Core Infrastructure** | `GameCore`, `Promise`, `AsyncTasks`, `MathX`, `GameStart` (Server & Client), `UIStrokeAdjuster`, `FrameAnimator`, `LeftButtonFX` | **Keep & Clean** — Solid foundation. Strip hardcoded creator UserId (`797399348`), remove `GameCore.Examples`, tune `AntiCheat` routes for new services. |
| **Persistence** | `DataService`, `KVStore`, `DataSchema` | **Fix / Replace** — Deep-clone defaults, unify schema fields, and either fix `KVStore` locking or swap to `ProfileStore` / `ProfileService`. |
| **RNG Core** | `RNGService`, `RNGController`, `Configs.RNG` | **Keep & Rewrite Core Math** — Fix luck skewing (boost rarer weights only), wire up Pity, and adapt roll outputs to feed our new backpacker system instead of flat `d.Cards[id]` counts. |
| **Card / Pet System** | `CardService`, `CardPetService`, `InventoryController`, `Configs.Cards`, `ServerStorage.CardTemplate`, `Workspace.Cards` | **Dissect / Replace** — Built specifically for anime cards + 4-slot Attack/Support orbiting pets. Prime candidate to strip or replace with the backpacker item/gear system. |
| **Backpack System** | `BackpackService`, `BackpackController`, `Configs.Items`, `BackpackFrame` | **Replace** — Currently just a 2-item consumable stack list. Will be replaced by the real backpacker management service/controller/UI. |
| **Progression & Meta** | `EconomyService`, `LevelController`, `UpgradeService`, `UpgradesController`, `QuestService`, `QuestController`, `CodesService`, `CodesController` | **Keep Selectively & Harden** — Remove `QuestService.Routes.Increment`, remove `BackpackService.Routes.RedeemCode`, align `Upgrades`/`Quests` with backpacker stats. |
| **Monetization & Social** | `MarketService`, `MarketClient`, `ShopCardFX`, `LeaderboardService`, `LeaderboardController` | **Fix or Strip for MVP** — Fix `LeaderboardService` data paths and `MarketService` receipt persistence, or disable until core loop is ready. |
| **Misc / Unused** | `AudioService` (server broadcast), `AdminCommandController`, `GameTextController`, `ServerStorage.BuyButton`/`DescText`/`RBX_ANIMSAVES` | **Strip / Lockdown** — Lock down or remove `AudioService` client-to-all broadcast; clean up unused `ServerStorage` objects; decide if `AdminCommandController` / `GameTextController` are needed. |
