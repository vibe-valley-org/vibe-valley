extends Node3D
## Grille de 2 m au sol, alignée sur `EconomyProfile.map_size`.
##
## Les lignes sont dessinées en une seule surface, sans ombre et sans test de
## profondeur, à quelques centimètres au-dessus du sol pour éviter le z-fighting.

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")

const LINE_COLOR := Color(0.9, 0.93, 0.85, 0.22)
const BORDER_COLOR := Color(0.9, 0.93, 0.85, 0.55)
const LINE_HEIGHT := 0.02

var grid := GridMath.new()

var _lines: MeshInstance3D


func _ready() -> void:
    grid = GridMath.new(PROFILE.map_size)
    _lines = MeshInstance3D.new()
    _lines.name = "Lines"
    _lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _lines.mesh = _build_mesh()
    add_child(_lines)


func _build_mesh() -> ImmediateMesh:
    var mesh := ImmediateMesh.new()
    mesh.surface_begin(Mesh.PRIMITIVE_LINES, _material())
    var half := grid.half_extent()
    for index in range(grid.map_size.x + 1):
        var x := -half.x + float(index) * GridMath.CELL_SIZE
        var color := _color_for(index, grid.map_size.x)
        _add_line(mesh, Vector3(x, LINE_HEIGHT, -half.y), Vector3(x, LINE_HEIGHT, half.y), color)
    for index in range(grid.map_size.y + 1):
        var z := -half.y + float(index) * GridMath.CELL_SIZE
        var color := _color_for(index, grid.map_size.y)
        _add_line(mesh, Vector3(-half.x, LINE_HEIGHT, z), Vector3(half.x, LINE_HEIGHT, z), color)
    mesh.surface_end()
    return mesh


func _material() -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    material.vertex_color_use_as_albedo = true
    material.albedo_color = Color.WHITE
    return material


func _add_line(mesh: ImmediateMesh, from: Vector3, to: Vector3, color: Color) -> void:
    mesh.surface_set_color(color)
    mesh.surface_add_vertex(from)
    mesh.surface_set_color(color)
    mesh.surface_add_vertex(to)


func _color_for(index: int, count: int) -> Color:
    if index == 0 or index == count:
        return BORDER_COLOR
    return LINE_COLOR
