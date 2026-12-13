"""Build store props for "اتاق مدیر" headlessly and export glTF binaries.

Run on CI (or locally with Blender 4.2 LTS):
    blender -b --factory-startup -P tools/blender/build_assets.py

Outputs assets/models/*.glb. Textures come from assets/textures/pbr (CC0, ambientCG).
Units: metres, Y-up in glTF (Blender Z-up is converted by the exporter).
"""
import os

import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TEX = os.path.join(ROOT, "assets", "textures", "pbr")
OUT = os.path.join(ROOT, "assets", "models")

_materials: dict = {}


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def pbr(set_name: str, uv_scale: float = 1.0, tint=(1.0, 1.0, 1.0, 1.0)):
    """Principled material from one ambientCG set: colour, OpenGL normal, roughness."""
    key = (set_name, uv_scale, tint)
    if key in _materials:
        return _materials[key]
    mat = bpy.data.materials.new(f"{set_name}_{uv_scale}")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    coord = nt.nodes.new("ShaderNodeTexCoord")
    mapping = nt.nodes.new("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = (uv_scale, uv_scale, uv_scale)
    nt.links.new(coord.outputs["UV"], mapping.inputs["Vector"])

    def image(suffix: str, colorspace: str):
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = bpy.data.images.load(os.path.join(TEX, f"{set_name}_{suffix}.jpg"), check_existing=True)
        node.image.colorspace_settings.name = colorspace
        nt.links.new(mapping.outputs["Vector"], node.inputs["Vector"])
        return node

    color = image("color", "sRGB")
    if tuple(tint) != (1.0, 1.0, 1.0, 1.0):
        mix = nt.nodes.new("ShaderNodeMixRGB")
        mix.blend_type = "MULTIPLY"
        mix.inputs["Fac"].default_value = 1.0
        mix.inputs["Color2"].default_value = tint
        nt.links.new(color.outputs["Color"], mix.inputs["Color1"])
        nt.links.new(mix.outputs["Color"], bsdf.inputs["Base Color"])
    else:
        nt.links.new(color.outputs["Color"], bsdf.inputs["Base Color"])
    rough = image("roughness", "Non-Color")
    nt.links.new(rough.outputs["Color"], bsdf.inputs["Roughness"])
    normal_tex = image("normalgl", "Non-Color")
    normal_map = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(normal_tex.outputs["Color"], normal_map.inputs["Color"])
    nt.links.new(normal_map.outputs["Normal"], bsdf.inputs["Normal"])
    _materials[key] = mat
    return mat


def box(name: str, size, location, material) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=location)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(material)
    return obj


def export(filename: str, objects) -> None:
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(OUT, filename),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
    )
    print("exported", filename)


def build_shelf() -> None:
    """Gondola shelf matching scenes ShelfA/B/C: depth 0.3 (X), width 1.6 (Y), height 1.8 (Z).
    Blender Y becomes Godot -Z on export, so the shelf keeps its scene orientation."""
    metal = pbr("metal", 1.0)
    wood = pbr("wood_planks", 1.0)
    parts = []
    depth, width, h = 0.3, 1.6, 1.8
    for y in (-width / 2 + 0.02, width / 2 - 0.02):
        parts.append(box("upright", (0.03, 0.03, h), (depth / 2 - 0.03, y, h / 2), metal))
    parts.append(box("back", (0.01, width, h), (-depth / 2 + 0.01, 0.0, h / 2), metal))
    for level in (0.02, 0.45, 0.9, 1.35, 1.78):
        parts.append(box("shelf", (depth, width, 0.025), (0.0, 0.0, level), wood))
    export("shelf_refah.glb", parts)


def build_counter() -> None:
    """Checkout counter matching scene Counter: 3.0 (X) x 1.2 (Y) x 1.3 (Z)."""
    wood = pbr("wood_planks", 1.0)
    plastic = pbr("plastic", 1.0)
    parts = [
        box("body", (3.0, 1.2, 1.26), (0.0, 0.0, 0.63), wood),
        box("top", (3.06, 1.26, 0.04), (0.0, 0.0, 1.28), plastic),
    ]
    export("counter_refah.glb", parts)


def build_ceiling_fixture() -> None:
    """Flat ceiling lamp housing; emission is switched on in Godot."""
    metal = pbr("metal", 1.0)
    parts = [box("housing", (1.0, 0.26, 0.04), (0.0, 0.0, 0.0), metal)]
    export("ceiling_fixture.glb", parts)


def build_door() -> None:
    """Interior door leaf 0.9 x 2.1 m, hinge at the origin-left edge (swings about the vertical axis)."""
    wood = pbr("wood_planks", 1.0)
    # Blender Z is up, so the leaf is 0.9 wide on X, 0.04 thick on Y (Godot Z), 2.1 tall on Z
    parts = [box("leaf", (0.9, 0.04, 2.1), (0.45, 0.0, 1.05), wood)]
    export("door_refah.glb", parts)


