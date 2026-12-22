extends Node3D
class_name PlayerBoat

# Enclosed Hydroplane Racing Boat (no in-race rider — saves ~300k triangles across 16 racers!)
# Upgraded with:
# - Lightweight 3D V-wake ribbon trail behind stern (GL Compatibility safe)
# - Soft contact drop shadow projected onto water plane (scales & fades with jump height)
# - One-shot splash burst particles on airborne landing

const BOAT_SCENE_PATH: String = "res://assets/models/hydroplane-racing-boat.glb"

# Verified from screenshot 1907249.jpg: yaw=180 puts pointed bow forward (-Z) and red spoiler at rear (+Z)
const BOAT_SCALE: Vector3 = Vector3(2.65, 2.65, 2.65)
const BOAT_OFFSET: Vector3 = Vector3(0.0, 0.56, 0.0)
const BOAT_YAW_DEG: float = 180.0

static var _cached_boat_scene: PackedScene = null
static var _cached_wake_mesh_player: ArrayMesh = null
static var _cached_wake_mesh_rival: ArrayMesh = null
static var _cached_shadow_tex: GradientTexture2D = null

var hull_root: Node3D
var jet_plume_mesh: MeshInstance3D
var jet_plume_mat: StandardMaterial3D
var wake_mesh: MeshInstance3D
var wake_mat: StandardMaterial3D
var shadow_mesh: MeshInstance3D
var shadow_mat: StandardMaterial3D
var shield_mesh: MeshInstance3D
var shield_mat: StandardMaterial3D
var spray_particles: CPUParticles3D
var side_spray_l: CPUParticles3D
var side_spray_r: CPUParticles3D
var splash_burst: CPUParticles3D

var _boat_tint: Color = Color(1.0, 1.0, 1.0)
var _is_player: bool = true
var _built: bool = false

func _ready() -> void:
	if not _built:
		_build_unit()

func setup_livery(boat_tint: Color, _rider_tint: Color, is_player_unit: bool) -> void:
	_boat_tint = boat_tint
	_is_player = is_player_unit
	if _built:
		for c in get_children():
			c.queue_free()
		_built = false
	_build_unit()

func trigger_hit_recoil() -> void:
	if hull_root:
		hull_root.rotation.x = -0.18

func trigger_splash_burst() -> void:
	if splash_burst:
		splash_burst.restart()
		splash_burst.emitting = true

func _get_boat_scene() -> PackedScene:
	if _cached_boat_scene == null:
		var res: Resource = load(BOAT_SCENE_PATH)
		if res is PackedScene:
			_cached_boat_scene = res as PackedScene
	return _cached_boat_scene

static func _get_wake_mesh(is_player_unit: bool) -> ArrayMesh:
	if is_player_unit and _cached_wake_mesh_player != null:
		return _cached_wake_mesh_player
	if not is_player_unit and _cached_wake_mesh_rival != null:
		return _cached_wake_mesh_rival

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 12 if is_player_unit else 6
	var length: float = 22.0 if is_player_unit else 13.0
	var start_half: float = 1.05 if is_player_unit else 0.85
	var end_half: float = 4.9 if is_player_unit else 2.8

	for i in range(segs):
		var t0: float = float(i) / float(segs)
		var t1: float = float(i + 1) / float(segs)
		var z0: float = 1.9 + t0 * length
		var z1: float = 1.9 + t1 * length
		var w0: float = lerpf(start_half, end_half, pow(t0, 0.78))
		var w1: float = lerpf(start_half, end_half, pow(t1, 0.78))
		var a0: float = (1.0 - t0) * (1.0 - t0 * 0.35)
		var a1: float = (1.0 - t1) * (1.0 - t1 * 0.35)

		var c0: Color = Color(0.92, 0.97, 1.0, a0 * 0.56)
		var c1: Color = Color(0.92, 0.97, 1.0, a1 * 0.56)
		var p_l0: Vector3 = Vector3(-w0, 0.08, z0)
		var p_r0: Vector3 = Vector3(w0, 0.08, z0)
		var p_l1: Vector3 = Vector3(-w1, 0.08, z1)
		var p_r1: Vector3 = Vector3(w1, 0.08, z1)

		st.set_color(c0)
		st.set_uv(Vector2(0.0, t0))
		st.add_vertex(p_l0)
		st.set_color(c0)
		st.set_uv(Vector2(1.0, t0))
		st.add_vertex(p_r0)
		st.set_color(c1)
		st.set_uv(Vector2(1.0, t1))
		st.add_vertex(p_r1)

		st.set_color(c0)
		st.set_uv(Vector2(0.0, t0))
		st.add_vertex(p_l0)
		st.set_color(c1)
		st.set_uv(Vector2(1.0, t1))
		st.add_vertex(p_r1)
		st.set_color(c1)
		st.set_uv(Vector2(0.0, t1))
		st.add_vertex(p_l1)

	var mesh: ArrayMesh = st.commit()
	if is_player_unit:
		_cached_wake_mesh_player = mesh
	else:
		_cached_wake_mesh_rival = mesh
	return mesh

