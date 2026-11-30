extends RefCounted
## Converts an LDtk project into Godot level scenes using this project's existing TileSet.
##
## Contract (see source/levels/README.md):
##  - IntGrid value 1 "solid" -> terrain-painted cells on the `Ground` TileMapLayer
##  - `PlayerSpawn`           -> Marker2D in group `player_spawn`
##  - `Exit`                  -> Area2D in group `level_exit` for level transitions
##  - `Enemy` (kind field)    -> dummy.tscn / mage.tscn / mad_ghost.tscn
##
## Nothing else is generated on purpose: no hazards, pickups or checkpoints.

const TILE_SIZE := 16
const TILESET_PATH := "res://resource/tileset.tres"
const TERRAIN_SET := 0
const TERRAIN_ID := 0
const PLAYER_COLLISION_LAYER := 2

const ENEMY_SCENES := {
	"Dummy": "res://scene/enemies/dummy.tscn",
	"Mage": "res://scene/enemies/mage.tscn",
	"Ghost": "res://scene/enemies/mad_ghost.tscn",
}

const SOLID := 1

const GROUP_BY_ENTITY := {
	"Enemy": "level_enemy",
	"PlayerSpawn": "player_spawn",
	"Exit": "level_exit",
}


func import_project(ldtk_path: String, out_dir: String) -> Dictionary:
	var result := {"saved": [], "errors": []}
	var raw := FileAccess.get_file_as_string(ldtk_path)
	if raw.is_empty():
		result.errors.append("cannot read %s" % ldtk_path)
		return result
	var data = JSON.parse_string(raw)
	if typeof(data) != TYPE_DICTIONARY or not data.has("levels"):
		result.errors.append("%s is not a valid LDtk project" % ldtk_path)
		return result

	var tileset: TileSet = load(TILESET_PATH)
	if tileset == null:
		result.errors.append("missing tileset %s" % TILESET_PATH)
		return result

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))

	for level in data["levels"]:
		var scene_path: String = out_dir.path_join("%s.tscn" % level["identifier"])
		var err := _build_level(level, tileset, scene_path)
		if err == OK:
			result.saved.append(scene_path)
		else:
			result.errors.append("failed %s (error %d)" % [level["identifier"], err])
	return result


func _build_level(level: Dictionary, tileset: TileSet, scene_path: String) -> int:
	var root := Node2D.new()
	root.name = str(level["identifier"])
	_apply_level_meta(root, level)

	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = tileset
	root.add_child(ground)

	var solid_cells: Array[Vector2i] = []
	var entities: Array = []

	for layer in level.get("layerInstances", []):
		match str(layer.get("__type", "")):
			"IntGrid":
				_collect_solid(layer, solid_cells)
			"Entities":
				entities.append_array(layer.get("entityInstances", []))
			_:
				pass

	if not solid_cells.is_empty():
		if tileset.get_terrain_sets_count() > TERRAIN_SET:
			ground.set_cells_terrain_connect(solid_cells, TERRAIN_SET, TERRAIN_ID, false)
		else:
			push_warning("TileSet has no terrain set %d; painting a plain tile instead" % TERRAIN_SET)
			for cell in solid_cells:
				ground.set_cell(cell, 0, Vector2i(4, 2))

	_build_entities(root, entities)
	for child in root.get_children():
		if child.owner == null:
			_set_owner(child, root)

	var packed := PackedScene.new()
	var pack_err := packed.pack(root)
	if pack_err != OK:
		root.free()
		return pack_err
	var save_err := ResourceSaver.save(packed, scene_path)
	root.free()
	return save_err


func _collect_solid(layer: Dictionary, solid: Array[Vector2i]) -> void:
	var width := int(layer.get("__cWid", 0))
	var csv: Array = layer.get("intGridCsv", [])
	# Offsets are stored in pixels; the LDtk grid is authoritative for cell coordinates.
	var ox := int(layer.get("pxOffsetX", 0)) / TILE_SIZE
	var oy := int(layer.get("pxOffsetY", 0)) / TILE_SIZE
	for i in csv.size():
		if int(csv[i]) != SOLID:
			continue
		@warning_ignore("integer_division")
		var row := i / width
		solid.append(Vector2i(i % width + ox, row + oy))


func _build_entities(root: Node2D, entities: Array) -> void:
	var counters := {}
	for entity in entities:
		var kind := str(entity.get("__identifier", ""))
		var px: Array = entity.get("px", [0, 0])
		var position := Vector2(float(px[0]), float(px[1]))
		var size := Vector2(float(entity.get("width", 16)), float(entity.get("height", 16)))
		var fields := _decode_fields(entity.get("fieldInstances", []))
		counters[kind] = int(counters.get(kind, 0)) + 1

		var node: Node2D
		match kind:
			"Enemy":
				var enemy_kind := str(fields.get("kind", "Dummy"))
				var scene_path: String = ENEMY_SCENES.get(enemy_kind, ENEMY_SCENES["Dummy"])
				var packed: PackedScene = load(scene_path)
				if packed == null:
					push_warning("unknown enemy scene %s" % scene_path)
					continue
				node = packed.instantiate()
				node.name = "%s_%d" % [enemy_kind, counters[kind]]
			"PlayerSpawn":
				node = Marker2D.new()
				node.name = "PlayerSpawn"
			"Exit":
				var area := Area2D.new()
				area.name = "Exit"
				area.collision_layer = 0
				area.collision_mask = PLAYER_COLLISION_LAYER
				area.monitorable = false
				var shape := RectangleShape2D.new()
				shape.size = size
				var collider := CollisionShape2D.new()
				collider.shape = shape
				collider.position = Vector2(0, -size.y * 0.5)
				area.add_child(collider)
				node = area
			_:
				push_warning("unmapped LDtk entity '%s'" % kind)
				continue

		node.position = position
		for key in fields:
			node.set_meta("ldtk_" + str(key), fields[key])
		root.add_child(node)
		var group: String = GROUP_BY_ENTITY.get(kind, "")
		if not group.is_empty():
			node.add_to_group(group)
		_set_owner(node, root)


func _decode_fields(instances: Array) -> Dictionary:
	var out := {}
	for field in instances:
		out[str(field.get("__identifier", ""))] = field.get("__value")
	return out


func _apply_level_meta(root: Node2D, level: Dictionary) -> void:
	var fields := _decode_fields(level.get("fieldInstances", []))
	for key in fields:
		root.set_meta("ldtk_" + str(key), fields[key])
	root.set_meta("ldtk_uid", level.get("uid", 0))
	root.set_meta("ldtk_identifier", level.get("identifier", ""))
	root.set_meta("ldtk_px_wid", level.get("pxWid", 0))
	root.set_meta("ldtk_px_hei", level.get("pxHei", 0))


func _set_owner(node: Node, owner: Node) -> void:
	node.owner = owner
	for child in node.get_children():
		if child.owner == null:
			_set_owner(child, owner)
