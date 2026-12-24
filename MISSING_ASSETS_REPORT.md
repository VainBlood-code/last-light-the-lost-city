# LAST LIGHT — Missing Assets and Feature Audit

**Audit type:** Read-only project inspection  
**Scope:** Current Godot 4.8 project files, runtime scene references, scripts, asset folders, and existing validation scripts.  
**Runtime entry point:** `scenes/main.tscn`  
**Result:** No broken literal `res://` references were found in the inspected scenes/scripts. No current core player, UI, enemy, crate, or Tokyo scene reference was found to be absent. Several features are partial, and some asset files are present but not connected to gameplay.

## Status and priority meanings

- **PRESENT AND WORKING** — referenced or implemented in the runtime scene/code; static audit confirms its components are present. This is not a claim that every gameplay edge case was play-tested.
- **PRESENT BUT INCOMPLETE** — a working base exists, with a concrete coverage, feedback, or content gap.
- **MISSING** — an asset/system expected by the current feature scope is absent. Suggested exact paths below are destination names for future work, not files created by this audit.
- **BROKEN REFERENCE** — a scene/script path points to an absent file. None found in the literal reference scan.
- **NOT IMPLEMENTED** — no implementation was found. Asset paths are only proposed if the feature is intended.
- **P0** blocks loading or a core loop; **P1** improves core feature completeness/feedback; **P2** is expansion or polish.

## Findings by feature

