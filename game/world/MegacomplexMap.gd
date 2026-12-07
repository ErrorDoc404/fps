class_name MegacomplexMap
extends IndustrialMap
## Original 600 x 600 m industrial district inspired by the approved Design A board.
## Geometry-first implementation: same static collision on clients and dedicated server.

func build(parent: Node3D) -> Dictionary:
	root = parent
	rng.seed = 62017
	info = {"zones": {}, "interactables": {}, "footprints": [], "bounds": Rect2(-300, -300, 600, 600), "extraction": Vector3(-243, 0, -243)}
	Geo.solid(root, Vector3(620, 1, 620), Vector3(0, -0.5, 0), m(func(): return Mat.ground(Color(0.56, 0.51, 0.42))))
	_boundary()
	_roads()
	# Factory blocks leave open internal service courts and connectors.
	_hall(Vector2(-48, -32), Vector2(80, 90), 12.0, "FACTORY / PRODUCTION", Color(0.49, 0.38, 0.30), true)
	_hall(Vector2(48, -40), Vector2(76, 70), 10.0, "FACTORY / ASSEMBLY", Color(0.46, 0.39, 0.33), true)
	_hall(Vector2(0, 51), Vector2(100, 52), 8.0, "FACTORY / DISPATCH", Color(0.50, 0.43, 0.35), true)
	_hall(Vector2(-161, -174), Vector2(70, 48), 8.0, "WAREHOUSE A", Color(0.47, 0.49, 0.55), false)
	_hall(Vector2(191, -105), Vector2(76, 56), 8.0, "WAREHOUSE B", Color(0.43, 0.49, 0.56), false)
	_hall(Vector2(193, 119), Vector2(74, 60), 8.0, "WAREHOUSE C", Color(0.48, 0.48, 0.56), false)
	_hall(Vector2(-160, 125), Vector2(76, 55), 6.0, "ADMINISTRATION", Color(0.56, 0.57, 0.52), true)
	_hall(Vector2(-160, 201), Vector2(52, 32), 5.0, "SECURITY / RECORDS", Color(0.52, 0.54, 0.50), true)
	_hall(Vector2(141, -15), Vector2(35, 36), 5.0, "SERVICE WORKSHOP", Color(0.51, 0.52, 0.46), true)
	_hall(Vector2(147, 48), Vector2(42, 28), 5.0, "MAINTENANCE", Color(0.50, 0.48, 0.43), true)
	_hall(Vector2(0, -184), Vector2(58, 32), 6.0, "POWER CONTROL", Color(0.55, 0.51, 0.38), true)
	_rail_yard()
	_substation()
	_loading()
	_tank_farms()
	_drainage()
	_covers()
	_terminal("factory_intel", Vector3(-63, 0, -53), "Recover factory intelligence")
	_terminal("power_logs", Vector3(10, 0, -188), "Download power station logs")
	_terminal("admin_records", Vector3(-170, 0, 114), "Recover administrative records")
	_terminal("warehouse_cache", Vector3(208, 0, 104), "Inspect supply cache")
	info["zones"]["rail_yard"] = AABB(Vector3(-260, -1, -95), Vector3(78, 8, 178))
	info["zones"]["loading_yard"] = AABB(Vector3(-65, -1, 94), Vector3(130, 8, 92))
	var exits := {"extraction_zone": Vector3(-243, 0, -243), "extract_bravo": Vector3(243, 0, -243), "extract_charlie": Vector3(243, 0, 243)}
	for id in exits:
		var pos: Vector3 = exits[id]
		info["zones"][id] = AABB(pos - Vector3(9, 1, 9), Vector3(18, 8, 18))
		_pad(pos, String(id))
	info["extraction_sites"] = exits
	return info

func _boundary() -> void:
	_wall_x(-294, -294, 294, 3.4, [[-250, -236], [236, 250]], "perimeter")
	_wall_x(294, -294, 294, 3.4, [[-242, -228], [-8, 8], [236, 250]], "perimeter")
	_wall_z(-294, -294, 294, 3.4, [[-38, -24]], "perimeter")
	_wall_z(294, -294, 294, 3.4, [[-10, 4]], "perimeter")
	# Physical outer boundary even at the decorative gate openings.
	for x in [-300.0, 300.0]:
		_block(Vector3(1, 8, 600), Vector3(x, 4, 0), 0.0, false)
	for z in [-300.0, 300.0]:
		_block(Vector3(600, 8, 1), Vector3(0, 4, z), 0.0, false)

