"""Blender 3.6 script: Build modular environment kit sample set (Z-up, PBR-textured, collision meshes).

Sample set:
  1. assets/environments/tunnel_section.glb
  2. assets/environments/lab_room.glb
  3. assets/environments/store_section.glb
  4. assets/environments/industrial_structure.glb
"""
import json
import os
import bpy

TEX_DIR = os.path.abspath(os.path.join("assets", "textures"))
OUT_DIR = os.path.abspath(os.path.join("assets", "environments"))
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_pbr_mat(name: str, tex_prefix: str, emission_color=None, emission_strength=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")

    def load_img(suffix, non_color=False):
        path = os.path.join(TEX_DIR, f"{tex_prefix}_{suffix}.png")
        if not os.path.exists(path):
            return None
        img = bpy.data.images.load(path, check_existing=True)
        if non_color:
            img.colorspace_settings.name = "Non-Color"
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = img
        return tex

    t_col = load_img("albedo", non_color=False)
    if t_col:
        nt.links.new(t_col.outputs["Color"], bsdf.inputs["Base Color"])

    t_rough = load_img("roughness", non_color=True)
    if t_rough:
        nt.links.new(t_rough.outputs["Color"], bsdf.inputs["Roughness"])

    t_metal = load_img("metallic", non_color=True)
    if t_metal:
        nt.links.new(t_metal.outputs["Color"], bsdf.inputs["Metallic"])

    t_norm = load_img("normal", non_color=True)
    if t_norm:
        nmap = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(t_norm.outputs["Color"], nmap.inputs["Color"])
        nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])

    if emission_color:
        bsdf.inputs["Emission"].default_value = (*emission_color, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def add_box(name: str, loc: tuple, scale: tuple, mat=None):
    """Add a box in Blender native Z-up coordinates with applied scale."""
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if mat:
        obj.data.materials.append(mat)
    return obj


def add_cyl(name: str, loc: tuple, radius: float, depth: float, mat=None, rot=(0, 0, 0), verts=12):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if mat:
        obj.data.materials.append(mat)
    return obj


def count_tris() -> int:
    total = 0
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH" and not obj.name.endswith("-colonly"):
            for poly in obj.data.polygons:
                total += max(1, len(poly.vertices) - 2)
    return total


def export_glb(filename: str) -> dict:
    tris = count_tris()
    out_path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        export_yup=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    print(f"[EXPORTED] {filename} ({tris} tris) -> {out_path}")
    return {"file": filename, "tris": tris}


def build_tunnel():
    clear_scene()
    m_conc = make_pbr_mat("TunnelConcrete", "concrete")
    m_rust = make_pbr_mat("TunnelMetal", "rusted_metal")
    m_emit = make_pbr_mat("EmergencyLight", "plastic", emission_color=(1.0, 0.55, 0.18), emission_strength=3.0)

    # 6m wide x 8m long x 4m tall tunnel segment
    add_box("Floor", (0, 0, 0.1), (6.0, 8.0, 0.2), m_conc)
    add_box("WallL", (-2.85, 0, 2.0), (0.3, 8.0, 4.0), m_conc)
    add_box("WallR", (2.85, 0, 2.0), (0.3, 8.0, 4.0), m_conc)
    add_box("Ceiling", (0, 0, 3.9), (6.0, 8.0, 0.2), m_conc)
    # Structural ribs
    for y in (-3.0, 0.0, 3.0):
        add_box(f"RibL_{y}", (-2.6, y, 2.0), (0.2, 0.25, 3.6), m_rust)
        add_box(f"RibR_{y}", (2.6, y, 2.0), (0.2, 0.25, 3.6), m_rust)
        add_box(f"RibTop_{y}", (0, y, 3.7), (5.4, 0.25, 0.2), m_rust)
    # Rusted pipe & emergency strip
    add_cyl("PipeL", (-2.52, 0, 2.8), 0.14, 7.8, m_rust, rot=(1.5708, 0, 0))
    add_box("LightStrip", (0, 0, 3.76), (0.18, 2.4, 0.08), m_emit)
    # Separate collision meshes
    add_box("Floor-colonly", (0, 0, 0.1), (6.0, 8.0, 0.2))
    add_box("WallL-colonly", (-2.85, 0, 2.0), (0.3, 8.0, 4.0))
    add_box("WallR-colonly", (2.85, 0, 2.0), (0.3, 8.0, 4.0))
    return export_glb("tunnel_section.glb")


def build_lab():
    clear_scene()
    m_conc = make_pbr_mat("LabConcrete", "concrete")
    m_plast = make_pbr_mat("LabPlastic", "plastic")
    m_metal = make_pbr_mat("LabMetal", "rusted_metal")
    m_glass = make_pbr_mat("LabGlass", "glass")

    # 8m x 6m x 3.6m lab room (open front for demo visibility)
    add_box("Floor", (0, 0, 0.1), (8.0, 6.0, 0.2), m_conc)
    add_box("WallBack", (0, 2.85, 1.8), (8.0, 0.3, 3.6), m_conc)
    add_box("WallL", (-3.85, 0, 1.8), (0.3, 6.0, 3.6), m_conc)
    add_box("WallR", (3.85, 0, 1.8), (0.3, 6.0, 3.6), m_conc)
    add_box("Ceiling", (0, 0, 3.5), (8.0, 6.0, 0.2), m_plast)
    # Lab desk & containment cabinet
    add_box("LabDeskTop", (-1.5, 1.2, 0.9), (2.4, 0.9, 0.08), m_plast)
    add_box("LabDeskLegL", (-2.5, 1.2, 0.45), (0.12, 0.75, 0.9), m_metal)
    add_box("LabDeskLegR", (-0.5, 1.2, 0.45), (0.12, 0.75, 0.9), m_metal)
    add_box("CabinetBase", (2.2, 2.1, 0.4), (1.4, 0.9, 0.8), m_metal)
    add_box("CabinetGlass", (2.2, 2.1, 1.55), (1.3, 0.8, 1.5), m_glass)
    # Separate collision meshes
    add_box("Floor-colonly", (0, 0, 0.1), (8.0, 6.0, 0.2))
    add_box("WallBack-colonly", (0, 2.85, 1.8), (8.0, 0.3, 3.6))
    add_box("WallL-colonly", (-3.85, 0, 1.8), (0.3, 6.0, 3.6))
    add_box("WallR-colonly", (3.85, 0, 1.8), (0.3, 6.0, 3.6))
    return export_glb("lab_room.glb")


def build_store():
    clear_scene()
    m_conc = make_pbr_mat("StoreConcrete", "concrete")
    m_wood = make_pbr_mat("StoreWood", "wood")
    m_rust = make_pbr_mat("StoreAwning", "rusted_metal")
    m_glass = make_pbr_mat("StoreGlass", "glass")

    # 8m x 6m x 4m abandoned store section
    add_box("Floor", (0, 0, 0.1), (8.0, 6.0, 0.2), m_conc)
    add_box("WallBack", (0, 2.85, 2.0), (8.0, 0.3, 4.0), m_conc)
    add_box("WallL", (-3.85, 0, 2.0), (0.3, 6.0, 4.0), m_conc)
    add_box("WallR", (3.85, 0, 2.0), (0.3, 6.0, 4.0), m_conc)
    add_box("Roof", (0, 0, 3.9), (8.2, 6.2, 0.25), m_conc)
    add_box("Awning", (0, -3.4, 3.1), (8.2, 1.2, 0.18), m_rust)
    add_box("StoreWindow", (-2.1, -2.85, 1.6), (2.8, 0.1, 2.2), m_glass)
    # Counter & shelf
    add_box("Counter", (1.6, 0.2, 0.55), (2.8, 0.7, 1.0), m_wood)
    add_box("Shelf", (-2.2, 2.2, 1.1), (2.4, 0.5, 2.0), m_wood)
    # Collision meshes
    add_box("Floor-colonly", (0, 0, 0.1), (8.0, 6.0, 0.2))
    add_box("WallBack-colonly", (0, 2.85, 2.0), (8.0, 0.3, 4.0))
    add_box("Counter-colonly", (1.6, 0.2, 0.55), (2.8, 0.7, 1.0))
    return export_glb("store_section.glb")


def build_industrial():
    clear_scene()
    m_conc = make_pbr_mat("IndConcrete", "concrete")
    m_rust = make_pbr_mat("IndMetal", "rusted_metal")
    m_asph = make_pbr_mat("IndBase", "asphalt")

    # 8m x 8m industrial pad with steel frame, tank silo, and catwalk
    add_box("Pad", (0, 0, 0.15), (8.0, 8.0, 0.3), m_asph)
    for x in (-3.2, 3.2):
        for y in (-3.2, 3.2):
            add_box(f"Pillar_{x}_{y}", (x, y, 2.65), (0.35, 0.35, 5.0), m_rust)
    add_box("Catwalk", (0, -2.2, 3.2), (6.8, 1.8, 0.18), m_rust)
    add_box("Railing", (0, -3.05, 3.75), (6.8, 0.1, 0.9), m_rust)
    add_cyl("Silo", (0, 1.2, 2.6), 1.65, 4.6, m_rust, verts=16)
    add_box("ControlBox", (-2.2, 1.2, 0.9), (0.9, 0.7, 1.5), m_conc)
    # Collision meshes
    add_box("Pad-colonly", (0, 0, 0.15), (8.0, 8.0, 0.3))
    add_cyl("Silo-colonly", (0, 1.2, 2.6), 1.65, 4.6, verts=12)
    return export_glb("industrial_structure.glb")


def main():
    stats = [build_tunnel(), build_lab(), build_store(), build_industrial()]
    os.makedirs("docs", exist_ok=True)
    with open(os.path.join("docs", "env_kit_stats.json"), "w", encoding="utf-8") as f:
        json.dump(stats, f, indent=2)
    print("=== Environment kit sample set complete ===")


if __name__ == "__main__":
    main()
