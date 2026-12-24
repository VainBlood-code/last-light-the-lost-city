"""Blender 3.6 script: Build modular environment & prop kit -> individual GLBs."""
import os
import bpy

ENV_DIR = os.path.abspath(os.path.join("assets", "environments"))
PROP_DIR = os.path.abspath(os.path.join("assets", "props"))
os.makedirs(ENV_DIR, exist_ok=True)
os.makedirs(PROP_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, color, roughness=0.82, metallic=0.0, emission=None):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission:
        bsdf.inputs["Emission"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 3.5
    return mat


def add_box(name, loc, scale, mat):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    return obj


def export_glb(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True)
    print(f"Exported {path}")


def build_residential():
    clear_scene()
    m_wall = make_mat("Concrete", (0.42, 0.40, 0.37), 0.9)
    m_trim = make_mat("Trim", (0.28, 0.27, 0.25), 0.85)
    m_win = make_mat("Glass", (0.14, 0.20, 0.24), 0.15, 0.1)
    add_box("Body", (0, 5.0, 0), (8.0, 10.0, 6.0), m_wall)
    add_box("RoofLip", (0, 10.2, 0), (8.4, 0.4, 6.4), m_trim)
    for x in (-2.4, 0.0, 2.4):
        for z in (2.8, 5.8, 8.2):
            add_box(f"Win_{x}_{z}", (x, z, 3.04), (1.1, 1.3, 0.1), m_win)
    export_glb(os.path.join(ENV_DIR, "building_residential.glb"))


def build_commercial():
    clear_scene()
    m_wall = make_mat("CommercialConcrete", (0.30, 0.32, 0.34), 0.85)
    m_win = make_mat("StoreGlass", (0.16, 0.24, 0.28), 0.12, 0.15)
    m_rust = make_mat("RustedAwning", (0.38, 0.18, 0.10), 0.72, 0.6)
    add_box("Body", (0, 6.5, 0), (10.0, 13.0, 7.0), m_wall)
    add_box("Awning", (0, 2.8, 3.9), (9.6, 0.25, 1.2), m_rust)
    add_box("StorefrontGlass", (0, 1.4, 3.54), (8.2, 2.2, 0.1), m_win)
    export_glb(os.path.join(ENV_DIR, "building_commercial.glb"))


def build_road():
    clear_scene()
    m_road = make_mat("Asphalt", (0.14, 0.14, 0.15), 0.92)
    m_line = make_mat("Paint", (0.68, 0.62, 0.36), 0.85)
    add_box("Road", (0, -0.05, 0), (8.0, 0.1, 10.0), m_road)
    add_box("CenterLine", (0, 0.01, 0), (0.18, 0.02, 4.0), m_line)
    export_glb(os.path.join(ENV_DIR, "road_segment.glb"))


def build_sidewalk():
    clear_scene()
    m_sw = make_mat("Sidewalk", (0.46, 0.45, 0.42), 0.9)
    add_box("Sidewalk", (0, 0.08, 0), (2.4, 0.16, 10.0), m_sw)
    export_glb(os.path.join(ENV_DIR, "sidewalk_segment.glb"))


def build_streetlight():
    clear_scene()
    m_pole = make_mat("MetalPole", (0.22, 0.23, 0.24), 0.6, 0.75)
    m_bulb = make_mat("LampEmission", (1.0, 0.78, 0.42), 0.2, emission=(1.0, 0.72, 0.35))
    add_box("Pole", (0, 2.6, 0), (0.14, 5.2, 0.14), m_pole)
    add_box("Arm", (0, 5.1, 0.6), (0.10, 0.10, 1.3), m_pole)
    add_box("Lamp", (0, 5.0, 1.15), (0.36, 0.12, 0.24), m_bulb)
    export_glb(os.path.join(PROP_DIR, "streetlight.glb"))


def build_car():
    clear_scene()
    m_body = make_mat("RustedCar", (0.34, 0.20, 0.16), 0.72, 0.55)
    m_tire = make_mat("Rubber", (0.09, 0.09, 0.09), 0.92)
    m_glass = make_mat("CarGlass", (0.12, 0.18, 0.22), 0.2, 0.1)
    add_box("Chassis", (0, 0.62, 0), (1.85, 0.68, 4.1), m_body)
    add_box("Cabin", (0, 1.22, -0.15), (1.62, 0.56, 2.05), m_glass)
    for x in (-0.90, 0.90):
        for z in (-1.25, 1.25):
            add_box(f"Wheel_{x}_{z}", (x, 0.32, z), (0.26, 0.62, 0.62), m_tire)
    export_glb(os.path.join(PROP_DIR, "abandoned_car.glb"))


def build_dead_tree():
    clear_scene()
    m_bark = make_mat("Bark", (0.22, 0.16, 0.11), 0.94)
    add_box("Trunk", (0, 2.0, 0), (0.34, 4.0, 0.34), m_bark)
    b1 = add_box("Branch1", (0.65, 3.2, 0), (1.4, 0.16, 0.16), m_bark)
    b1.rotation_euler = (0, 0, 0.45)
    b2 = add_box("Branch2", (-0.55, 2.8, 0.3), (1.2, 0.14, 0.14), m_bark)
    b2.rotation_euler = (0.2, 0, -0.5)
    export_glb(os.path.join(PROP_DIR, "dead_tree.glb"))


def build_supply_crate():
    clear_scene()
    m_wood = make_mat("CrateWood", (0.38, 0.26, 0.14), 0.85)
    m_strip = make_mat("CrateBand", (0.24, 0.25, 0.26), 0.55, 0.7)
    add_box("Crate", (0, 0.42, 0), (0.85, 0.84, 0.85), m_wood)
    add_box("Band", (0, 0.42, 0), (0.89, 0.12, 0.89), m_strip)
    export_glb(os.path.join(PROP_DIR, "supply_crate.glb"))


def main():
    build_residential()
    build_commercial()
    build_road()
    build_sidewalk()
    build_streetlight()
    build_car()
    build_dead_tree()
    build_supply_crate()


if __name__ == "__main__":
    main()
