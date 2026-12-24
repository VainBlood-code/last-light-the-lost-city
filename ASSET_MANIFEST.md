# ASSET MANIFEST â€” LAST LIGHT: THE LOST CITY

Autonomous asset-production ledger. Every asset listed here is generated locally using open-source tools (Blender 3.6, Python/NumPy, FFmpeg, Godot 4.8) under a **100% Free / CC0 / Original Procedural** policy.

> **Rule:** Never mark an asset as `VALIDATED` until it has been imported and verified inside Godot.

| Name | Type | Poly Count | Textures / PBR | Source | License | File Path | Generation Method | Import Status | Validation Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Survivor (Main Player) | Character (Rigged, 9 anims) | Low-poly | Principled BSDF colors | Original Procedural | CC0 / Original | `assets/characters/survivor.glb` | Blender 3.6 (`tools/blender/build_survivor.py`) | IMPORTED | VALIDATED |
| Enemy Stalker | Character (Rigged, 5 anims) | Low-poly | Principled BSDF + emission | Original Procedural | CC0 / Original | `assets/characters/enemy_stalker.glb` | Blender 3.6 (`tools/blender/build_enemy.py`) | IMPORTED | VALIDATED |
| Residential Building | Environment (Modular) | Low-poly | Principled BSDF colors | Original Procedural | CC0 / Original | `assets/environments/building_residential.glb` | Blender 3.6 (`tools/blender/build_environment.py`) | IMPORTED | VALIDATED (orientation bug noted) |
| Commercial Building | Environment (Modular) | Low-poly | Principled BSDF colors | Original Procedural | CC0 / Original | `assets/environments/building_commercial.glb` | Blender 3.6 (`tools/blender/build_environment.py`) | IMPORTED | VALIDATED |
| Road Segment | Environment (Modular) | Low-poly | Principled BSDF colors | Original Procedural | CC0 / Original | `assets/environments/road_segment.glb` | Blender 3.6 (`tools/blender/build_environment.py`) | IMPORTED | VALIDATED |
| Sidewalk Segment | Environment (Modular) | Low-poly | Principled BSDF colors | Original Procedural | CC0 / Original | `assets/environments/sidewalk_segment.glb` | Blender 3.6 (`tools/blender/build_environment.py`) | IMPORTED | VALIDATED |
| **Tunnel Section** | Environment (Modular + `-colonly`) | 212 tris | Embedded PBR (concrete, rusted_metal, plastic) | Original Procedural | CC0 / Original | `assets/environments/tunnel_section.glb` | Blender 3.6 (`tools/blender/build_env_kit.py`) | IMPORTED | VALIDATED |
| **Lab Room** | Environment (Modular + `-colonly`) | 120 tris | Embedded PBR (concrete, plastic, rusted_metal, glass) | Original Procedural | CC0 / Original | `assets/environments/lab_room.glb` | Blender 3.6 (`tools/blender/build_env_kit.py`) | IMPORTED | VALIDATED |
| **Store Section** | Environment (Modular + `-colonly`) | 108 tris | Embedded PBR (concrete, wood, rusted_metal, glass) | Original Procedural | CC0 / Original | `assets/environments/store_section.glb` | Blender 3.6 (`tools/blender/build_env_kit.py`) | IMPORTED | VALIDATED |
| **Industrial Structure** | Environment (Modular + `-colonly`) | 156 tris | Embedded PBR (concrete, rusted_metal, asphalt) | Original Procedural | CC0 / Original | `assets/environments/industrial_structure.glb` | Blender 3.6 (`tools/blender/build_env_kit.py`) | IMPORTED | VALIDATED |
| Streetlight | Prop | Low-poly | Principled BSDF + emission | Original Procedural | CC0 / Original | `assets/props/streetlight.glb` | Blender 3.6 (`tools/blender/build_environment.py`) | IMPORTED | VALIDATED |
| Abandoned Car | Vehicle / Prop | Low-poly | Principled BSDF colors | Original Procedural | CC0 / Original | `assets/props/abandoned_car.glb` | Blender 3.6 (`tools/blender/build_environment.py`) | IMPORTED | VALIDATED (orientation bug noted) |
| Dead Tree | Vegetation | Low-poly | Principled BSDF colors | Original Procedural | CC0 / Original | `assets/props/dead_tree.glb` | Blender 3.6 (`tools/blender/build_environment.py`) | IMPORTED | VALIDATED |
| Supply Crate | Interactive Prop | Low-poly | Principled BSDF colors | Original Procedural | CC0 / Original | `assets/props/supply_crate.glb` | Blender 3.6 (`tools/blender/build_environment.py`) | IMPORTED | VALIDATED |
| PBR Texture Set (9 Materials, 37 PNGs) | Textures (256Ã—256 PNG) | N/A | Albedo/Normal/Roughness/Metallic/Emission | Original Procedural | CC0 / Original | `assets/textures/*.png` | Python + NumPy (`tools/textures/generate_textures.py`) | IMPORTED | VALIDATED |
| Audio SFX & Ambience Set (3 OGGs) | Audio (OGG Vorbis) | N/A | N/A | Original Procedural | CC0 / Original | `assets/audio/*.ogg` | Python + NumPy + FFmpeg (`tools/audio/generate_audio.py`) | IMPORTED | VALIDATED |
| Player Sword Set (3 GLBs) | Weapon props (hand-mounted) | N/A | Embedded PBR/emissive | User-provided source assets | Redistribution terms not independently verified | `assets/weapons/glowy_sword.glb`, `assets/weapons/hand_and_a_half_sword.glb`, `assets/weapons/speed_ultra_blade.glb` | Blender 3.6 (`tools/blender/prepare_swords.py` for archive sources) | READY FOR GODOT IMPORT | GODOT RUNTIME PENDING |

| Aether Spark Revolver | Weapon prop (hand-mounted) | N/A | Embedded PBR/emissive; 1024px maps | User-provided source assets | Redistribution terms not independently verified | `assets/weapons/aether_spark_revolver/aether_spark_revolver.glb` | Blender 3.6 (`tools/blender/prepare_revolver.py`) | READY FOR GODOT IMPORT | GODOT RUNTIME PENDING |
