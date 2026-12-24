"""Import the supplied sword sources and export game-ready GLBs."""
import bpy
import os
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
WEAPONS = os.path.join(ROOT, "assets", "weapons")


def clear_scene() -> None:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for material in list(bpy.data.materials):
        bpy.data.materials.remove(material)
    for image in list(bpy.data.images):
        if image.users == 0:
            bpy.data.images.remove(image)


def add_pbr_maps(material, prefix: str, extension: str) -> None:
    material.use_nodes = True
    tree = material.node_tree
    tree.nodes.clear()
    output = tree.nodes.new("ShaderNodeOutputMaterial")
    shader = tree.nodes.new("ShaderNodeBsdfPrincipled")
    tree.links.new(shader.outputs["BSDF"], output.inputs["Surface"])

    def load_map(suffix: str, colorspace: str):
        path = os.path.join(WEAPONS, "hand_and_a_half", "textures", prefix + suffix + extension)
        if not os.path.isfile(path):
            return None
        image = bpy.data.images.load(path, check_existing=True)
        image.colorspace_settings.name = colorspace
        node = tree.nodes.new("ShaderNodeTexImage")
        node.image = image
        return node

    base = load_map("_BaseColor", "sRGB")
    normal = load_map("_Normal", "Non-Color")
    roughness = load_map("_Roughness", "Non-Color")
    metallic = load_map("_Metallic", "Non-Color")
    if base:
        tree.links.new(base.outputs["Color"], shader.inputs["Base Color"])
    if roughness:
        tree.links.new(roughness.outputs["Color"], shader.inputs["Roughness"])
    if metallic:
        tree.links.new(metallic.outputs["Color"], shader.inputs["Metallic"])
    if normal:
        normal_node = tree.nodes.new("ShaderNodeNormalMap")
        tree.links.new(normal.outputs["Color"], normal_node.inputs["Color"])
        tree.links.new(normal_node.outputs["Normal"], shader.inputs["Normal"])


def assign_speed_blade_maps(material) -> None:
    material.use_nodes = True
    tree = material.node_tree
    tree.nodes.clear()
    output = tree.nodes.new("ShaderNodeOutputMaterial")
    shader = tree.nodes.new("ShaderNodeBsdfPrincipled")
    tree.links.new(shader.outputs["BSDF"], output.inputs["Surface"])
    label = material.name.strip()
    prefix = {
        "Tsuka": "Tsuka_",
        "Tsuba": "Tsuba_",
        "Habaki": "Habaki_",
        "Blade": "Blade",
        "The edge of Blade": "The_edge_of_Blade",
    }.get(label, label.replace(" ", "_"))

    def image_map(suffix: str):
        path = os.path.join(WEAPONS, "speed_ultra_blade", "textures", prefix + suffix + ".jpg")
        if not os.path.isfile(path):
            return None
        image = bpy.data.images.load(path, check_existing=True)
        image.colorspace_settings.name = "sRGB" if suffix == "_albedo" else "Non-Color"
        node = tree.nodes.new("ShaderNodeTexImage")
        node.image = image
        return node

    base = image_map("_albedo")
    normal = image_map("_normal")
    roughness = image_map("_roughness")
    metallic = image_map("_metallic")
    if base:
        tree.links.new(base.outputs["Color"], shader.inputs["Base Color"])
    if roughness:
        tree.links.new(roughness.outputs["Color"], shader.inputs["Roughness"])
    if metallic:
        tree.links.new(metallic.outputs["Color"], shader.inputs["Metallic"])
    if normal:
        normal_node = tree.nodes.new("ShaderNodeNormalMap")
        tree.links.new(normal.outputs["Color"], normal_node.inputs["Color"])
        tree.links.new(normal_node.outputs["Normal"], shader.inputs["Normal"])


def normalize_to_grip(target_length: float = 1.05, grip_at_max_y: bool = False) -> None:
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    if not meshes:
        raise RuntimeError("Sword source did not contain a mesh")
    for obj in meshes:
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        obj.select_set(False)

    all_points = [vertex.co.copy() for obj in meshes for vertex in obj.data.vertices]
    min_y = min(point.y for point in all_points)
    max_y = max(point.y for point in all_points)
    length = max_y - min_y
    if length <= 0.001:
        raise RuntimeError("Could not determine sword length along its up axis")
    factor = target_length / length
    center_x = (min(point.x for point in all_points) + max(point.x for point in all_points)) * 0.5
    center_z = (min(point.z for point in all_points) + max(point.z for point in all_points)) * 0.5
    for obj in meshes:
        for vertex in obj.data.vertices:
            source_x, source_y, source_z = vertex.co.x, vertex.co.y, vertex.co.z
            # GLB is Y-up. Blender export maps its Z-up axis to GLB Y, so
            # put the grip-to-tip direction on Blender Z before exporting.
            vertex.co.x = (source_x - center_x) * factor
            vertex.co.y = (source_z - center_z) * factor
            vertical = max_y - source_y if grip_at_max_y else source_y - min_y
            vertex.co.z = vertical * factor
        obj.data.update()
    bpy.ops.object.select_all(action="SELECT")
    for material in bpy.data.materials:
        if material.use_nodes:
            for node in material.node_tree.nodes:
                if node.type == "TEX_IMAGE" and node.image:
                    node.image.pack()


def export_glb(path: str) -> None:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        export_animations=False,
        export_materials="EXPORT",
        export_apply=True,
    )


def main() -> None:
    clear_scene()
    hand_source = os.path.join(WEAPONS, "hand_and_a_half", "source", "UV.obj")
    bpy.ops.import_scene.obj(filepath=hand_source, axis_forward="-Z", axis_up="Y")
    for material in bpy.data.materials:
        add_pbr_maps(material, "UV_blinn1SG", ".png")
    normalize_to_grip(1.05)
    export_glb(os.path.join(WEAPONS, "hand_and_a_half_sword.glb"))

    clear_scene()
    speed_source = os.path.join(WEAPONS, "speed_ultra_blade", "source", "SU-Blade.fbx")
    bpy.ops.import_scene.fbx(filepath=speed_source, global_scale=0.1, automatic_bone_orientation=True)
    for material in bpy.data.materials:
        assign_speed_blade_maps(material)
    normalize_to_grip(1.05, grip_at_max_y=True)
    export_glb(os.path.join(WEAPONS, "speed_ultra_blade.glb"))

    print("Prepared hand_and_a_half_sword.glb and speed_ultra_blade.glb")


if __name__ == "__main__":
    main()
