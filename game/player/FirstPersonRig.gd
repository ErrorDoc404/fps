extends Node3D
## Local-only first-person presentation: camera, arms + weapon view model, sway, bob, recoil,
## ADS transition, reload/switch animation, sprint pose and damage shake. No gameplay authority.

const VM_SCALE := 0.3
const VM_FOV_SQUEEZE := 0.84          # view model is scaled toward the camera so it never clips into walls
# CS2 / Valorant-style framing: weapon close, low in the bottom-right, canted slightly toward the crosshair.
const HIP_POS := Vector3(0.3, -0.27, -0.26)
const HIP_ROT := Vector3(0.02, 0.07, 0.0)
const PISTOL_POS := Vector3(0.14, -0.2, -0.34)   # pistols sit nearer the centre, both hands in view
const SPRINT_POS := Vector3(0.2, -0.33, -0.22)
const SPRINT_ROT := Vector3(-0.35, 0.8, 0.25)

var player: Player
var controller: Node
var camera: Camera3D
var _pivot: Node3D       # scaled container
var _vm_anchor: Node3D
var _vm: Node3D
var _vm_weapon := ""
var _ads := 0.0
var _bob_t := 0.0
var _kick := 0.0
var _kick_rot := Vector3.ZERO
var _shake := 0.0
var _sway := Vector2.ZERO
var _last_yaw := 0.0
var _last_pitch := 0.0
var _switch_anim := 0.0
var _flash: OmniLight3D
var _flash_mesh: Node3D
var _flash_t := 0.0
var _eye := 1.65
var _fp_arms: SoldierModel
var _gait_weight := 0.0
var _sprint_weight := 0.0
var _landing := 0.0
var _was_grounded := false
var _last_vertical := 0.0
var _move_lean := 0.0
var _breath_t := 0.0

func _ready() -> void:
	camera = Camera3D.new()
	camera.near = 0.01
	camera.far = 600.0
	camera.current = true
	add_child(camera)
	_pivot = Node3D.new()
	# Narrower "view-model FOV": compress X/Y toward the screen centre (depth unchanged), so weapon and real-length
	# arms read at a natural on-screen size without moving them out of arm's reach. ADS alignment is unaffected.
	_pivot.scale = Vector3(VM_SCALE * VM_FOV_SQUEEZE, VM_SCALE * VM_FOV_SQUEEZE, VM_SCALE)
	camera.add_child(_pivot)
	_vm_anchor = Node3D.new()
	_pivot.add_child(_vm_anchor)
	_flash = OmniLight3D.new()
	_flash.light_color = Color(1.0, 0.8, 0.5)
	_flash.omni_range = 6.0
	_flash.light_energy = 0.0
	camera.add_child(_flash)
	_flash.position = Vector3(0.05, -0.04, -0.4)
	player.inventory_changed.connect(_on_inv)

func _on_inv(inv: Dictionary) -> void:
	if inv.is_empty():
		return
	var id: String = inv["weapons"][inv["active"]]["id"]
	if id != _vm_weapon:
		_vm_weapon = id
		if _vm:
			_vm.queue_free()
		_vm = ViewModel.build(GameData.weapon(id), not Poly.available("PM/Chr/SK_Chr_Soldier_Male_01.fbx"))
		if _fp_arms == null and Poly.available("PM/Chr/SK_Chr_Soldier_Male_01.fbx"):
			_fp_arms = SoldierModel.new()
			_pivot.add_child(_fp_arms)
			_fp_arms.build_fp(player.class_id)
			_fp_arms.position = -_fp_arms.eye_offset() + Vector3(0, -0.04, -0.12)   # shoulders tucked just under/behind the camera (standard FPS rig)   # camera sits at the operator's eyes
		_vm_anchor.add_child(_vm)
		_set_no_shadow(_vm)
		_switch_anim = 1.0
		# muzzle flash: supplied Synty FX glow sprite, additive billboard
		var fl := Sprite3D.new()
		fl.texture = UiKit.tex("FX/SPR_FX_MilitaryCombat_Glow_01.png")
		fl.modulate = Color(1.0, 0.75, 0.35)
		fl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		fl.pixel_size = 0.12 / float(maxi(1, fl.texture.get_width())) if fl.texture else 0.001
		fl.shaded = false
		fl.no_depth_test = false
		var fm := StandardMaterial3D.new()
		fm.albedo_texture = fl.texture
		fm.albedo_color = Color(1.0, 0.75, 0.35)
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		fl.material_override = fm
		_vm.get_node("Muzzle").add_child(fl)
		_flash_mesh = fl
		_flash_mesh.visible = false