static func _get_shadow_texture() -> GradientTexture2D:
	if _cached_shadow_tex != null:
		return _cached_shadow_tex
	var grad: Gradient = Gradient.new()
	grad.colors = PackedColorArray([Color(0.0, 0.03, 0.08, 0.58), Color(0.0, 0.03, 0.08, 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 64
	tex.height = 64
	_cached_shadow_tex = tex
	return tex

func _apply_tint_recursive(node: Node, tint: Color, roughness_override: float = -1.0) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh:
			var surf_count: int = mi.mesh.get_surface_count()
			for s in range(surf_count):
				var orig_mat: Material = mi.get_active_material(s)
				if orig_mat is BaseMaterial3D:
					var dup: BaseMaterial3D = orig_mat.duplicate() as BaseMaterial3D
					dup.albedo_color = dup.albedo_color * tint
					if roughness_override >= 0.0:
						dup.roughness = roughness_override
					mi.set_surface_override_material(s, dup)
				else:
					var m: StandardMaterial3D = StandardMaterial3D.new()
					m.albedo_color = tint
					m.roughness = roughness_override if roughness_override >= 0.0 else 0.35
					mi.set_surface_override_material(s, m)
	for child in node.get_children():
		_apply_tint_recursive(child, tint, roughness_override)

func _build_unit() -> void:
	_built = true
	hull_root = Node3D.new()
	add_child(hull_root)

	# 1. Hydroplane Racing Boat GLB (pointed bow facing -Z, spoiler at rear +Z)
	var bs: PackedScene = _get_boat_scene()
	if bs != null:
		var b_inst: Node = bs.instantiate()
		if b_inst is Node3D:
			var b3: Node3D = b_inst as Node3D
			b3.scale = BOAT_SCALE
			b3.position = BOAT_OFFSET
			b3.rotation_degrees = Vector3(0.0, BOAT_YAW_DEG, 0.0)
			hull_root.add_child(b3)
			_apply_tint_recursive(b3, _boat_tint, 0.26)

	# 2. Realistic white water-jet plume behind stern
	jet_plume_mat = StandardMaterial3D.new()
	jet_plume_mat.albedo_color = Color(0.92, 0.96, 1.0, 0.62)
	jet_plume_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	jet_plume_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	jet_plume_mesh = MeshInstance3D.new()
	var pm: CylinderMesh = CylinderMesh.new()
	pm.top_radius = 0.04
	pm.bottom_radius = 0.28
	pm.height = 1.75
	jet_plume_mesh.mesh = pm
	jet_plume_mesh.rotation_degrees = Vector3(84, 0, 0)
	jet_plume_mesh.position = Vector3(0.0, 0.24, 2.95)
	jet_plume_mesh.material_override = jet_plume_mat
	hull_root.add_child(jet_plume_mesh)

	# 3. 3D V-Wake Ribbon Trail (vertex-color faded foam sheet)
	wake_mat = StandardMaterial3D.new()
	wake_mat.vertex_color_use_as_albedo = true
	wake_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.65 if _is_player else 0.42)
	wake_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wake_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wake_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	wake_mesh = MeshInstance3D.new()
	wake_mesh.mesh = _get_wake_mesh(_is_player)
	wake_mesh.material_override = wake_mat
	add_child(wake_mesh)

	# 4. Player-only contact shadow, spray particles, splash burst & subtle invulnerability shimmer
	if _is_player:
		shadow_mat = StandardMaterial3D.new()
		shadow_mat.albedo_texture = _get_shadow_texture()
		shadow_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.85)
		shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shadow_mesh = MeshInstance3D.new()
		var qm: PlaneMesh = PlaneMesh.new()
		qm.size = Vector2(4.2, 7.6)
		shadow_mesh.mesh = qm
		shadow_mesh.material_override = shadow_mat
		shadow_mesh.position = Vector3(0.0, 0.05, 0.0)
		add_child(shadow_mesh)

		shield_mat = StandardMaterial3D.new()
		shield_mat.albedo_color = Color(0.88, 0.94, 1.0, 0.0)
		shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shield_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shield_mesh = MeshInstance3D.new()
		var sbm: SphereMesh = SphereMesh.new()
		sbm.radius = 2.65
		shield_mesh.mesh = sbm
		shield_mesh.position = Vector3(0, 0.9, 0)
		shield_mesh.material_override = shield_mat
		add_child(shield_mesh)

		var mist_grad: Gradient = Gradient.new()
		mist_grad.colors = PackedColorArray([Color(0.95, 0.98, 1.0, 0.56), Color(0.92, 0.96, 1.0, 0.22), Color(0.92, 0.96, 1.0, 0.0)])
		mist_grad.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
		var mist_tex: GradientTexture2D = GradientTexture2D.new()
		mist_tex.gradient = mist_grad
		mist_tex.fill = GradientTexture2D.FILL_RADIAL
		mist_tex.fill_from = Vector2(0.5, 0.5)
		mist_tex.fill_to = Vector2(0.5, 0.0)
		mist_tex.width = 48
		mist_tex.height = 48

		var drop_mat: StandardMaterial3D = StandardMaterial3D.new()
		drop_mat.albedo_texture = mist_tex
		drop_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.85)
		drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		drop_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		drop_mat.billboard_keep_scale = true

		var drop_mesh: QuadMesh = QuadMesh.new()
		drop_mesh.size = Vector2(0.68, 0.68)
		drop_mesh.material = drop_mat

		spray_particles = CPUParticles3D.new()
		spray_particles.mesh = drop_mesh
		spray_particles.amount = 30
		spray_particles.lifetime = 0.48
		spray_particles.position = Vector3(0, 0.24, 2.55)
		spray_particles.direction = Vector3(0, 0.42, 1.0)
		spray_particles.spread = 22.0
		spray_particles.initial_velocity_min = 9.0
		spray_particles.initial_velocity_max = 17.5
		spray_particles.gravity = Vector3(0, -14.0, 0)
		spray_particles.scale_amount_min = 0.65
		spray_particles.scale_amount_max = 1.65
		hull_root.add_child(spray_particles)

		side_spray_l = _create_side_spray(-1.22, drop_mesh)
		side_spray_r = _create_side_spray(1.22, drop_mesh)
		hull_root.add_child(side_spray_l)
		hull_root.add_child(side_spray_r)

		splash_burst = CPUParticles3D.new()
		splash_burst.mesh = drop_mesh
		splash_burst.amount = 28
		splash_burst.lifetime = 0.62
		splash_burst.one_shot = true
		splash_burst.explosiveness = 0.90
		splash_burst.emitting = false
		splash_burst.position = Vector3(0, 0.22, 0.0)
		splash_burst.direction = Vector3(0, 1.0, 0.25)
		splash_burst.spread = 68.0
		splash_burst.initial_velocity_min = 6.5
		splash_burst.initial_velocity_max = 14.0
		splash_burst.gravity = Vector3(0, -18.0, 0)
		splash_burst.scale_amount_min = 0.85
		splash_burst.scale_amount_max = 2.2
		add_child(splash_burst)

