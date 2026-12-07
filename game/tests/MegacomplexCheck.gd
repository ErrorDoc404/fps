extends Node
## Run: godot --headless --path game res://tests/MegacomplexCheck.tscn
var failures := 0
func check(label: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1

func _ready() -> void:
	Geo.visuals = false
	var region := NavigationRegion3D.new()
	add_child(region)
	var map := Node3D.new()
	region.add_child(map)
	var data := MegacomplexMap.new().build(map)
	check("600m bounds",data["bounds"]==Rect2(-300,-300,600,600))
	check("4 tunnel entrances",data["tunnel_entries"].size()==4)
	check("multi-floor decks",data["upper_decks"].size()>=4)
	check("3 extraction sites",data["extraction_sites"].size()==3)
	var mission := GameData.mission("op01x")
	for o in mission["objectives"]:
		if o.has("target"):
			check("objective "+o["id"],data["interactables"].has(o["target"]))
		if o.has("zone"):
			check("zone "+o["zone"],data["zones"].has(o["zone"]))
		for z in o.get("alternate_zones",[]):
			check("alternate "+z,data["zones"].has(z))
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := map.get_world_3d().direct_space_state
	for mouth in data["tunnel_entries"]:
		var entry: Vector3 = mouth
		var inward := -signf(entry.z)
		var sample := entry+Vector3(0,0,inward*12.0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(sample+Vector3.UP*2,sample-Vector3.UP*6,1))
		check("ramp "+str(entry),not hit.is_empty() and absf(float(hit.get("position",Vector3.INF).y)+2.25)<0.25)
	for at in [Vector3(-116,-4.5,0),Vector3(0,-4.5,-110),Vector3(0,-4.5,0),Vector3(0,-4.5,110),Vector3(116,-4.5,0)]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP,at-Vector3.UP,1))
		check("tunnel floor "+str(at),not hit.is_empty() and absf(float(hit.get("position",Vector3.INF).y)+4.5)<0.1)
	var nav := NavigationMesh.new()
	nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav.cell_size = 0.5
	nav.cell_height = 0.25
	nav.agent_radius = 0.4
	nav.agent_height = 1.8
	nav.agent_max_climb = 0.5
	region.navigation_mesh = nav
	var began := Time.get_ticks_msec()
	region.bake_navigation_mesh(false)
	print("Navigation bake ms: ",Time.get_ticks_msec()-began," polygons: ",nav.get_polygon_count())
	check("non-empty navigation",nav.get_polygon_count()>0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var nav_map := region.get_navigation_map()
	var route := NavigationServer3D.map_get_path(nav_map,Vector3(-116,-4.5,-40),Vector3(116,-4.5,40),true)
	check("connected underground navigation",route.size()>1 and route[route.size()-1].distance_to(Vector3(116,-4.5,40))<2.0)
	for z in [-110.0,110.0]:
		var alternate := NavigationServer3D.map_get_path(nav_map,Vector3(-116,-4.5,z),Vector3(116,-4.5,z),true)
		check("alternate connector "+str(z),alternate.size()>1 and alternate[alternate.size()-1].distance_to(Vector3(116,-4.5,z))<2.0)
	var surface_route := NavigationServer3D.map_get_path(nav_map,Vector3(-116,0,-200),Vector3(-116,-4.5,-120),true)
	check("surface-to-underground navigation",surface_route.size()>1 and surface_route[surface_route.size()-1].distance_to(Vector3(-116,-4.5,-120))<2.0)
	print("Megacomplex checks failed: ",failures)
	get_tree().quit(0 if failures==0 else 1)
