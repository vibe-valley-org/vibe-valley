class_name FlatMeshBuilder
extends RefCounted
## Assemble des boîtes en un maillage plat, une surface par matériau.
##
## Chaque boîte vient d'un `BoxMesh` unitaire : les normales restent par face,
## le rendu est flat shading, et le nombre de triangles reste prévisible.
## Aucune texture, aucune dépendance, uniquement des couleurs de matériaux.

const BOX_TRIANGLES := 12

var _surfaces: Dictionary = {}
var _box := BoxMesh.new()
var _triangles := 0


## Ajoute une boîte centrée sur `center`, orientée par `basis`.
func add_box(
    center: Vector3,
    size: Vector3,
    material_key: StringName,
    basis := Basis.IDENTITY
) -> void:
    var tool := _tool(material_key)
    tool.append_from(_box, 0, Transform3D(basis * Basis.from_scale(size), center))
    _triangles += BOX_TRIANGLES


## Nombre de triangles ajoutés depuis le début.
func triangle_count() -> int:
    return _triangles


## Construit un `ArrayMesh` avec une surface par clé de matériau.
func commit(materials: Dictionary) -> ArrayMesh:
    var mesh := ArrayMesh.new()
    for key: StringName in _surfaces:
        var arrays := (_surfaces[key] as SurfaceTool).commit_to_arrays()
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
        var index := mesh.get_surface_count() - 1
        mesh.surface_set_material(index, materials.get(key, materials[&"charcoal"]))
    return mesh


func _tool(material_key: StringName) -> SurfaceTool:
    if not _surfaces.has(material_key):
        var tool := SurfaceTool.new()
        tool.begin(Mesh.PRIMITIVE_TRIANGLES)
        _surfaces[material_key] = tool
    return _surfaces[material_key]
