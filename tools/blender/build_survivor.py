"""Blender 3.6 script: Build rigged & animated main Survivor character -> GLB."""
import math
import os
import bpy

OUT_PATH = os.path.abspath(os.path.join("assets", "characters", "survivor.glb"))
os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, color, roughness=0.75, metallic=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    return mat


def add_box(name, loc, scale, mat):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    return obj


def add_sphere(name, loc, scale, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.5, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    return obj


def build_armature():
    arm_data = bpy.data.armatures.new("SurvivorRig")
    arm = bpy.data.objects.new("SurvivorRig", arm_data)
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_data.edit_bones

    def bone(name, head, tail, parent=None):
        b = eb.new(name)
        b.head = head
        b.tail = tail
        if parent:
            b.parent = eb[parent]
        return b

    bone("Hips", (0, 0, 0.95), (0, 0, 1.12))
    bone("Spine", (0, 0, 1.12), (0, 0, 1.48), "Hips")
    bone("Head", (0, 0, 1.48), (0, 0, 1.76), "Spine")
    bone("ArmL", (0.24, 0, 1.42), (0.32, 0, 0.92), "Spine")
    bone("ArmR", (-0.24, 0, 1.42), (-0.32, 0, 0.92), "Spine")
    bone("LegL", (0.12, 0, 0.92), (0.12, 0, 0.05), "Hips")
    bone("LegR", (-0.12, 0, 0.92), (-0.12, 0, 0.05), "Hips")

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def bind_to_bone(mesh_obj, arm, bone_name):
    vg = mesh_obj.vertex_groups.new(name=bone_name)
    vg.add([v.index for v in mesh_obj.data.vertices], 1.0, "REPLACE")
    mod = mesh_obj.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    mesh_obj.parent = arm


def make_action(arm, name, frames, fn):
    act = bpy.data.actions.new(name=name)
    arm.animation_data_create()
    arm.animation_data.action = act
    for pb in arm.pose.bones:
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = (0, 0, 0)
        pb.location = (0, 0, 0)
    for f in frames:
        bpy.context.scene.frame_set(f)
        fn(arm.pose.bones, f)
        for pb in arm.pose.bones:
            pb.keyframe_insert(data_path="rotation_euler", frame=f)
            pb.keyframe_insert(data_path="location", frame=f)
    track = arm.animation_data.nla_tracks.new()
    track.name = name
    track.strips.new(name, frames[0], act)
    arm.animation_data.action = None


def main():
    clear_scene()
    m_skin = make_mat("Skin", (0.72, 0.55, 0.42), 0.7)
    m_jacket = make_mat("Jacket", (0.20, 0.27, 0.22), 0.88)
    m_pants = make_mat("Pants", (0.18, 0.18, 0.21), 0.9)
    m_pack = make_mat("Backpack", (0.36, 0.26, 0.16), 0.85)
    m_boot = make_mat("Boots", (0.12, 0.10, 0.08), 0.8)
    m_eye = make_mat("Eyes", (0.06, 0.08, 0.10), 0.2)

    arm = build_armature()

    torso = add_box("Torso", (0, 0, 1.24), (0.42, 0.24, 0.52), m_jacket)
    pack = add_box("Backpack", (0, 0.20, 1.26), (0.32, 0.18, 0.38), m_pack)
    head = add_sphere("Head", (0, 0, 1.64), (0.26, 0.26, 0.30), m_skin)
    eye_l = add_sphere("EyeL", (0.055, -0.115, 1.66), (0.03, 0.02, 0.025), m_eye)
    eye_r = add_sphere("EyeR", (-0.055, -0.115, 1.66), (0.03, 0.02, 0.025), m_eye)
    arm_l = add_box("ArmL", (0.28, 0, 1.18), (0.13, 0.13, 0.48), m_jacket)
    arm_r = add_box("ArmR", (-0.28, 0, 1.18), (0.13, 0.13, 0.48), m_jacket)
    leg_l = add_box("LegL", (0.12, 0, 0.50), (0.16, 0.16, 0.78), m_pants)
    leg_r = add_box("LegR", (-0.12, 0, 0.50), (0.16, 0.16, 0.78), m_pants)
    boot_l = add_box("BootL", (0.12, -0.04, 0.07), (0.17, 0.24, 0.14), m_boot)
    boot_r = add_box("BootR", (-0.12, -0.04, 0.07), (0.17, 0.24, 0.14), m_boot)

    for obj, bname in [
        (torso, "Spine"), (pack, "Spine"),
        (head, "Head"), (eye_l, "Head"), (eye_r, "Head"),
        (arm_l, "ArmL"), (arm_r, "ArmR"),
        (leg_l, "LegL"), (boot_l, "LegL"),
        (leg_r, "LegR"), (boot_r, "LegR"),
    ]:
        bind_to_bone(obj, arm, bname)

    def reset(pb):
        for b in pb:
            b.rotation_euler = (0, 0, 0)
            b.location = (0, 0, 0)

    def idle(pb, f):
        reset(pb)
        s = math.sin(f / 20.0 * math.pi)
        pb["Spine"].rotation_euler = (s * 0.04, 0, 0)
        pb["ArmL"].rotation_euler = (s * 0.05, 0, 0)
        pb["ArmR"].rotation_euler = (-s * 0.05, 0, 0)

    def walk(pb, f):
        reset(pb)
        s = math.sin(f / 12.0 * math.pi)
        pb["LegL"].rotation_euler = (s * 0.45, 0, 0)
        pb["LegR"].rotation_euler = (-s * 0.45, 0, 0)
        pb["ArmL"].rotation_euler = (-s * 0.40, 0, 0)
        pb["ArmR"].rotation_euler = (s * 0.40, 0, 0)

    def run(pb, f):
        reset(pb)
        s = math.sin(f / 8.0 * math.pi)
        pb["Spine"].rotation_euler = (0.18, 0, 0)
        pb["LegL"].rotation_euler = (s * 0.72, 0, 0)
        pb["LegR"].rotation_euler = (-s * 0.72, 0, 0)
        pb["ArmL"].rotation_euler = (-s * 0.65, 0, 0)
        pb["ArmR"].rotation_euler = (s * 0.65, 0, 0)

    def sprint(pb, f):
        reset(pb)
        s = math.sin(f / 6.0 * math.pi)
        pb["Spine"].rotation_euler = (0.30, 0, 0)
        pb["LegL"].rotation_euler = (s * 0.90, 0, 0)
        pb["LegR"].rotation_euler = (-s * 0.90, 0, 0)
        pb["ArmL"].rotation_euler = (-s * 0.82, 0, 0)
        pb["ArmR"].rotation_euler = (s * 0.82, 0, 0)

    def jump(pb, f):
        reset(pb)
        if f in (5, 10):
            pb["Hips"].location = (0, 0, 0.25)
            pb["LegL"].rotation_euler = (0.4, 0, 0)
            pb["LegR"].rotation_euler = (-0.2, 0, 0)
            pb["ArmL"].rotation_euler = (-0.6, 0, 0)
            pb["ArmR"].rotation_euler = (-0.6, 0, 0)

    def crouch(pb, f):
        reset(pb)
        pb["Hips"].location = (0, 0, -0.28)
        pb["Spine"].rotation_euler = (0.28, 0, 0)
        pb["LegL"].rotation_euler = (-0.45, 0, 0)
        pb["LegR"].rotation_euler = (-0.45, 0, 0)

    def attack(pb, f):
        reset(pb)
        if f == 5:
            pb["ArmR"].rotation_euler = (-1.1, 0, 0)
        elif f == 10:
            pb["ArmR"].rotation_euler = (0.9, 0, 0)
            pb["Spine"].rotation_euler = (0.18, 0, 0.25)

    def gather(pb, f):
        reset(pb)
        if f in (5, 10):
            pb["Spine"].rotation_euler = (0.65, 0, 0)
            pb["ArmR"].rotation_euler = (0.7, 0, 0)

    def death(pb, f):
        reset(pb)
        if f >= 10:
            pb["Hips"].rotation_euler = (-1.5, 0, 0)
            pb["Hips"].location = (0, 0, -0.82)

    make_action(arm, "Idle", [0, 10, 20, 30, 40], idle)
    make_action(arm, "Walk", [0, 6, 12, 18, 24], walk)
    make_action(arm, "Run", [0, 4, 8, 12, 16], run)
    make_action(arm, "Sprint", [0, 3, 6, 9, 12], sprint)
    make_action(arm, "Jump", [0, 5, 10, 15], jump)
    make_action(arm, "Crouch", [0, 10, 20], crouch)
    make_action(arm, "Attack", [0, 5, 10, 15], attack)
    make_action(arm, "Gather", [0, 5, 10, 15], gather)
    make_action(arm, "Death", [0, 10, 20], death)

    bpy.ops.export_scene.gltf(
        filepath=OUT_PATH,
        export_format="GLB",
        export_animations=True,
        export_nla_strips=True,
        export_yup=True,
    )
    print(f"Exported Survivor -> {OUT_PATH}")


if __name__ == "__main__":
    main()
