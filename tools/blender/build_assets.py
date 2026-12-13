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
    color.outputs["Color"].default_value = tint  # unused for images; kept for readability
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
    """Gondola shelf: 1.8 m tall, 1.0 m wide, 0.45 m deep. Metal frame, wood shelves."""
    metal = pbr("metal", 1.0)
    wood = pbr("wood_planks", 1.0)
    parts = []
    w, d, h = 1.0, 0.45, 1.8
    for x in (-w / 2 + 0.02, w / 2 - 0.02):
        parts.append(box("upright", (0.04, 0.04, h), (x, 0.0, h / 2), metal))
    parts.append(box("back", (w, 0.01, h), (0.0, -d / 2 + 0.01, h / 2), metal))
    for level in (0.02, 0.45, 0.9, 1.35, 1.78):
        parts.append(box("shelf", (w, d, 0.025), (0.0, 0.0, level), wood))
    export("shelf_refah.glb", parts)


def build_counter() -> None:
    """Checkout counter: 1.0 m tall body, laminate-look top."""
    wood = pbr("wood_planks", 1.0)
    plastic = pbr("plastic", 1.0)
    parts = [
        box("body", (2.2, 1.0, 0.9), (0.0, 0.0, 0.45), wood),
        box("top", (2.3, 1.05, 0.04), (0.0, 0.0, 0.92), plastic),
    ]
    export("counter_refah.glb", parts)


def build_ceiling_fixture() -> None:
    """Flat ceiling lamp housing; emission is switched on in Godot."""
    metal = pbr("metal", 1.0)
    parts = [box("housing", (1.0, 0.06, 0.26), (0.0, 0.0, 0.0), metal)]
    export("ceiling_fixture.glb", parts)


def main() -> None:
    for build in (build_shelf, build_counter, build_ceiling_fixture):
        reset_scene()
        _materials.clear()
        build()


if __name__ == "__main__":
    main()
