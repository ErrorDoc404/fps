class_name CampaignMap
extends RefCounted
## Loads editor-authored native geometry. No gameplay geometry is generated at runtime.
static func build(parent: Node3D, map_id: String, visuals: bool) -> Dictionary:
	var path := "res://world/campaign/%s.tscn" % map_id
	var packed := load(path) as PackedScene
	assert(packed != null, "Missing campaign scene: "+path)
	var level := packed.instantiate() as Node3D
	if not visuals:
		for visual in level.find_children("*", "VisualInstance3D", true, false):
			visual.free()
		for label in level.find_children("*", "Label3D", true, false):
			label.free()
	parent.add_child(level)
	var result := {"bounds": level.get_meta("map_bounds"), "zones": {}, "interactables": {}, "footprints": [], "extraction": Vector3.ZERO, "extraction_sites": {}}
	for raw in level.find_children("*", "StaticBody3D", true, false):
		var body := raw as StaticBody3D
		if not body.has_meta("footprint"):
			continue
		var size: Vector2 = body.get_meta("footprint")
		var pos := body.global_position
		result["footprints"].append([pos.x,pos.z,size.x,size.y,body.global_rotation.y])
	for raw in level.find_children("*", "Marker3D", true, false):
		var marker := raw as Marker3D
		var pos := marker.global_position
		if marker.has_meta("target_id"):
			result["interactables"][marker.get_meta("target_id")] = {"pos": pos, "label": marker.get_meta("target_label")}
		if marker.has_meta("zone_id"):
			var id: String = marker.get_meta("zone_id")
			var size: Vector3 = marker.get_meta("zone_size")
			if marker.get_meta("extraction_site", false):
				result["zones"][id] = AABB(pos-Vector3(size.x*0.5,1,size.z*0.5),size)
				result["extraction_sites"][id] = pos
				if id == "extraction_zone":
					result["extraction"] = pos
			else:
				result["zones"][id] = AABB(pos-Vector3(size.x*0.5,0,size.z*0.5),size)
	if result["extraction_sites"].size() <= 1:
		result.erase("extraction_sites")
	if visuals:
		var art_path := "res://world/campaign/%s_art.tscn" % map_id
		var art_scene := load(art_path) as PackedScene
		if art_scene:
			var art := art_scene.instantiate() as Node3D
			parent.add_child(art)
			for prop in art.get_children():
				if prop.has_meta("atlas"):
					Poly.apply_material(prop, Poly.atlas(prop.get_meta("atlas")))
	return result
