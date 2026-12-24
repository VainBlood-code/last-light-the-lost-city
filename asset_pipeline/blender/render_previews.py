"""Blender 3.6 visual QA preview renderer for LAST LIGHT: THE LOST CITY.

Usage:
    blender --background --python asset_pipeline/blender/render_previews.py -- assets/characters/survivor.glb ...

If no asset paths are passed after `--`, scans `assets/` for `.blend`, `.glb`, and `.gltf` files.
Never modifies or overwrites source asset files.
"""
import math
import os
import sys
import bpy
from mathutils import Vector

OUT_DIR = os.path.abspath(os.path.join("docs", "previews"))
RES_X = 768
RES_Y = 768
EEVEE_SAMPLES = 16


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def load_asset(path: str) -> None:
    ext = os.path.splitext(path)[1].lower()
    if ext == ".blend":
        bpy.ops.wm.open_mainfile(filepath=path)
    elif ext in (".glb", ".gltf"):
        clear_scene()
        bpy.ops.import_scene.gltf(filepath=path)
    else:
        raise ValueError(f"Unsupported extension: {ext}")


def compute_bounds():
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not meshes:
        return None
    depsgraph = bpy.context.evaluated_depsgraph_get()
    min_v = Vector((float("inf"), float("inf"), float("inf")))
    max_v = Vector((float("-inf"), float("-inf"), float("-inf")))
    for obj in meshes:
        eval_obj = obj.evaluated_get(depsgraph)
        for corner in eval_obj.bound_box:
            world_c = obj.matrix_world @ Vector(corner)
            min_v.x = min(min_v.x, world_c.x)
            min_v.y = min(min_v.y, world_c.y)
            min_v.z = min(min_v.z, world_c.z)
            max_v.x = max(max_v.x, world_c.x)
            max_v.y = max(max_v.y, world_c.y)
            max_v.z = max(max_v.z, world_c.z)
    center = (min_v + max_v) * 0.5
    size = max_v - min_v
    radius = max(size.x, size.y, size.z) * 0.5
    return center, size, max(radius, 0.25)


def setup_studio(center: Vector, radius: float) -> None:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = EEVEE_SAMPLES
    scene.render.resolution_x = min(RES_X, 1024)
    scene.render.resolution_y = min(RES_Y, 1024)
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"

    # Neutral studio world background
    world = bpy.data.worlds.new("StudioWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.14, 0.16, 0.19, 1.0)
        bg.inputs[1].default_value = 1.0

    # Key light
    key_data = bpy.data.lights.new("KeyLight", type="SUN")
    key_data.energy = 3.0
    key_obj = bpy.data.objects.new("KeyLight", key_data)
    bpy.context.collection.objects.link(key_obj)
    key_obj.rotation_euler = (math.radians(52), 0.0, math.radians(38))

    # Fill light
    fill_data = bpy.data.lights.new("FillLight", type="AREA")
    fill_data.energy = 120.0 * (radius ** 1.5)
    fill_data.size = radius * 2.5
    fill_obj = bpy.data.objects.new("FillLight", fill_data)
    bpy.context.collection.objects.link(fill_obj)
    fill_obj.location = center + Vector((-radius * 2.8, -radius * 2.2, radius * 1.4))
    direction = center - fill_obj.location
    fill_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()

    # Camera framing from a 3/4 front angle
    cam_data = bpy.data.cameras.new("PreviewCam")
    cam_data.lens = 50.0
    cam_data.clip_start = 0.05
    cam_data.clip_end = max(100.0, radius * 20.0)
    cam_obj = bpy.data.objects.new("PreviewCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    fov = 2.0 * math.atan((cam_data.sensor_width * 0.5) / cam_data.lens)
    dist = (radius / math.sin(fov * 0.5)) * 1.65
    offset = Vector((0.68, -0.82, 0.42)).normalized() * dist
    cam_obj.location = center + offset
    aim = center - cam_obj.location
    cam_obj.rotation_euler = aim.to_track_quat("-Z", "Y").to_euler()


def discover_assets() -> list[str]:
    found = []
    for root, _, files in os.walk("assets"):
        for name in sorted(files):
            if os.path.splitext(name)[1].lower() in (".blend", ".glb", ".gltf"):
                found.append(os.path.join(root, name))
    return found


def parse_cli_assets() -> list[str]:
    if "--" in sys.argv:
        args = sys.argv[sys.argv.index("--") + 1:]
        if args:
            return args
    return discover_assets()


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    targets = parse_cli_assets()
    if not targets:
        print("No assets found to preview.")
        return

    ok_count = 0
    for rel_path in targets:
        abs_path = os.path.abspath(rel_path)
        name = os.path.splitext(os.path.basename(abs_path))[0]
        out_path = os.path.join(OUT_DIR, f"{name}.png")
        try:
            if not os.path.exists(abs_path):
                raise FileNotFoundError(abs_path)
            load_asset(abs_path)
            bounds = compute_bounds()
            if bounds is None:
                raise RuntimeError("No mesh objects found in asset.")
            center, _size, radius = bounds
            setup_studio(center, radius)
            bpy.context.scene.render.filepath = out_path
            bpy.ops.render.render(write_still=True)
            print(f"[PREVIEW OK] {rel_path} -> {out_path}")
            ok_count += 1
        except Exception as exc:
            print(f"[PREVIEW FAIL] {rel_path}: {exc}")

    print(f"=== Done: {ok_count}/{len(targets)} previews rendered ===")


if __name__ == "__main__":
    main()
