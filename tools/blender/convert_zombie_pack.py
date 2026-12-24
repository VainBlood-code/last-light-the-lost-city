"""Blender 3.6 script: Combine Scary_Zombie_Pack FBXs + texture -> single animated GLB."""
import os
import bpy

RAW_DIR = os.path.abspath(os.path.join("assets", "characters", "scary_zombie_raw"))
BASE_FBX = os.path.join(RAW_DIR, "drowned-undead.fbx")
TEX_PATH = os.path.join(RAW_DIR, "textures", "vgodianoy_basecolor.jpg")
OUT_GLB = os.path.abspath(os.path.join("assets", "characters", "enemy_zombie.glb"))

ANIM_MAP = {
    "Idle": "zombie idle.fbx",
    "Walk": "zombie walk.fbx",
    "Run": "zombie run.fbx",
    "Attack": "zombie attack.fbx",
    "Death": "zombie death.fbx",
}


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def apply_base_texture():
    if not os.path.exists(TEX_PATH):
        print("Texture not found:", TEX_PATH)
        return
    img = bpy.data.images.load(TEX_PATH, check_existing=True)
    for obj in bpy.context.scene.objects:
        if obj.type != "MESH":
            continue
        if not obj.data.materials:
            mat = bpy.data.materials.new("ZombieMat")
            obj.data.materials.append(mat)
        for mat in obj.data.materials:
            if not mat:
                continue
            mat.use_nodes = True
            nt = mat.node_tree
            bsdf = nt.nodes.get("Principled BSDF")
            if bsdf:
                tex = nt.nodes.new("ShaderNodeTexImage")
                tex.image = img
                nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
                bsdf.inputs["Roughness"].default_value = 0.72


def find_armature(objs):
    for o in objs:
        if o.type == "ARMATURE":
            return o
    return None


def main():
    clear_scene()
    bpy.ops.import_scene.fbx(filepath=BASE_FBX)
    base_objs = list(bpy.context.scene.objects)
    base_arm = find_armature(base_objs)
    if base_arm is None:
        raise RuntimeError("No armature found in base FBX: " + BASE_FBX)
    base_arm.name = "ZombieRig"
    base_arm.animation_data_create()
    apply_base_texture()

    # Clear any default action on base
    base_arm.animation_data.action = None

    for anim_name, fbx_file in ANIM_MAP.items():
        path = os.path.join(RAW_DIR, fbx_file)
        if not os.path.exists(path):
            print("[SKIP] Missing:", path)
            continue
        before = set(bpy.context.scene.objects)
        bpy.ops.import_scene.fbx(filepath=path)
        new_objs = [o for o in bpy.context.scene.objects if o not in before]
        anim_arm = find_armature(new_objs)
        if anim_arm and anim_arm.animation_data and anim_arm.animation_data.action:
            act = anim_arm.animation_data.action.copy()
            act.name = anim_name
            track = base_arm.animation_data.nla_tracks.new()
            track.name = anim_name
            strip = track.strips.new(anim_name, int(act.frame_range[0]), act)
            strip.name = anim_name
            print(f"[ACTION] Added {anim_name} ({act.frame_range[0]:.0f}..{act.frame_range[1]:.0f}) from {fbx_file}")
        else:
            print(f"[WARN] No action found in {fbx_file}")
        for o in new_objs:
            bpy.data.objects.remove(o, do_unlink=True)

    bpy.ops.export_scene.gltf(
        filepath=OUT_GLB,
        export_format="GLB",
        export_animations=True,
        export_nla_strips=True,
        export_yup=True,
        export_materials="EXPORT",
    )
    print(f"[EXPORTED] {OUT_GLB}")


if __name__ == "__main__":
    main()