func _set_no_shadow(n: Node) -> void:
	if n is GeometryInstance3D:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_set_no_shadow(c)

func on_fire(def: Dictionary) -> void:
	_kick = 1.0
	_kick_rot = Vector3(deg_to_rad(float(def["recoil_pitch"])) * 2.0, randf_range(-0.03, 0.03), randf_range(-0.05, 0.05))
	_flash_t = 0.05
	Sfx.play_2d("shot_" + String(def.get("sound", "rifle")), -2.0)
	if _vm:
		var muzzle: Node3D = _vm.get_node("Muzzle")
		var from := muzzle.global_position
		var to := camera.global_position - camera.global_basis.z * 200.0
		var q := PhysicsRayQueryParameters3D.create(camera.global_position, to, 1 | 4)
		var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
		if hit:
			to = hit["position"]
		player.world.fx.tracer(from, to)
		if hit and hit["collider"] is StaticBody3D:
			player.world.fx.impact(hit["position"], hit["normal"])

func set_viewmodel_hidden(h: bool) -> void:
	_pivot.visible = not h

func dry_fire() -> void:
	Sfx.play_2d("dry", -6.0)

func add_shake(amount: float) -> void:
	_shake = min(1.0, _shake + amount)

func _process(dt: float) -> void:
	var m := player.motor
	var bob_mult: float = Settings.get_v("camera_bob")
	# eye height follows stance smoothly
	_eye = lerpf(_eye, PlayerMotor.eye_height(m), min(1.0, dt * 12.0))
	position = Vector3(0, _eye, 0)
	# ADS blend
	var ads_target := 1.0 if m["ads"] and not player.inv_mirror.get("reloading", false) else 0.0
	var def := GameData.weapon(_vm_weapon)
	var ads_time: float = def.get("ads_time", 0.2)
	_ads = move_toward(_ads, ads_target, dt / ads_time)
	var base_fov: float = Settings.get_v("fov")
	var fov_target: float = lerpf(base_fov, base_fov * float(def.get("ads_fov_mult", 0.8)), _ads)
	if m["sprinting"]:
		fov_target += 4.0 * bob_mult
	camera.fov = lerpf(camera.fov, fov_target, min(1.0, dt * 10.0))
	# Distance-driven gait and stance-aware camera feedback.
	var hspeed := Vector2(player.velocity.x, player.velocity.z).length()
	var grounded := player.is_on_floor()
	var stance: int = m["stance"]
	var stride := 0.78 if m["sprinting"] else (0.35 if stance == 2 else (0.48 if stance == 1 else 0.62))
	_bob_t = fposmod(_bob_t + dt * hspeed * PI / stride, TAU)
	var gait_target := clampf(hspeed / 3.4, 0.0, 1.0) if grounded else 0.0
	_gait_weight = lerpf(_gait_weight, gait_target, 1.0 - exp(-dt * 10.0))
	_sprint_weight = lerpf(_sprint_weight, 1.0 if m["sprinting"] else 0.0, 1.0 - exp(-dt * 8.0))
	var stance_scale := 0.4 if stance == 2 else (0.65 if stance == 1 else 1.0)
	var bob_amt := _gait_weight * bob_mult * stance_scale * (1.0 - _ads * 0.85)
	var bob := Vector3(sin(_bob_t) * 0.014, cos(_bob_t * 2.0) * 0.012, 0) * bob_amt * (1.0 + _sprint_weight * 0.45)
	if grounded and not _was_grounded and _last_vertical < -1.0:
		_landing = clampf(-_last_vertical / 10.0, 0.0, 1.0)
	_was_grounded = grounded
	_last_vertical = player.velocity.y
	_landing = move_toward(_landing, 0.0, dt * 4.0)
	var local_velocity := player.global_basis.inverse() * player.velocity
	_move_lean = lerpf(_move_lean, clampf(-local_velocity.x / 5.6, -1.0, 1.0), 1.0 - exp(-dt * 9.0))
	_breath_t = fposmod(_breath_t + dt * 1.6, TAU)
	# look sway (weapon lags behind mouse)
	var dyaw := wrapf(controller.yaw - _last_yaw, -PI, PI)
	var dpitch: float = controller.pitch - _last_pitch
	_last_yaw = controller.yaw
	_last_pitch = controller.pitch
	_sway = _sway.lerp(Vector2(clampf(dyaw * 2.5, -0.08, 0.08), clampf(dpitch * 2.5, -0.08, 0.08)), min(1.0, dt * 10.0))
	_sway = _sway.lerp(Vector2.ZERO, min(1.0, dt * 6.0))
	# recoil + shake decay
	_kick = move_toward(_kick, 0.0, dt * 9.0)
	_shake = move_toward(_shake, 0.0, dt * 2.0)
	var shake_v := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.02 * bob_mult
	camera.rotation = Vector3(controller.pitch + _kick_rot.x * _kick * 0.25, 0, _kick_rot.z * _kick * 0.3) + shake_v
	camera.position = bob * 0.5 + Vector3(0, -_landing * 0.045 * bob_mult, 0)
	camera.rotation.z += _move_lean * 0.018 * bob_mult * (1.0 - _ads)
	# view model placement
	if _vm:
		var sight_y: float = _vm.get_node("Sight").position.y
		var ads_pos := Vector3(0, -sight_y, -0.2 if def.get("model", "") != "pistol" else -0.3)
		var hip: Vector3 = PISTOL_POS if def.get("model", "") == "pistol" else HIP_POS
		var pos := hip.lerp(ads_pos, _ads)
		var rot := HIP_ROT * (1.0 - _ads)
		var sprint_blend := _sprint_weight
		pos = pos.lerp(SPRINT_POS, sprint_blend * 0.9)
		rot = rot.lerp(SPRINT_ROT, sprint_blend * 0.9)
		var reload_left: float = player.inv_mirror.get("reload_left", 0.0)
		var reloading: bool = player.inv_mirror.get("reloading", false)
		var mag: Node3D = _vm.get_node("Mag")
		if reloading:
			rot += Vector3(0.35, -0.3, 0.6)
			pos += Vector3(-0.03, -0.04, 0.0)
			var phase := fmod(Time.get_ticks_msec() / 1000.0, 1.6) / 1.6
			mag.position.y = -0.04 - (0.25 * sin(phase * PI)) if reload_left > 0.3 else -0.04
		else:
			mag.position.y = -0.04
		if player.is_downed_net() or player.is_eliminated_net() or player.inv_mirror.get("use_left", 0.0) > 0.0:
			pos += Vector3(0, -0.4, 0)
		_switch_anim = move_toward(_switch_anim, 0.0, dt * 2.5)
		pos += Vector3(0, -0.3 * _switch_anim, 0)
		pos += Vector3(0, 0, 0.05 * _kick)
		pos += Vector3(-_sway.x * 0.3, _sway.y * 0.3, 0) * (1.0 - _ads * 0.7)
		pos += Vector3(bob.x, -bob.y - _landing * 0.055 * bob_mult + sin(_breath_t) * 0.003 * bob_mult * (1.0 - _gait_weight), 0)
		_vm_anchor.position = _vm_anchor.position.lerp(pos, min(1.0, dt * 18.0))
		var target_rot := rot + Vector3(_kick * 0.08, _sway.x * 1.5, _sway.x * 1.0)
		_vm_anchor.rotation = _vm_anchor.rotation.lerp(target_rot, min(1.0, dt * 14.0))
	# real arms follow the weapon: wrists just behind the grip and on the handguard (IK, true arm lengths)
	if _fp_arms and _vm and _vm.has_node("Grip"):
		var vx := _vm_anchor.transform * _vm.transform
		var fwd := (vx.basis * Vector3.FORWARD).normalized()
		var up := (vx.basis * Vector3.UP).normalized()
		var wr: Vector3 = vx * _vm.get_node("Grip").position - fwd * 0.075 - up * 0.01
		var wl: Vector3 = vx * _vm.get_node("LeftHand").position - fwd * 0.05 - up * 0.04
		_fp_arms.visible = _pivot.visible and not (player.is_downed_net() or player.is_eliminated_net())
		_fp_arms.pose_fp(dt, wr, wl)
	# muzzle flash
	_flash_t -= dt
	_flash.light_energy = 4.0 * clampf(_flash_t / 0.05, 0.0, 1.0) if _pivot.visible else 0.0
	if _flash_mesh:
		_flash_mesh.visible = _flash_t > 0.0
		if _flash_t > 0.0:
			_flash_mesh.scale = Vector3.ONE * randf_range(0.95, 1.65)