func _roads() -> void:
	if not V:
		return
	var asphalt := Mat.asphalt()
	var lines := Mat.painted(Color(0.77, 0.72, 0.48), 0.85)
	for x in [-270.0, -105.0, 105.0, 270.0]:
		Geo.part(root, Vector3(12, 0.035, 550), Vector3(x, 0.02, 0), asphalt, Vector3.ZERO, 0.0)
		for z in range(-260, 261, 16):
			Geo.part(root, Vector3(0.18, 0.01, 5), Vector3(x, 0.045, z), lines, Vector3.ZERO, 0.0)
	for z in [-270.0, -120.0, 0.0, 92.0, 225.0, 270.0]:
		Geo.part(root, Vector3(550, 0.035, 10), Vector3(0, 0.021, z), asphalt, Vector3.ZERO, 0.0)
		for x in range(-260, 261, 16):
			Geo.part(root, Vector3(5, 0.01, 0.18), Vector3(x, 0.047, z), lines, Vector3.ZERO, 0.0)

func _hall(center: Vector2, size: Vector2, h: float, title: String, tint: Color, rooms: bool) -> void:
	var x0 := center.x - size.x * 0.5
	var x1 := center.x + size.x * 0.5
	var z0 := center.y - size.y * 0.5
	var z1 := center.y + size.y * 0.5
	# Independent entrances on every side, with secondary doorways in long walls.
	var dx := size.x * 0.25
	var dz := size.y * 0.25
	_wall_x(z0, x0, x1, h, [[center.x-dx-2, center.x-dx+2], [center.x+dx-2, center.x+dx+2]], "warehouse")
	_wall_x(z1, x0, x1, h, [[center.x-dx-2, center.x-dx+2], [center.x+dx-2, center.x+dx+2]], "warehouse")
	_wall_z(x0, z0, z1, h, [[center.y-dz-2, center.y-dz+2], [center.y+dz-2, center.y+dz+2]], "warehouse")
	_wall_z(x1, z0, z1, h, [[center.y-dz-2, center.y-dz+2], [center.y+dz-2, center.y+dz+2]], "warehouse")
	_solid(Vector3(size.x+0.6, 0.32, size.y+0.6), Vector3(center.x, h+0.16, center.y), func(): return Mat.corrugated(tint), 0.0, false)
	if rooms:
		_wall_x(center.y, x0+0.2, x1-0.2, minf(h-0.5, 3.6), [[center.x-dx-2, center.x-dx+2], [center.x+dx-2, center.x+dx+2]], "office", 0.22, 2.7)
		_wall_z(center.x, z0+0.2, center.y-0.2, 3.6, [[center.y-dz-2, center.y-dz+2]], "office", 0.22, 2.7)
	else:
		for x in [center.x-dx, center.x+dx]:
			for z in [center.y-dz, center.y+dz]:
				_solid(Vector3(2.2, 2.7, 7.0), Vector3(x, 1.35, z), func(): return Mat.wood(Color(0.5,0.42,0.30)))
	for x in [x0+3, x1-3]:
		for z in [z0+3, z1-3]:
			_crate(Vector3(x, 0, z), 1.3)
	if V:
		Geo.part(root, Vector3(size.x-0.5, 0.025, size.y-0.5), Vector3(center.x, 0.025, center.y), Mat.concrete(Color(0.59,0.57,0.53)), Vector3.ZERO, 0.0)
		_sign(title, Vector3(center.x, minf(h-0.6,4.5), z1+0.24))
		for x in [center.x-dx, center.x+dx]:
			for z in [center.y-dz, center.y+dz]:
				Props.hanging_lamp(root, Vector3(x, h-0.6, z), 4.0, 22.0)
		for x in range(int(x0+5), int(x1-4), 10):
			Geo.part(root, Vector3(0.3, 0.6, size.y-0.5), Vector3(x, h-0.42, center.y), Mat.metal(), Vector3.ZERO, 0.02)
	# Walkable ramp and overlook in the central production hall only.
	if title == "FACTORY / PRODUCTION":
		_platform(center, size)

