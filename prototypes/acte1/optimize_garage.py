"""Optimise le garage V2 chargé dans Blender et exporte son animation."""
import bpy
import json
import struct
from pathlib import Path
from mathutils import Vector

scene = bpy.context.scene
root = bpy.data.objects["bld_garage_01"]
door = bpy.data.objects["Porte_coulissante_animee"]
static = [obj for obj in root.children if obj.type == "MESH"]
moving = list(door.children)
palette = {
    "Cloud_creme": (244, 241, 234),
    "Ombre_encre": (11, 16, 38),
    "Toit_corail": (222, 207, 181),
    "Vibe_violet": (255, 197, 61),
    "Vitre_turquoise": (198, 255, 0),
}
material = bpy.data.materials.new("Palette_mate_garage")
material.use_nodes = True
nodes = material.node_tree.nodes
nodes.clear()
output = nodes.new("ShaderNodeOutputMaterial")
shader = nodes.new("ShaderNodeBsdfPrincipled")
material.node_tree.links.new(shader.outputs["BSDF"], output.inputs["Surface"])
shader.inputs["Roughness"].default_value = 0.82
vertex_color = nodes.new("ShaderNodeVertexColor")
vertex_color.layer_name = "Color"
material.node_tree.links.new(vertex_color.outputs["Color"], shader.inputs["Base Color"])

for obj in static + moving:
    slots = [palette[slot.material.name] for slot in obj.material_slots]
    colors = obj.data.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
    for face in obj.data.polygons:
        rgb = slots[face.material_index]
        for index in face.loop_indices:
            colors.data[index].color_srgb = tuple(value / 255 for value in rgb) + (1,)
        face.material_index = 0
    obj.data.materials.clear()
    obj.data.materials.append(material)

bpy.ops.object.select_all(action="DESELECT")
for obj in static:
    obj.select_set(True)
body = bpy.data.objects["Socle_4m"]
bpy.context.view_layer.objects.active = body
bpy.ops.object.join()
body.name = "Garage_structure"
modifier = body.modifiers.new("Réduction des biseaux", "DECIMATE")
modifier.ratio = 0.84
bpy.ops.object.modifier_apply(modifier=modifier.name)
root.scale *= 0.63

scene.frame_set(1)
bpy.context.view_layer.update()
points = [body.matrix_world @ Vector(corner) for corner in body.bound_box]
width, depth = [max(p[axis] for p in points) - min(p[axis] for p in points) for axis in (0, 1)]
assert max(width, depth) <= 4.0, (width, depth)
meshes = [body] + moving
for obj in meshes:
    obj.data.calc_loop_triangles()
triangles = sum(len(obj.data.loop_triangles) for obj in meshes)
assert triangles <= 5000, triangles
print(f"GARAGE {triangles} triangles, {len(meshes)} meshes, 1 matériau, {width:.2f} × {depth:.2f} m")
bpy.ops.object.select_all(action="DESELECT")
for obj in [root, door] + meshes:
    obj.select_set(True)

folder = Path(bpy.data.filepath).parent
bpy.ops.export_scene.gltf(
    filepath=str(folder / "bld_garage_02_porte_corrigee.glb"),
    export_format="GLB",
    use_selection=True,
    export_animation_mode="SCENE",
    export_frame_range=False,
)
glb = folder / "bld_garage_02_porte_corrigee.glb"
data = glb.read_bytes()
json_length = struct.unpack_from("<I", data, 12)[0]
model = json.loads(data[20:20 + json_length])
door_clip = {"name": "garage_door", "channels": [], "samplers": []}
for animation in model["animations"]:
    offset = len(door_clip["samplers"])
    door_clip["samplers"].extend(animation["samplers"])
    for channel in animation["channels"]:
        channel["sampler"] += offset
        door_clip["channels"].append(channel)
assert len({channel["target"]["node"] for channel in door_clip["channels"]}) == len(moving)
model["animations"] = [door_clip]
payload = json.dumps(model, separators=(",", ":"), ensure_ascii=True).encode()
payload += b" " * (-len(payload) % 4)
binary = data[20 + json_length:]
glb.write_bytes(struct.pack("<4sIIII", b"glTF", 2, 20 + len(payload) + len(binary), len(payload), 0x4E4F534A) + payload + binary)

for obj in scene.objects:
    if obj.type in {"CAMERA", "LIGHT"}:
        obj.location *= 0.63
        if obj.type == "LIGHT":
            obj.data.energy *= 0.30
            obj.data.color = (1, 0.97, 0.91)
        if obj.animation_data:
            obj.animation_data_clear()
        if obj.type == "CAMERA" and obj.data.type == "ORTHO":
            obj.data.ortho_scale *= 0.63
scene.render.resolution_percentage = 45
if scene.render.engine == "CYCLES":
    scene.cycles.samples = 12
scene.render.filepath = "//controle_porte_v2.png"
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath)
scene.frame_set(45)
bpy.ops.render.render(write_still=True)
