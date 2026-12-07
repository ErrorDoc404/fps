class_name Fx
extends Node3D
## Client-only visual effects: tracers, impacts, throwables, smoke, flash detonation, extraction helicopter.

var _throwables := {}   # id -> {node, vel}
var _heli: Node3D
var _heli_t := 0.0
var _heli_target := Vector3.ZERO
var _spinners: Array = []

func tracer(from: Vector3, to: Vector3) -> void:
	var len := from.distance_to(to)
	if len < 0.5:
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.015, 0.015, min(len, 6.0))
	mi.mesh = bm
	mi.material_override = Geo.mat(Color(1.0, 0.85, 0.5), 1.0, 0.0, Color(1.0, 0.75, 0.35))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.look_at_from_position(from, to, Vector3.UP if abs((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
	var tw := create_tween()
	var dur: float = clampf(len / 400.0, 0.03, 0.25)
	tw.tween_property(mi, "global_position", to, dur).from(from + (to - from).normalized() * min(len, 6.0) * 0.5)
	tw.tween_callback(mi.queue_free)

func impact(pos: Vector3, normal: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 14
	p.lifetime = 0.42
	p.explosiveness = 1.0
	p.direction = normal
	p.spread = 35.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.5
	p.gravity = Vector3(0, -6, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var m := SphereMesh.new()
	m.radius = 0.025
	m.height = 0.05
	m.radial_segments = 4
	m.rings = 2
	p.mesh = m
	p.material_override = Geo.mat(Color(0.55, 0.5, 0.42))
	add_child(p)
	p.global_position = pos
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)
	_burst(pos, normal, 8, 0.22, 4.0, Color(1.0, 0.67, 0.25, 0.9), 0.045)
	_burst(pos, normal, 6, 0.7, 0.7, Color(0.59, 0.54, 0.47, 0.45), 0.3)
	Sfx.play_3d("impact", pos, -12.0)

func throwable(id: int, kind: String, pos: Vector3, vel: Vector3) -> void:
	var n := Geo.cyl(0.04, 0.12, Color(0.3, 0.35, 0.3) if kind == "smoke" else Color(0.2, 0.2, 0.25), Vector3.ZERO, self)
	n.global_position = pos
	_throwables[id] = {"node": n, "vel": vel}

func detonate(id: int, kind: String, pos: Vector3) -> void:
	if _throwables.has(id):
		_throwables[id]["node"].queue_free()
		_throwables.erase(id)
	if kind == "flash":
		var l := OmniLight3D.new()
		l.light_energy = 16.0
		l.omni_range = 14.0
		add_child(l)
		l.global_position = pos + Vector3.UP * 0.3
		var tw := create_tween()
		tw.tween_property(l, "light_energy", 0.0, 0.4)
		tw.tween_callback(l.queue_free)
		_burst(pos + Vector3.UP * 0.2, Vector3.UP, 16, 0.35, 4.5, Color(1.0, 0.85, 0.5, 0.85), 0.06)
		Sfx.play_3d("bang", pos, 2.0)
	else:
		Sfx.play_3d("smoke", pos, -2.0)

## Soft radial billboards, compatible with Forward+ and Compatibility.
var _soft_texture: GradientTexture2D

func _soft_material(tint: Color, additive := false) -> StandardMaterial3D:
	if _soft_texture == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
		_soft_texture = GradientTexture2D.new()
		_soft_texture.gradient = gradient
		_soft_texture.width = 64
		_soft_texture.height = 64
		_soft_texture.fill = GradientTexture2D.FILL_RADIAL
		_soft_texture.fill_from = Vector2(0.5, 0.5)
		_soft_texture.fill_to = Vector2(1.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _soft_texture
	mat.albedo_color = tint
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return mat

func _burst(pos: Vector3, normal: Vector3, count: int, life: float, speed: float, tint: Color, size: float, additive := false) -> void:
	var particles := CPUParticles3D.new()
	particles.emitting = false
	particles.one_shot = true
	particles.amount = count
	particles.lifetime = life
	particles.explosiveness = 1.0
	particles.direction = normal.normalized() if normal.length_squared() > 0.001 else Vector3.UP
	particles.spread = 45.0
	particles.initial_velocity_min = speed * 0.4
	particles.initial_velocity_max = speed
	particles.gravity = Vector3(0, -3.0 if size < 0.1 else 0.35, 0)
	particles.scale_amount_min = 0.5
	particles.scale_amount_max = 1.5
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	particles.mesh = quad
	particles.material_override = _soft_material(tint, additive or size < 0.1)
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(particles)
	particles.global_position = pos
	particles.emitting = true
	get_tree().create_timer(life + 0.2).timeout.connect(particles.queue_free)

func muzzle(pos: Vector3, direction: Vector3) -> void:
	_burst(pos, direction, 3, 0.08, 1.2, Color(1.0, 0.75, 0.3, 0.9), 0.26, true)

func smoke(pos: Vector3, radius: float, duration: float) -> void:
	if duration <= 0.0 or radius <= 0.0:
		return
	var cloud := Node3D.new()
	add_child(cloud)
	cloud.global_position = pos
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pos.x * 100) ^ int(pos.z * 100)
	var material := _soft_material(Color(0.65, 0.66, 0.64, 0.85))
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var grow_time := minf(1.1, duration * 0.35)
	for i in range(30):
		var puff := MeshInstance3D.new()
		puff.mesh = quad
		puff.material_override = material
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var angle := rng.randf_range(0, TAU)
		var distance := sqrt(rng.randf()) * radius * 0.68
		var target := Vector3(cos(angle) * distance, rng.randf_range(0.25, 1.8), sin(angle) * distance)
		var puff_size := radius * rng.randf_range(0.85, 1.5)
		puff.position = target * 0.15
		puff.scale = Vector3.ONE * puff_size * 0.15
		cloud.add_child(puff)
		var spread := cloud.create_tween().set_parallel(true)
		spread.tween_property(puff, "position", target, grow_time)
		spread.tween_property(puff, "scale", Vector3.ONE * puff_size, grow_time)
	var fade_time := minf(1.4, duration * 0.4)
	var fade := cloud.create_tween()
	fade.tween_interval(maxf(0.0, duration - fade_time))
	fade.tween_property(material, "albedo_color:a", 0.0, fade_time)
	fade.tween_callback(cloud.queue_free)

func helicopter(at: Vector3) -> void:
	if _heli:
		return
	_heli = Node3D.new()
	add_child(_heli)
	if Poly.available("PM/Fbx/SM_Veh_Helicopter_Transport_01.fbx"):
		# Extraction helicopter: supplied Synty transport helicopter; rotor meshes (if separate) spin.
		var hm := Poly.instance("PM/Fbx/SM_Veh_Helicopter_Transport_01.fbx", "PM/Textures/Veh_Heli_01_A.png")
		hm.rotation_degrees.y = 180.0
		_heli.add_child(hm)
		var rotor_holder := Node3D.new()
		rotor_holder.name = "Rotor"
		_heli.add_child(rotor_holder)
		var tail_holder := Node3D.new()
		tail_holder.name = "TailRotor"
		_heli.add_child(tail_holder)
		for mi in hm.find_children("*", "MeshInstance3D", true, false):
			var nm := String(mi.name).to_lower()
			if nm.contains("rotor") or nm.contains("blade"):
				_spinners.append(mi)
		_heli_target = at + Vector3(11, 0.0, -4)
		_heli.global_position = at + Vector3(10, 60, -120)
		_heli.rotation_degrees.y = 160
		Sfx.loop_3d("heli", _heli)
		return
	# Fallback: code-built utility helicopter.
	var paint := Mat.painted(Color(0.3, 0.33, 0.25), 0.6)
	var dark := Mat.painted(Color(0.18, 0.19, 0.16), 0.6)
	Geo.part(_heli, Vector3(2.4, 2.0, 5.2), Vector3(0, 1.6, 0), paint, Vector3.ZERO, 0.4)              # cabin
	Geo.part(_heli, Vector3(2.0, 1.4, 1.6), Vector3(0, 1.45, -3.0), paint, Vector3(12, 0, 0), 0.45)     # nose
	Geo.part(_heli, Vector3(1.9, 0.8, 1.2), Vector3(0, 1.95, -3.05), Mat.glass(Color(0.2, 0.3, 0.32, 0.75)), Vector3(28, 0, 0), 0.2)
	Geo.part(_heli, Vector3(0.9, 0.8, 5.5), Vector3(0, 2.0, 4.8), paint, Vector3(-4, 0, 0), 0.2)        # tail boom
	Geo.part(_heli, Vector3(0.15, 1.6, 1.0), Vector3(0, 2.8, 7.4), paint, Vector3(-15, 0, 0), 0.05)     # fin
	Geo.part(_heli, Vector3(2.2, 0.08, 0.6), Vector3(0, 2.0, 6.5), paint, Vector3.ZERO, 0.03)           # stabiliser
	Geo.part(_heli, Vector3(1.4, 0.6, 2.2), Vector3(0, 2.85, -0.2), dark, Vector3.ZERO, 0.2)            # engine housing
	for x in [-1.2, 1.2]:
		Geo.part(_heli, Vector3(0.1, 0.1, 3.6), Vector3(x, 0.15, -0.3), dark, Vector3.ZERO, 0.03)        # skids
		for z in [-1.2, 0.8]:
			Geo.part(_heli, Vector3(0.08, 0.7, 0.08), Vector3(x * 0.9, 0.5, z), dark, Vector3(0, 0, -x * 10), 0.0)
		Geo.part(_heli, Vector3(0.05, 1.3, 1.6), Vector3(x, 1.5, 0.3), Mat.painted(Color(0.08, 0.08, 0.08)), Vector3.ZERO, 0.0)  # open door
	var star := Sprite3D.new()   # Task Force roundel from the supplied badge set
	star.texture = UiKit.tex("Badges/SPR_MilitaryCombat_Badge_Element_Star_01_Silver.png")
	if star.texture:
		star.pixel_size = 0.8 / float(star.texture.get_width())
	star.position = Vector3(0.46, 2.0, 4.0)
	star.rotation_degrees.y = 90
	star.modulate = Color(0.85, 0.85, 0.8)
	_heli.add_child(star)
	var rotor := Node3D.new()
	rotor.name = "Rotor"
	rotor.position = Vector3(0, 3.25, -0.2)
	_heli.add_child(rotor)
	Geo.tube(rotor, 0.12, 0.35, Vector3.ZERO, dark, Vector3.ZERO, 8)
	for a in [0.0, 90.0]:
		Geo.part(rotor, Vector3(14.5, 0.05, 0.38), Vector3(0, 0.16, 0), Mat.painted(Color(0.12, 0.12, 0.12)), Vector3(0, a, 0), 0.01)
	var tail := Node3D.new()
	tail.name = "TailRotor"
	tail.position = Vector3(0.25, 2.9, 7.6)
	_heli.add_child(tail)
	Geo.part(tail, Vector3(0.04, 2.0, 0.18), Vector3.ZERO, Mat.painted(Color(0.12, 0.12, 0.12)), Vector3.ZERO, 0.0)
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.2, 0.2)
	light.light_energy = 2.0
	light.position = Vector3(0, 0.2, 0)
	_heli.add_child(light)
	_heli_target = at + Vector3(11, 0.0, -4)
	_heli.global_position = at + Vector3(10, 60, -120)
	_heli.rotation_degrees.y = 160
	Sfx.loop_3d("heli", _heli)

func _process(dt: float) -> void:
	for id in _throwables:
		var t: Dictionary = _throwables[id]
		var n: Node3D = t["node"]
		var v: Vector3 = t["vel"]
		v.y -= 9.8 * dt
		var next := n.global_position + v * dt
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(n.global_position, next, 1))
		if hit:
			next = hit["position"] + hit["normal"] * 0.05
			v = Vector3.ZERO
		n.global_position = next
		t["vel"] = v
	if _heli:
		_heli.get_node("Rotor").rotate_y(dt * 25.0)
		_heli.get_node("TailRotor").rotate_x(dt * 40.0)
		for sp in _spinners:
			(sp as Node3D).rotate_object_local(Vector3.UP if not String(sp.name).to_lower().contains("tail") else Vector3.RIGHT, dt * 25.0)
		_heli.global_position = _heli.global_position.lerp(_heli_target, min(1.0, dt * 0.35))