func _platform(center: Vector2, size: Vector2) -> void:
	var x := center.x - size.x * 0.5 + 8.0
	var z := center.y - size.y * 0.5 + 10.0
	_solid(Vector3(9, 0.35, 12), Vector3(x, 3.0, z), func(): return Mat.metal(), 0.0, false)
	# Inclined collider rather than stairs: CharacterBody3D and navigation can traverse it.
	var ramp := Geo.solid(root, Vector3(3.0, 0.30, 13.0), Vector3(x, 1.43, z+12.2), m(func(): return Mat.metal()), 0.0)
	ramp.rotation_degrees.x = 13.0
	for side in [-1.0, 1.0]:
		_solid(Vector3(0.15, 1.0, 12), Vector3(x+side*4.4, 3.65, z), func(): return Mat.metal(), 0.0, false)
	_solid(Vector3(9, 1, 0.15), Vector3(x, 3.65, z-5.9), func(): return Mat.metal(), 0.0, false)

func _crate(pos: Vector3, size: float) -> void:
	var at := pos + Vector3.UP * size * 0.5
	_block(Vector3.ONE * size, at)
	if V:
		Props.crate(_node(at), size)

func _container_at(pos: Vector3, angle: float, index: int) -> void:
	var at := pos + Vector3.UP * 1.3
	_block(Vector3(2.5,2.6,6.1), at, angle)
	if V:
		Props.container(_node(at, angle), Props.C_CONTAINER[index % Props.C_CONTAINER.size()])

func _rail_yard() -> void:
	for x in [-245.0,-228.0,-211.0,-194.0]:
		if V:
			for offset in [-0.72,0.72]:
				Geo.part(root, Vector3(0.12,0.12,158), Vector3(x+offset,0.06,-2), Mat.metal(), Vector3.ZERO, 0.0)
			for z in range(-80,78,3):
				Geo.part(root, Vector3(2.5,0.07,0.25), Vector3(x,0.04,z), Mat.wood(), Vector3.ZERO, 0.0)
		for z in [-60.0,-22.0,25.0,60.0]:
			_solid(Vector3(3,3.2,12), Vector3(x,1.6,z), func(): return Mat.corrugated(Color(0.43,0.32,0.25)))
			if V:
				for dz in [-4.0,4.0]:
					Geo.part(root, Vector3(3.1,0.5,1.5), Vector3(x,0.4,z+dz), Mat.metal(), Vector3.ZERO, 0.03)
	_sign("RAIL YARD", Vector3(-220,2,88))

func _substation() -> void:
	for x in [-44.0,0.0,44.0]:
		for z in [-235.0,-215.0]:
			_solid(Vector3(6,3,5), Vector3(x,1.5,z), func(): return Mat.metal(Color(0.42,0.44,0.40)))
			if V:
				for dx in [-2.0,0.0,2.0]:
					Geo.tube(root,0.24,1.8,Vector3(x+dx,3.85,z),Mat.metal(),Vector3.ZERO,8)
	_wall_x(-251,-64,64,2.5,[[-12,12]],"perimeter")
	_wall_z(-64,-251,-203,2.5,[[-231,-223]],"perimeter")
	_wall_z(64,-251,-203,2.5,[[-231,-223]],"perimeter")

func _loading() -> void:
	for x in [-48.0,-24.0,24.0,48.0]:
		for z in [115.0,145.0,173.0]:
			_container_at(Vector3(x,0,z),90.0 if int(z)%2 else 0.0,int(absf(x+z)))
	for x in [-54.0,-36.0,36.0,54.0]:
		_block(Vector3(2.4,1.6,5.5),Vector3(x,1.1,104))
		if V:
			Props.truck(_node(Vector3(x,1.35,104)),Color(0.45,0.48,0.35))
	_sign("LOADING DOCKS",Vector3(0,2,184))

