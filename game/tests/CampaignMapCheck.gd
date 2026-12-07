extends Node
## Run after importing: godot --headless --path game res://tests/CampaignMapCheck.tscn
var failures := 0
func check(label: String, valid: bool) -> void:
	print(("PASS " if valid else "FAIL ")+label)
	if not valid:
		failures += 1
func _ready() -> void:
	for id in ["op01","op02","op03","op04","op05","op06","op07"]:
		var root := Node3D.new()
		add_child(root)
		var data := CampaignMap.build(root,id,false)
		var mission := GameData.mission(id)
		check(id+" enabled",mission.get("playable",false))
		var bounds: Rect2 = data["bounds"]
		check(id+" large map",bounds.size.x>=600)
		for o in mission["objectives"]:
			if o.has("target"):
				check(id+" target "+o["target"],data["interactables"].has(o["target"]))
			if o.has("zone"):
				check(id+" zone "+o["zone"],data["zones"].has(o["zone"]))
			for z in o.get("alternate_zones",[]):
				check(id+" alternate "+z,data["zones"].has(z))
		await get_tree().physics_frame
		await get_tree().physics_frame
		var space := root.get_world_3d().direct_space_state
		for s in mission["spawn_points"]:
			var at := Vector3(s[0],s[1],s[2])
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*3,at-Vector3.UP*2,1))
			check(id+" spawn ground "+str(at),not hit.is_empty() and absf(float(hit.get("position",Vector3.INF).y)-at.y)<0.2)
		root.queue_free()
		await get_tree().process_frame
	print("Campaign map checks failed: ",failures)
	get_tree().quit(0 if failures==0 else 1)