def build_phone() -> None:
    """Desk phone: base and handset, plastic PBR."""
    plastic = pbr("plastic", 1.0)
    parts = [
        box("base", (0.22, 0.2, 0.06), (0.0, 0.0, 0.03), plastic),
        box("handset", (0.05, 0.2, 0.04), (0.0, 0.0, 0.1), plastic),
    ]
    export("phone_refah.glb", parts)


def build_flashlight() -> None:
    """Torch: metal body, plastic head, 0.16 m long along X."""
    metal = pbr("metal", 1.0)
    plastic = pbr("plastic", 1.0)
    parts = [
        box("body", (0.16, 0.035, 0.035), (0.0, 0.0, 0.0), metal),
        box("head", (0.03, 0.045, 0.045), (0.095, 0.0, 0.0), plastic),
    ]
    export("flashlight_refah.glb", parts)


def sphere(name: str, radius: float, location, material) -> bpy.types.Object:
    bpy.ops.mesh.primitive_uv_sphere_add(radius=radius, location=location, segments=24, ring_count=12)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(material)
    return obj


def cylinder(name: str, radius: float, depth: float, location, material) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cylinder_add(radius=radius, depth=depth, location=location, vertices=16)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(material)
    return obj


def build_human(name: str, shirt, trousers, skin_tint, hair_tint) -> list:
    """Standing adult, 1.75 m, feet at z=0, facing -Y. Clothes use CC0 fabric textures."""
    fabric_shirt = pbr("fabric058", 2.0, shirt)
    fabric_trousers = pbr("fabric058", 2.0, trousers)
    skin = pbr("plastic", 1.0, skin_tint)
    hair = pbr("plastic", 1.0, hair_tint)
    parts = [
        sphere("head", 0.11, (0.0, 0.0, 1.62), skin),
        cylinder("neck", 0.05, 0.1, (0.0, 0.0, 1.5), skin),
        box("hair", (0.23, 0.24, 0.08), (0.0, 0.0, 1.73), hair),
        box("torso", (0.40, 0.22, 0.56), (0.0, 0.0, 1.18), fabric_shirt),
        box("hips", (0.36, 0.2, 0.16), (0.0, 0.0, 0.84), fabric_trousers),
        box("arm_l", (0.09, 0.09, 0.62), (-0.27, 0.0, 1.16), fabric_shirt),
        box("arm_r", (0.09, 0.09, 0.62), (0.27, 0.0, 1.16), fabric_shirt),
        box("hand_l", (0.08, 0.08, 0.1), (-0.27, 0.0, 0.79), skin),
        box("hand_r", (0.08, 0.08, 0.1), (0.27, 0.0, 0.79), skin),
        box("leg_l", (0.14, 0.14, 0.78), (-0.1, 0.0, 0.42), fabric_trousers),
        box("leg_r", (0.14, 0.14, 0.78), (0.1, 0.0, 0.42), fabric_trousers),
        box("shoe_l", (0.15, 0.26, 0.09), (-0.1, -0.05, 0.045), pbr("plastic", 1.0, (0.12, 0.10, 0.09, 1.0))),
        box("shoe_r", (0.15, 0.26, 0.09), (0.1, -0.05, 0.045), pbr("plastic", 1.0, (0.12, 0.10, 0.09, 1.0))),
    ]
    return parts


def build_father() -> None:
    export("father_refah.glb", build_human("father", (0.42, 0.36, 0.30, 1.0), (0.22, 0.20, 0.18, 1.0), (0.85, 0.66, 0.52, 1.0), (0.12, 0.10, 0.09, 1.0)))


def build_cashier() -> None:
    export("cashier_refah.glb", build_human("cashier", (0.55, 0.12, 0.12, 1.0), (0.18, 0.18, 0.22, 1.0), (0.88, 0.70, 0.58, 1.0), (0.20, 0.14, 0.10, 1.0)))


def build_storefront() -> None:
    """Exterior facade: plaster wall, red sign band, dark glass with a door."""
    wall = pbr("wall_plaster", 2.0, (0.85, 0.84, 0.80, 1.0))
    red = pbr("wall_plaster", 2.0, (0.62, 0.08, 0.08, 1.0))
    glass = pbr("plastic", 1.0, (0.10, 0.14, 0.15, 1.0))
    parts = [
        box("facade", (12.0, 0.3, 4.0), (0.0, 0.0, 2.0), wall),
        box("sign_band", (12.2, 0.34, 1.0), (0.0, 0.0, 3.6), red),
        box("glass", (8.0, 0.04, 2.4), (-1.5, -0.16, 1.4), glass),
        box("door_glass", (1.4, 0.04, 2.2), (3.6, -0.16, 1.2), glass),
    ]
    export("storefront_refah.glb", parts)


def main() -> None:
    for build in (build_shelf, build_counter, build_ceiling_fixture, build_door, build_phone, build_flashlight, build_father, build_cashier, build_storefront):
        reset_scene()
        _materials.clear()
        build()


if __name__ == "__main__":
    main()