func _tank_farms() -> void:
	for at in [Vector3(164,0,-208),Vector3(192,0,-208),Vector3(220,0,-208),Vector3(184,0,209),Vector3(214,0,209)]:
		Geo.solid_cyl(root,8,12,at+Vector3.UP*6,null)
		info["footprints"].append([at.x,at.z,16,16,0.0])
		if V:
			Props.tank(_node(at+Vector3.UP*6),8.0,12.0)
	for x in [-45.0,45.0]:
		_solid(Vector3(6,14,6),Vector3(x,7,-91),func(): return Mat.concrete(Color(0.49,0.44,0.39)))
		if V:
			Geo.tube(root,1.5,22,Vector3(x,25,-91),Mat.metal(Color(0.43,0.34,0.28)),Vector3.ZERO,12)

func _drainage() -> void:
	# Surface drainage corridor (the underground network is a later geometry pass).
	if V:
		Geo.part(root,Vector3(514,0.025,12),Vector3(0,0.035,252),Mat.painted(Color(0.20,0.37,0.39),0.4),Vector3.ZERO,0.0)
	for x in [-180.0,-60.0,60.0,180.0]:
		_solid(Vector3(9,0.18,15),Vector3(x,0.09,252),func(): return Mat.concrete(),0.0,false)
	for z in [245.0,259.0]:
		_wall_x(z,-250,250,1.1,[[-185,-175],[-65,-55],[55,65],[175,185]],"perimeter")

func _covers() -> void:
	# Hand-placed clusters leave several traversable connections between each district.
	for p in [Vector3(-97,0,92),Vector3(-110,0,-118),Vector3(104,0,-98),Vector3(100,0,78),Vector3(-112,0,178),Vector3(105,0,174),Vector3(-178,0,-126),Vector3(165,0,-65),Vector3(234,0,55),Vector3(-86,0,-207),Vector3(75,0,208),Vector3(-60,0,217),Vector3(-100,0,12),Vector3(105,0,25),Vector3(-220,0,105),Vector3(235,0,-155)]:
		_block(Vector3(3.2,0.95,0.6),p+Vector3.UP*0.475,15.0)
		if V:
			Props.jersey_barrier(_node(p+Vector3.UP*0.475,15.0))
		_crate(p+Vector3(4,0,3),1.4)
		_crate(p+Vector3(-4,0,-3),1.2)

func _terminal(id: String, at: Vector3, label: String) -> void:
	_solid(Vector3(1.8,0.85,0.8),at+Vector3.UP*0.425,func(): return Mat.painted(Color(0.25,0.27,0.24)))
	info["interactables"][id] = {"pos": at+Vector3.UP*1.1, "label": label}
	if V:
		Geo.part(root,Vector3(0.45,0.28,0.06),at+Vector3.UP*1.02,Mat.emissive(Color(0.28,0.75,0.60)),Vector3(-12,0,0),0.01)

func _pad(at: Vector3, id: String) -> void:
	if not V:
		return
	Geo.part(root,Vector3(18,0.035,18),at+Vector3.UP*0.035,Mat.concrete(),Vector3.ZERO,0.0)
	var paint := Mat.painted(Color(0.85,0.8,0.55))
	for x in [-2.0,2.0]:
		Geo.part(root,Vector3(0.5,0.02,6),at+Vector3(x,0.065,0),paint,Vector3.ZERO,0.0)
	Geo.part(root,Vector3(4,0.02,0.5),at+Vector3.UP*0.065,paint,Vector3.ZERO,0.0)
	for x in [-7.5,7.5]:
		for z in [-7.5,7.5]:
			Geo.part(root,Vector3(0.3,0.15,0.3),at+Vector3(x,0.1,z),Mat.emissive(Color(0.4,1,0.6)),Vector3.ZERO,0.02)
	_sign("EXFIL "+id.to_upper().replace("EXTRACT_","").replace("EXTRACTION_ZONE","ALPHA"),at+Vector3(0,2,8))

func _sign(title: String, at: Vector3) -> void:
	if not V:
		return
	var sign := Label3D.new()
	sign.text = title
	sign.font_size = 64
	sign.pixel_size = 0.013
	sign.outline_size = 8
	sign.modulate = Color(0.91,0.87,0.71)
	sign.position = at
	root.add_child(sign)