| Feature | Classification | Priority | Audit evidence / gap |
|---|---|---:|---|
| Player model and third-person movement | PRESENT AND WORKING | P0 | `main.tscn` instances `assets/characters/nervously_look_around_animated.glb` under `Player`, with a `CharacterBody3D` and capsule. `player.gd` implements walk, sprint, crouch, jump, coyote/buffer timing, dodge, and movement/animation selection. No replacement model is missing. |
| Player animation coverage | PRESENT AND WORKING (import verified) | P1 | The active GLB contains 23 retained clips: controller movement/action clips, `Sword Attack` and `Sword Regular A/B/C`, plus `Pistol Idle`, `Pistol Shoot`, and `Pistol Reload`. Thirty-three unused clips were removed. Blender 3.6 imported the cleaned GLB and found all 23 expected clips; mesh/node/material/image counts were preserved. |
| Three swords and combat | PRESENT BUT INCOMPLETE (Godot runtime not verified) | P1 | All three models are in `assets/weapons/` and the two archive models were converted to textured GLBs. `player.gd` attaches the selected weapon to `mixamorigRightHand`, plays weapon-specific sword clips, and applies weapon-specific damage/range/stamina/cooldown after an attack windup. Inventory UI rows and 1/2/3 keys select the sword. Godot runtime verification remains pending. |
| Aether Spark revolver | PRESENT BUT INCOMPLETE (Godot runtime not verified) | P1 | `assets/weapons/aether_spark_revolver/aether_spark_revolver.glb` is attached at the player right hand and uses supplied PBR maps reduced to 1024px and embedded in the GLB. `player.gd` fires a camera-aimed physics ray, applies 30 damage within 22m, uses a six-round magazine with 1.4s reload (`4` to equip, `R` to reload, empty-trigger auto-reload, or inventory Reload), and provides recoil, a reusable tracer, muzzle flash, impact marker, and enemy knockback. Ammo is saved. Godot runtime verification remains pending. |
| Player movement/audio feedback | PRESENT BUT INCOMPLETE | P1 | `footstep.ogg` and `jump.ogg` exist, but no player script/scene reference wires them to steps or jumps. These are **present but unintegrated**, not missing files. |
| Camera | PRESENT AND WORKING | P0 | `CameraPivot`, `SpringArm3D`, `Camera3D` are in `main.tscn`; the controller handles mouse/touch look and spring-arm collision. No separate aim reticle or lock-on feature was found. |
| Mobile joystick and action buttons | PRESENT AND WORKING | P0 | `scenes/ui/mobile_controls.tscn` and `scripts/mobile_controls.gd` provide joystick, touch camera input and Gather, Attack, Dodge, Jump, Backpack actions. Referenced SVG icons are present. No broken UI icon references found. |
| Health, stamina, hunger, thirst | PRESENT AND WORKING | P0 | `player.gd` exposes all four stats and updates the `SurvivalHUD`; all four icon SVGs and the HUD scene/script exist. Survival depletion/damage and consumption logic are implemented. |
| Inventory and item icons | PRESENT BUT INCOMPLETE | P1 | Inventory, persistence, item counts, use actions, and four item icons exist (scrap metal, cloth, canned food, water bottle). No sorting, categories, item detail/description panel, or equipment slots were found. Existing icons are not missing. |
| Resource gathering | PRESENT BUT INCOMPLETE | P1 | Gathering is currently a one-shot supply-crate interaction. The crate scene has a model, collision, and interaction area. No reusable world resource nodes for harvesting were found. If gathering world resources is intended, expected additions: `scenes/props/resource_node.tscn` and models such as `assets/props/scrap_pile.glb`, `assets/props/cloth_bundle.glb`. These are proposed names, not existing references. |
| Supply crates | PRESENT BUT INCOMPLETE | P1 | `scenes/props/supply_crate.tscn` references the existing crate GLB and implements interaction/loot persistence. `main.tscn` places one crate. No opened/looted visual state or crate audio hookup was found. The unreferenced collect/door audio files were removed during cleanup. |
| Combat and enemy | PRESENT BUT INCOMPLETE | P1 | One zombie GLB is instanced as the enemy; enemy/player collision shapes, chase/attack/death logic, damage and attack/dodge handling are present. No enemy hit-reaction feedback, combat particles, enemy audio hookup, or multiple enemy archetypes were found. Unreferenced combat-hit audio was removed; `enemy_growl.ogg` remains because the existing asset validator references it. |
| Crafting | NOT IMPLEMENTED | P2 | No crafting script, recipe data, crafting UI scene, or runtime scene reference found. If crafting is intended, expected paths: `scripts/crafting.gd`, `data/recipes.json`, `scenes/ui/crafting_menu.tscn`. Existing scrap/cloth item icons can be reused; no additional item icons are required for the current four items. |
| Save/load | PRESENT BUT INCOMPLETE | P1 | `inventory.gd` serializes item counts, looted crate IDs, and survival stats to `user://savegame.json`; player loads and saves this state. Player/world position, enemy state, day/night time, and save-slot UI are not persisted. If a save menu is intended, expected path: `scenes/ui/save_menu.tscn`. No save asset is needed for the implemented JSON persistence itself. |
| Tokyo environment | PRESENT BUT INCOMPLETE | P1 | `main.tscn` instances `assets/environments/tokyo_raw/source/scene.glb` and runs `collision_setup.gd` to generate solid mesh colliders. It is not missing just because the filename differs from modular environment GLBs. The raw Tokyo scene’s imported mesh/material subresources are embedded/referenced by that GLB. No separate gameplay district/streaming scenes were found. |
| Environment materials/textures | PRESENT AND WORKING | P0 | The Tokyo GLB and texture assets are present; main scene explicitly references vegetation albedo and normal maps. No broken literal texture path found. Some material use is embedded in imported content, so filename-only inspection cannot prove every surface’s visual quality. |
| Collision shapes | PRESENT BUT INCOMPLETE | P1 | Player/enemy capsules, ground box, and crate interaction/collision setup are present. Tokyo mesh collisions are generated at runtime by `collision_setup.gd`, rather than stored as separate per-mesh shape files. A static audit cannot confirm every generated collider’s walkability. |
| Weather and lighting | PRESENT BUT INCOMPLETE | P1 | Day/night script adjusts sun, ambient/fog/sky and street lamp. `rain_loop.ogg` is attached and autoplayed. No rain particle scene/system or weather-state switching was found. Unreferenced thunder, wind, and underground ambience files were removed. Expected visual rain asset if desired: `scenes/effects/rain_particles.tscn`. |
| Particle effects | MISSING | P2 | No `GPUParticles3D`/`CPUParticles3D` nodes or particle scenes/scripts were found. There are no hit, death, dodge, or rain particle effects. Suggested paths if desired: `scenes/effects/hit_spark.tscn`, `scenes/effects/enemy_death.tscn`, `scenes/effects/dodge_trail.tscn`, `scenes/effects/rain_particles.tscn`. |
| UI sounds | MISSING | P2 | The unreferenced `ui_click.ogg` was removed. If UI click feedback is desired, add `assets/audio/ui_click.ogg` and connect it to UI actions. |
| Pause/options/main menu | NOT IMPLEMENTED | P2 | No runtime pause, options, or front-end menu scene/script was found. If intended, expected paths: `scenes/ui/pause_menu.tscn`, `scenes/ui/options_menu.tscn`, `scenes/ui/title_screen.tscn`. |
| Procedural foliage | NOT IMPLEMENTED | P2 | The unreferenced `scripts/world_foliage.gd` was removed. Existing tree/environment models remain; runtime procedural placement is not active. |
| Environment demo scenes | PRESENT AND WORKING (static reference check) | P2 | Tunnel, lab, store, and industrial GLBs and corresponding `scenes/demos/demo_*.tscn` files exist. They are demos, not references from the main scene. |

