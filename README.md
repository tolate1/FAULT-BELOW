# FAULT BELOW — 0.4.5e Distinct Vertical Routes
Godot 4.3+, F5. Graybox. T/E at hub character terminal: browse, select or research. Six classes; three require XP and blueprint prerequisites. WASD/mouse/Shift/Space/Ctrl/E; LMB fire, RMB aim, R reload / clear jam, Q ability, G grenade / H cycle unlocked type, T curse selection, M map, Tab build dossier, Esc pause/resume and confirmed abandonment. 10 enemy archetypes, 5 elite modifiers, room-local navigation, eight grenade types, 16 weapon configurations. Five physical card workshops with sequential XP research; starter pool of 10 cards. Card catalog: 43 positive/risk cards and 12 curses; rarity/luck, elemental procs, physical choose-one-of-three free offer in supply room, unknown risk and decline. 3 sectors, shops, wheel, cleanse, caches; selected class persists. [Roadmap](docs/ROADMAP.md) • [GDD](docs/GDD.md) • [QA](docs/QA.md) • [Devlog](docs/devlog/2026-12-01-locations.md).


Roadmap confirmed: 25/107 groups (23.4%); product groups excluding recurring QA 25/101 (24.8%). [Latest verified CI](https://github.com/tolate1/FAULT-BELOW/actions/runs/46664752004). New geometry v5 retains existing topology and adds a concealed panel and independent one-time reserve reward in exploration rooms; maintenance ladder access from v4 is retained. Versions 1–4 remain reconstructible. Full Godot CI (import, 25 test suites, OpenGL smoke) passed on the diagnostic branch with game source identical to main; test fixes ported to main.

Training range: enter from the main menu or hub. Three stationary targets, researched blueprint cycling, ammo reset, shot metrics, and a separate timed movement lane (jump hurdle, crouch tunnel, raised platform). No XP or expedition state changes. Falling below the facility returns hub/practice players to spawn; an expedition ends with a recorded failure instead of hanging. West-side vertical training lane: E mounts a ladder, W/S climb or descend, E/Space detach; a physical shuttle platform moves back and forth. Training weapon, movement, ladder, platform, fall and isolation tests passed in CI 46664752004.

Economy and locations research: starting CR +10 per level (3 levels), supply bundles, bonus caches and shop reroll. Reroll locked until Locations III. Location IV adds a supply cache, V enables T assortment selection at the reroll terminal, VI grants an optional free unlocked starter blueprint in the first sector.

Physical services: analyzer, recycler, duplicator, transformer, medical, blueprint exchange, risk altar, ammo, armor and grenade counters. Each limited to one successful use per sector.

Expanded shop: mystery card, medical kit, portable turret (grenade research III; J deploy), weapon comparison and two-step purchase confirmation.

Gambler and Shopaholic add optional bonus wheels and shops to subsequent sectors; reroll coupon reduces reroll costs. Four additional sequential card researches.

Magnifier reveals pre-generated hidden rewards without changing them; roulette has visible segment dividers and concealed labels for hidden wheels.

Loot caches: fixed supplies, credits, cards, blueprints and traps; hidden risk, T decline, two-E confirmation, boss reward and luck-adjusted odds.

Run event queue and nine persistent field challenges; claim XP from Challenges in main menu. Active-run save not yet implemented.

Sector-entry checkpoints: Continue restores entry state, seed and stock; exiting to menu loses actions since checkpoint. Mid-sector persistence is not implemented.

Safe-room save and exit: preserves already consumed stock, services, cache contents, cleared rooms and paid pending roulette. Combat/active devices and projectiles must finish before saving. Version 1 sector checkpoints still load.

Expedition records: last 50 completed runs, build, seed, outcome, actual damage, accuracy, time, favorite class and weapon, preserved through checkpoints.

Field archive and bestiary: discoveries saved through checkpoints and run settlement; secret challenge routes to advanced classes. Routine visual benchmarks deferred; screenshots on manual workflow dispatch.

Two optional pre-boss event rooms per sector, six deterministic event types, safe-room persistence, risk confirmation and optional failure. Legacy checkpoint layouts retained.

Expanded event catalog: device defense, elite hunt, ordered anomaly pads, timed return, and unknown cache; legacy event catalog preserved.

Hoarder adds two bonus caches per following sector; map has unique room symbols, player location, gate, current objective and event states.

Unique guardians: Warden shield generators and drone, Colony brood and growth fields, Null Subject anchors and telegraphed relocation. Mandatory phase gates and one-time rewards; legacy boss checkpoint version preserved.

Guardian arenas have individual cover, validated helper spawn positions, and a physical exit gate restored with safe-room snapshots.

Choose class, difficulty and manual/random seed in briefing; high/anomalous difficulty changes threats and XP, persisted in checkpoints and records. Actual newly discovered items listed in record details.

Versioned variable room dimensions and ceilings, adaptive corridors, optional elevated key vault with one-time reserve and save support.

Biomes now have different physical combat cover, open-air forest combat/exploration and lower enemy detection range, technical tunnels with telegraphed electrical hazards. Final art and additional authored modules remain.

Geometry v6 adds a deterministic optional loop between adjacent pre-boss side rooms. Existing rooms and mandatory gates are unchanged; v1–5 remain supported. Full CI PASS (46666310007), including real traversal.

Field support: portable scanner and medical beacon share the J slot with the turret, with research at grenade unlock counts 3/5/6. Device stock rotates by shop namespace and reroll revision; kind persists across saves; previous turret saves remain compatible. CI 46668846714 PASS; profile validation follow-up 46669066171 PASS.

Five Alpha portable devices: turret, scanner, medical beacon, field barrier and experimental EMP relay; research counts 3/5/6/7/8. Temporary barrier uses real collision and navigation constraints, EMP uses LOS pulses. Core CI 46671419354 PASS; archive and recurring pulse follow-up 46671684932 PASS.

Geometry v7 adds physical stairs to the research exploration vault and nine transit structural kits, preserving v1–6 layouts. Practice also includes a real stair flight. CI 46673502319 PASS.

Geometry v8 adds 18 structural kits for trade/event rooms, event room navigation and an optional crouch-only service duct in exploration rooms. Earlier geometry versions remain available. CI 46680348601 PASS.

Geometry v9 adds 18 arena structural kits for combat and boss rooms; 45 structural kits total, not fully accepted modules. Legacy geometry remains available. CI 46683688405 PENDING.

Geometry v10 adds six-step stair flights and raised landings to combat and boss rooms; actual traversal still awaits input-driven acceptance. CI 46684892494 PENDING; v9 CI 46683837514 PASS.