func _create_side_spray(x_pos: float, drop_mesh: Mesh) -> CPUParticles3D:
	var p: CPUParticles3D = CPUParticles3D.new()
	p.mesh = drop_mesh
	p.amount = 14
	p.lifetime = 0.36
	p.position = Vector3(x_pos, 0.14, -0.35)
	p.direction = Vector3(signf(x_pos) * 0.92, 0.50, 0.72)
	p.spread = 20.0
	p.initial_velocity_min = 5.5
	p.initial_velocity_max = 10.0
	p.gravity = Vector3(0, -13.0, 0)
	p.scale_amount_min = 0.45
	p.scale_amount_max = 1.15
	return p

func update_visuals(steer: float, boost_active: bool, airborne: bool, stunt_spin_x: float, t: float, _dt: float, height_above_water: float = 0.0) -> void:
	if not _built:
		return

	hull_root.rotation.x = stunt_spin_x

	if jet_plume_mesh:
		var ps: float = (2.15 + sin(t * 24.0) * 0.25) if boost_active else (0.95 + sin(t * 16.0) * 0.12)
		jet_plume_mesh.scale = Vector3(1.24 if boost_active else 0.85, ps, 1.24 if boost_active else 0.85)
		jet_plume_mesh.visible = not airborne
	if jet_plume_mat:
		jet_plume_mat.albedo_color = Color(0.95, 0.98, 1.0, 0.86 if boost_active else 0.52)

	if wake_mesh and wake_mat:
		wake_mesh.visible = not airborne and height_above_water < 1.8
		wake_mesh.position.y = -height_above_water + 0.08
		var w_scale: float = (1.28 + sin(t * 14.0) * 0.05) if boost_active else (0.96 + sin(t * 9.0) * 0.03)
		wake_mesh.scale = Vector3(w_scale, 1.0, 1.18 if boost_active else 1.0)
		wake_mat.albedo_color.a = (0.78 if boost_active else 0.58) if _is_player else 0.38

	if shadow_mesh and shadow_mat:
		var h: float = maxf(0.0, height_above_water)
		shadow_mesh.position.y = -h + 0.09
		var sc: float = clampf(1.0 - h * 0.075, 0.42, 1.0)
		shadow_mesh.scale = Vector3(sc, 1.0, sc)
		shadow_mat.albedo_color.a = clampf(0.88 - h * 0.10, 0.16, 0.88)

	if spray_particles:
		spray_particles.emitting = not airborne
	if side_spray_l:
		side_spray_l.emitting = not airborne and steer > 0.12
	if side_spray_r:
		side_spray_r.emitting = not airborne and steer < -0.12

func set_shield_visible(active: bool, t: float) -> void:
	if shield_mat:
		shield_mat.albedo_color.a = (0.14 + 0.06 * sin(t * 8.0)) if active else 0.0
