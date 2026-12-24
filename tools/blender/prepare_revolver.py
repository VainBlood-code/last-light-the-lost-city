"""Convert the supplied Aether Spark Revolver FBX into an embedded GLB."""
import bpy
import os
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SOURCE_DIR = os.path.join(ROOT, "assets", "weapons", "aether_spark_revolver")
TEXTURE_DIR = os.path.join(SOURCE_DIR, "textures")
MAX_TEXTURE_SIZE = 1024


def clear_scene() -> None:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for material in list(bpy.data.materials):
        bpy.data.materials.remove(material)
    for image in list(bpy.data.images):
        if image.users == 0:
            bpy.data.images.remove(image)


def image_node(tree, filename: str, colorspace: str):
    path = os.path.join(TEXTURE_DIR, filename)
    image = bpy.data.images.load(path, check_existing=True)
    image.colorspace_settings.name = colorspace
    if max(image.size) > MAX_TEXTURE_SIZE:
        image.scale(MAX_TEXTURE_SIZE, MAX_TEXTURE_SIZE)
    node = tree.nodes.new("ShaderNodeTexImage")
    node.image = image
    return node


def make_material() -> bpy.types.Material:
    material = bpy.data.materials.new("Aether Spark Revolver")
    material.use_nodes = True
    tree = material.node_tree
    tree.nodes.clear()
    output = tree.nodes.new("ShaderNodeOutputMaterial")
    shader = tree.nodes.new("ShaderNodeBsdfPrincipled")
    tree.links.new(shader.outputs["BSDF"], output.inputs["Surface"])

    base = image_node(tree, "Aether Spark Revolver_BaseColor.png", "sRGB")
    emission = image_node(tree, "Aether Spark Revolver_Emission.png", "sRGB")
    normal = image_node(tree, "Aether Spark Revolver_Normal.png", "Non-Color")
    roughness = image_node(tree, "Aether Spark Revolver_Roughness.png", "Non-Color")
    metallic = image_node(tree, "Aether Spark Revolver_Metallic.png", "Non-Color")
    tree.links.new(base.outputs["Color"], shader.inputs["Base Color"])
    emission_input = shader.inputs.get("Emission") or shader.inputs.get("Emission Color")
    if emission_input:
        tree.links.new(emission.outputs["Color"], emission_input)
        strength = shader.inputs.get("Emission Strength")
        if strength:
            strength.default_value = 2.0
    tree.links.new(roughness.outputs["Color"], shader.inputs["Roughness"])
    tree.links.new(metallic.outputs["Color"], shader.inputs["Metallic"])
    normal_node = tree.nodes.new("ShaderNodeNormalMap")
    tree.links.new(normal.outputs["Color"], normal_node.inputs["Color"])
    tree.links.new(normal_node.outputs["Normal"], shader.inputs["Normal"])
    return material


def normalize_and_pack(mesh: bpy.types.Object, target_barrel_length: float = 0.32) -> None:
    bpy.context.view_layer.objects.active = mesh
    mesh.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    mesh.select_set(False)

    points = [vertex.co.copy() for vertex in mesh.data.vertices]
    min_y = min(point.y for point in points)
    max_y = max(point.y for point in points)
    barrel_length = max_y - min_y
    if barrel_length <= 0.001:
        raise RuntimeError("Could not determine revolver barrel axis")
    factor = target_barrel_length / barrel_length
    center_x = (min(point.x for point in points) + max(point.x for point in points)) * 0.5
    min_z = min(point.z for point in points)
    max_z = max(point.z for point in points)
    # Put the origin near the grip center so the weapon can mount at the
    # character's hand without a large compensating transform.
    grip_center_z = min_z + (max_z - min_z) * 0.2
    center_y = (min_y + max_y) * 0.5

    for vertex in mesh.data.vertices:
        source_x, source_y, source_z = vertex.co.x, vertex.co.y, vertex.co.z
        # Convert the FBX's long Y axis to Blender Z so exported GLB Y points
        # along the barrel. The model's vertical grip becomes GLB -Z.
        vertex.co.x = (source_x - center_x) * factor
        vertex.co.y = (source_z - grip_center_z) * factor
        vertex.co.z = (source_y - center_y) * factor
    mesh.data.update()

    for node in mesh.active_material.node_tree.nodes:
        if node.type == "TEX_IMAGE" and node.image:
            node.image.pack()


def main() -> None:
    clear_scene()
    source = os.path.join(SOURCE_DIR, "source", "ugn.fbx")
    bpy.ops.import_scene.fbx(filepath=source, global_scale=0.01, automatic_bone_orientation=True)
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    gun = next((obj for obj in meshes if any(mat and "Aethergun" in mat.name for mat in obj.data.materials)), None)
    if gun is None:
        raise RuntimeError("Aether Spark Revolver mesh was not found in the FBX")
    for obj in meshes:
        if obj != gun:
            bpy.data.objects.remove(obj, do_unlink=True)

    material = make_material()
    gun.data.materials.clear()
    gun.data.materials.append(material)
    normalize_and_pack(gun)
    destination = os.path.join(SOURCE_DIR, "aether_spark_revolver.glb")
    bpy.ops.object.select_all(action="DESELECT")
    gun.select_set(True)
    bpy.context.view_layer.objects.active = gun
    bpy.ops.export_scene.gltf(
        filepath=destination,
        export_format="GLB",
        export_animations=False,
        export_materials="EXPORT",
        export_apply=True,
    )
    print("Prepared", destination)


if __name__ == "__main__":
    main()
