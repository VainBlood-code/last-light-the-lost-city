# LAST LIGHT — Asset Completion Checklist

This checklist records current gaps from the read-only audit. Check items off only after the asset/system exists, its scene/script references resolve, and the existing validation/manual runtime check confirms it.

## P0 — Keep the current core scene loadable

- [x] Main scene points to an existing animated player model, enemy model, Tokyo environment, UI scenes, and scripts.
- [x] Player, enemy, ground, and crate collision components are present in the scene/code.
- [x] Mobile controls, survival HUD, and four current item icon files are present.
- [x] Three sword models and the Aether Spark revolver are present, with weapon selection, attack/fire animations, damage, ammo, reload, recoil, and hit knockback wired.
- [ ] Verify right-hand alignment, shot direction, recoil, and attack timing in Godot when the engine is available.
- [x] Literal `res://` path scan found no missing references.
- [ ] Run existing Godot validators in a disposable copy when the Godot 4.8 executable is available. (Not run in this audit: executable not found.)

## P1 — Complete core feedback and content

- [ ] Wire `assets/audio/footstep.ogg` and `assets/audio/enemy_growl.ogg` to gameplay events, if desired. These files remain because the existing asset validator references them.
- [ ] Add a looted/open appearance to the existing supply crate, or document that a consumed crate remains visually unchanged.
- [ ] Verify generated Tokyo colliders and crosswalk/road walkability in a runtime play test.
- [ ] Decide whether saving player/world position, enemy state, and day/night time is required; current save state covers inventory, looted crate IDs, and survival stats only.
- [ ] Decide whether harvesting world resources beyond the one placed crate is in scope. If yes, add `scenes/props/resource_node.tscn`, `assets/props/scrap_pile.glb`, and `assets/props/cloth_bundle.glb` (or approved project naming).

## P2 — Optional feature additions

- [ ] Crafting (currently not implemented): `scripts/crafting.gd`, `data/recipes.json`, `scenes/ui/crafting_menu.tscn`.
- [ ] Visual rain (currently only rain audio): `scenes/effects/rain_particles.tscn`.
- [ ] Combat/dodge visual effects: `scenes/effects/hit_spark.tscn`, `scenes/effects/enemy_death.tscn`, `scenes/effects/dodge_trail.tscn`.
- [ ] Pause/options/title screens if intended: `scenes/ui/pause_menu.tscn`, `scenes/ui/options_menu.tscn`, `scenes/ui/title_screen.tscn`.
- [ ] Add sound effects again only if those events are implemented and needed; unused audio files were removed.
- [ ] Recreate procedural foliage only if runtime foliage placement is intended; its unreferenced script was removed.
- [ ] Update `ASSET_MANIFEST.md` and `docs/asset_scan_report.json` to describe current main scene references; their player/enemy/environment entries are stale relative to `scenes/main.tscn`.

## Current files that already satisfy asset needs

- [x] Player: `assets/characters/nervously_look_around_animated.glb`
- [x] Enemy: `assets/characters/enemy_zombie.glb`
- [x] Tokyo scene: `assets/environments/tokyo_raw/source/scene.glb`
- [x] Crate: `assets/props/supply_crate.glb` and `scenes/props/supply_crate.tscn`
- [x] Four survival/item HUD icons and four item icons under `assets/ui/icons/`
- [x] Three swords: `assets/weapons/glowy_sword.glb`, `assets/weapons/hand_and_a_half_sword.glb`, `assets/weapons/speed_ultra_blade.glb`
- [x] Revolver: `assets/weapons/aether_spark_revolver/aether_spark_revolver.glb`
- [x] Rain loop: `assets/audio/rain_loop.ogg`
- [x] Main environment vegetation textures: `assets/textures/vegetation_albedo.png`, `assets/textures/vegetation_normal.png`

The original audit was read-only. The subsequent cleanup and sword integration described below modified the project assets and implementation.

## Cleanup applied after the audit

- Removed 33 animation clips that gameplay does not use. Kept movement/action clips, four sword attack clips, and three pistol clips; Blender import found all 23 retained clips.
- Removed the unused generated robot model, preview, raw source folder, and converter.
- Removed nine audio files with no runtime or validator references, plus the unreferenced `scripts/world_foliage.gd`.
- Updated `tools/audio/generate_audio.py` so it no longer regenerates the removed audio files.
- Added the three sword models; `tools/blender/prepare_swords.py` rebuilds the two archive-derived GLBs with embedded textures.
- Kept `footstep.ogg` and `enemy_growl.ogg` because `validate_godot_assets.gd` refers to them.
- Added the Aether Spark Revolver with embedded 1024px PBR maps, pistol animation clips, six-shot ammo, reload, hitscan damage, recoil, tracer/impact feedback, and enemy knockback.