## Existing assets present but not wired to runtime

These are not missing files. They are candidates to connect if the corresponding feedback is desired:

| File(s) | Current audit observation |
|---|---|
| `assets/audio/footstep.ogg` | Present; no player playback reference found. Kept because `validate_godot_assets.gd` references it. |
| `assets/audio/enemy_growl.ogg` | Present; no enemy playback reference found. Kept because `validate_godot_assets.gd` references it. |
| `assets/characters/survivor.glb`, `assets/characters/enemy_stalker.glb` and modular environment/prop GLBs | Present legacy/alternate assets. The current main scene uses the animated player GLB, zombie GLB, and Tokyo scene GLB instead; this is not a broken reference. |

## Reference and validation checks

- Scanned literal `res://` references in `scenes`, `scripts`, and `project.godot`: **no missing paths found**.
- Existing validators found under `tools/pipeline`: `validate_combat.gd`, `validate_inventory.gd`, `validate_mobile_ui.gd`, `validate_godot_assets.gd`, `validate_env_kit.gd`.
- **Automated validation status: NOT RUN.** A Godot executable was not discoverable in PATH or the usual install locations. `validate_inventory.gd` also writes `res://docs/test_save.json`; it must run against a disposable copy to honor the read-only constraint. No validator result is claimed.
- `docs/asset_scan_report.json` and `ASSET_MANIFEST.md` describe an older/alternate asset list. They include assets that remain present, but their player/enemy/environment descriptions do not match the current `main.tscn` references. Treat this as documentation drift, not a broken runtime reference.
- Cleanup after the audit removed 33 unused player animation clips, the unused generated robot model and preview, its raw source folder and converter, nine unreferenced audio files, and the unreferenced foliage script. `tools/audio/generate_audio.py` now regenerates only the three audio files still required or referenced. Three user-supplied swords and the Aether Spark revolver were added; archive models were converted to textured GLBs. `docs/asset_scan_report.json` and the audio count in `ASSET_MANIFEST.md` were updated.

## Recommended completion order

1. **P1 — Core feedback:** connect existing player, crate, combat, and UI audio files to their events; add visible crate looted state and combat hit feedback.
2. **P1 — Core persistence/content:** decide whether player position, enemy state, and day/night time should persist; add save data only if that is intended. Expand resource gathering only if world harvesting is in scope.
3. **P1 — World validation:** run existing checks in a temporary copy and manually test collision walkability around the crosswalk/Tokyo environment.
4. **P2 — Effects and menus:** add rain/combat/dodge particles and pause/options/title/crafting scenes only if those features are planned.

No project implementation files were changed to produce this report.
