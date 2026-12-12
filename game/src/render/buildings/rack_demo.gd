extends Node3D
## Scène de démo du rack GPU.
##
## Six copies occupent une grille de 2 x 2 cases : les cinq niveaux dans
## l'ordre, puis une copie de niveau 3 en veille. La caméra reprend le rig
## isométrique du jeu, pour contrôler la silhouette et les props en conditions
## réelles. La grille et les centres d'emprise viennent de `GridMath` (#66).

const RACK_SCENE: PackedScene = preload("res://scenes/world/rack.tscn")
const CAMERA_RIG_SCRIPT: Script = preload("res://src/render/camera_rig.gd")

const MAP_SIZE := Vector2i(6, 7)
const CAMERA_SIZE := 15.0
const LABEL_HEIGHT := 5.0
const PLACEMENTS := [
    {"cell": Vector2i(0, 0), "level": 1},
    {"cell": Vector2i(2, 0), "level": 2},
    {"cell": Vector2i(4, 0), "level": 3},
    {"cell": Vector2i(0, 5), "level": 4},
    {"cell": Vector2i(2, 5), "level": 5},
    {"cell": Vector2i(4, 5), "level": 3, "active": false},
]

var _grid := GridMath.new(MAP_SIZE)
var _labels: Array[Label3D] = []
var _label_levels: Array[int] = []
var _label_idle: Array[bool] = []


func _ready() -> void:
    _build_world()
    _build_pads()
    _spawn_racks()
    _build_camera()


func _notification(what: int) -> void:
    if what == NOTIFICATION_TRANSLATION_CHANGED and not _labels.is_empty():
        _refresh_labels()


func _build_world() -> void:
    var sky_material := ProceduralSkyMaterial.new()
    sky_material.sky_top_color = Color(0.27, 0.47, 0.72)
    sky_material.sky_horizon_color = Color(0.76, 0.8, 0.86)
    sky_material.ground_bottom_color = Color(0.16, 0.18, 0.2)
    sky_material.ground_horizon_color = Color(0.64, 0.66, 0.68)
    var sky := Sky.new()
    sky.sky_material = sky_material

    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = sky
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    environment.ambient_light_energy = 0.35
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    var world := WorldEnvironment.new()
    world.name = "WorldEnvironment"
    world.environment = environment
    add_child(world)

    var sun := DirectionalLight3D.new()
    sun.name = "Sun"
    sun.rotation_degrees = Vector3(-50, -35, 0)
    sun.light_energy = 1.2
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 80.0
    add_child(sun)

    var ground_material := StandardMaterial3D.new()
    ground_material.albedo_color = Color(0.33, 0.4, 0.34)
    ground_material.roughness = 0.9
    var ground := MeshInstance3D.new()
    ground.name = "Ground"
    var plane := PlaneMesh.new()
    plane.size = Vector2(60, 60)
    ground.mesh = plane
    ground.material_override = ground_material
    add_child(ground)


func _build_pads() -> void:
    var builder := FlatMeshBuilder.new()
    for placement: Dictionary in PLACEMENTS:
        var center := _rack_position(placement)
        builder.add_box(center + Vector3(0, 0.01, 0), Vector3(3.9, 0.02, 3.9), &"pad")
        builder.add_box(center + Vector3(0, 0.025, 1.95), Vector3(4.0, 0.03, 0.06), &"charcoal")
        builder.add_box(center + Vector3(0, 0.025, -1.95), Vector3(4.0, 0.03, 0.06), &"charcoal")
        builder.add_box(center + Vector3(1.95, 0.025, 0), Vector3(0.06, 0.03, 4.0), &"charcoal")
        builder.add_box(center + Vector3(-1.95, 0.025, 0), Vector3(0.06, 0.03, 4.0), &"charcoal")

    var pad_material := StandardMaterial3D.new()
    pad_material.albedo_color = Color("5c6678")
    pad_material.roughness = 1.0
    var charcoal_material := StandardMaterial3D.new()
    charcoal_material.albedo_color = Color("1b1e29")
    charcoal_material.roughness = 0.9
    var pads := MeshInstance3D.new()
    pads.name = "Pads"
    pads.mesh = builder.commit({&"pad": pad_material, &"charcoal": charcoal_material})
    add_child(pads)


func _spawn_racks() -> void:
    for placement: Dictionary in PLACEMENTS:
        var rack := RACK_SCENE.instantiate() as RackView
        rack.level = int(placement.level)
        rack.active = bool(placement.get("active", true))
        rack.position = _rack_position(placement) + Vector3(0, 0.02, 0)
        add_child(rack)
        _add_label(placement)


func _add_label(placement: Dictionary) -> void:
    var label := Label3D.new()
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.font_size = 64
    label.pixel_size = 0.006
    label.outline_size = 18
    label.modulate = Color(1, 1, 1)
    label.outline_modulate = Color(0.03, 0.05, 0.09)
    label.position = _rack_position(placement) + Vector3(0, LABEL_HEIGHT, 0)
    add_child(label)
    _labels.append(label)
    _label_levels.append(int(placement.level))
    _label_idle.append(not bool(placement.get("active", true)))
    _refresh_label(_labels.size() - 1)


func _refresh_labels() -> void:
    for index in _labels.size():
        _refresh_label(index)


func _refresh_label(index: int) -> void:
    if _label_idle[index]:
        _labels[index].text = tr("demo.rack.idle")
    else:
        _labels[index].text = tr("demo.rack.level") % _label_levels[index]


func _build_camera() -> void:
    var rig := Node3D.new()
    rig.name = "CameraRig"
    rig.set_script(CAMERA_RIG_SCRIPT)
    var camera := Camera3D.new()
    camera.name = "Camera3D"
    camera.position = Vector3(0, 12, 17.1)
    camera.rotation_degrees = Vector3(-35, 0, 0)
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.near = 0.1
    camera.far = 200.0
    camera.current = true
    rig.add_child(camera)
    add_child(rig)
    camera.size = CAMERA_SIZE


func _rack_position(placement: Dictionary) -> Vector3:
    return _grid.footprint_center(placement.cell, RackView.FOOTPRINT)
