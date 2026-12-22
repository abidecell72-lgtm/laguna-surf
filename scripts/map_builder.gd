extends Node3D
class_name MapBuilder

# Laguna GP — Open-Top Enclosed Aquatic Bowl Stadium (Godot 4.8 GL Compatibility)
# Features:
# - Fully walled-in multi-tier stadium bowl on BOTH sides with an OPEN SKY overhead
# - Clean stepped concrete grandstands + lower orange/amber seawall curbing + LED ribbons (no mirrored UV!)
# - Glass VIP Skybox ring + cantilevered steel edge lip (sunshade canopy, never blocking the open sky!)
# - Tall perimeter concrete arena shell rising behind upper grandstands
# - Vertical leaderboard timing pylon tower & marshal control booth
# - Checkered start/finish gantry with triple glowing red launch lights

var concrete_mat: StandardMaterial3D = StandardMaterial3D.new()
var concrete_dark_mat: StandardMaterial3D = StandardMaterial3D.new()
var concrete_trim_mat: StandardMaterial3D = StandardMaterial3D.new()
var steel_mat: StandardMaterial3D = StandardMaterial3D.new()
var steel_light_mat: StandardMaterial3D = StandardMaterial3D.new()
var crowd_mat: StandardMaterial3D = StandardMaterial3D.new()
var fender_mat: StandardMaterial3D = StandardMaterial3D.new()
var bumper_mat: StandardMaterial3D = StandardMaterial3D.new()
var foam_line_mat: StandardMaterial3D = StandardMaterial3D.new()
var stripe_orange_mat: StandardMaterial3D = StandardMaterial3D.new()
var glass_mat: StandardMaterial3D = StandardMaterial3D.new()
var skybox_glow_mat: StandardMaterial3D = StandardMaterial3D.new()
var white_mat: StandardMaterial3D = StandardMaterial3D.new()
var banner_gold_mat: StandardMaterial3D = StandardMaterial3D.new()
var banner_red_mat: StandardMaterial3D = StandardMaterial3D.new()
var checkered_mat: StandardMaterial3D = StandardMaterial3D.new()
var ribbon_led_mat: StandardMaterial3D = StandardMaterial3D.new()
var red_buoy_mat: StandardMaterial3D = StandardMaterial3D.new()
var yellow_buoy_mat: StandardMaterial3D = StandardMaterial3D.new()
var flood_glow_mat: StandardMaterial3D = StandardMaterial3D.new()
var amber_glow_mat: StandardMaterial3D = StandardMaterial3D.new()
var red_launch_mat: StandardMaterial3D = StandardMaterial3D.new()
var board_dark_mat: StandardMaterial3D = StandardMaterial3D.new()

func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is Texture2D:
			return res as Texture2D
	return null

func init_materials() -> void:
	var conc_alb: Texture2D = _load_tex("res://assets/textures/concrete_albedo.png")
	var conc_nrm: Texture2D = _load_tex("res://assets/textures/concrete_normal.png")
	var crowd_tex: Texture2D = _load_tex("res://assets/textures/crowd_stadium.png")
	var ban_gold: Texture2D = _load_tex("res://assets/textures/banner_laguna_gp.png")
	var ban_red: Texture2D = _load_tex("res://assets/textures/banner_sector.png")
	var led_tex: Texture2D = _load_tex("res://assets/textures/led_ribbon.png")
	var chk_tex: Texture2D = _load_tex("res://assets/textures/banner_checkered.png")

	concrete_mat.albedo_color = Color(0.84, 0.87, 0.90)
	if conc_alb:
		concrete_mat.albedo_texture = conc_alb
	concrete_mat.normal_enabled = false
	concrete_mat.roughness = 0.91
	concrete_mat.uv1_scale = Vector3(2.2, 1.4, 1.0)

	concrete_dark_mat.albedo_color = Color(0.38, 0.43, 0.49)
	if conc_alb:
		concrete_dark_mat.albedo_texture = conc_alb
	concrete_dark_mat.roughness = 0.94
	concrete_dark_mat.uv1_scale = Vector3(2.0, 1.8, 1.0)

	concrete_trim_mat.albedo_color = Color(0.68, 0.72, 0.76)
	concrete_trim_mat.roughness = 0.86

	steel_mat.albedo_color = Color(0.20, 0.24, 0.30)
	steel_mat.metallic = 0.72
	steel_mat.roughness = 0.36

	steel_light_mat.albedo_color = Color(0.74, 0.79, 0.84)
	steel_light_mat.metallic = 0.65
	steel_light_mat.roughness = 0.32

	crowd_mat.albedo_color = Color(1.0, 1.0, 1.0)
	if crowd_tex:
		crowd_mat.albedo_texture = crowd_tex
	crowd_mat.roughness = 0.90
	crowd_mat.uv1_scale = Vector3(4.5, 1.2, 1.0)

	fender_mat.albedo_color = Color(0.10, 0.12, 0.15)
	fender_mat.roughness = 0.82

	bumper_mat.albedo_color = Color(0.28, 0.31, 0.36)
	bumper_mat.metallic = 0.55
	bumper_mat.roughness = 0.44

	foam_line_mat.albedo_color = Color(0.84, 0.91, 0.95)
	foam_line_mat.roughness = 0.90

	stripe_orange_mat.albedo_color = Color(0.90, 0.36, 0.16)
	stripe_orange_mat.roughness = 0.42

	glass_mat.albedo_color = Color(0.18, 0.34, 0.48, 0.92)
	glass_mat.metallic = 0.80
	glass_mat.roughness = 0.14

	skybox_glow_mat.albedo_color = Color(0.98, 0.90, 0.72)
	skybox_glow_mat.emission_enabled = true
	skybox_glow_mat.emission = Color(0.98, 0.86, 0.60)
	skybox_glow_mat.emission_energy_multiplier = 0.90

	white_mat.albedo_color = Color(0.94, 0.96, 0.98)
	white_mat.roughness = 0.36

	board_dark_mat.albedo_color = Color(0.06, 0.08, 0.12)
	board_dark_mat.roughness = 0.40

	if ban_gold:
		banner_gold_mat.albedo_texture = ban_gold
	else:
		banner_gold_mat.albedo_color = Color(0.95, 0.74, 0.20)
	banner_gold_mat.roughness = 0.42

	if ban_red:
		banner_red_mat.albedo_texture = ban_red
	else:
		banner_red_mat.albedo_color = Color(0.86, 0.22, 0.18)
	banner_red_mat.roughness = 0.42

	if chk_tex:
		checkered_mat.albedo_texture = chk_tex
	else:
		checkered_mat.albedo_color = Color(0.92, 0.94, 0.96)
	checkered_mat.roughness = 0.42

	if led_tex:
		ribbon_led_mat.albedo_texture = led_tex
		ribbon_led_mat.emission_enabled = true
		ribbon_led_mat.emission_texture = led_tex
		ribbon_led_mat.emission_energy_multiplier = 1.45
	else:
		ribbon_led_mat.albedo_color = Color(0.98, 0.80, 0.26)
		ribbon_led_mat.emission_enabled = true
		ribbon_led_mat.emission = Color(0.98, 0.80, 0.26)
		ribbon_led_mat.emission_energy_multiplier = 1.15

	red_buoy_mat.albedo_color = Color(0.94, 0.24, 0.16)
	red_buoy_mat.roughness = 0.34

	yellow_buoy_mat.albedo_color = Color(0.98, 0.78, 0.18)
	yellow_buoy_mat.roughness = 0.34

	flood_glow_mat.albedo_color = Color(1.0, 0.97, 0.90)
	flood_glow_mat.emission_enabled = true
	flood_glow_mat.emission = Color(1.0, 0.94, 0.78)
	flood_glow_mat.emission_energy_multiplier = 2.6

	amber_glow_mat.albedo_color = Color(0.98, 0.74, 0.18)
	amber_glow_mat.emission_enabled = true
	amber_glow_mat.emission = Color(0.98, 0.70, 0.14)
	amber_glow_mat.emission_energy_multiplier = 1.75

	red_launch_mat.albedo_color = Color(1.0, 0.24, 0.18)
	red_launch_mat.emission_enabled = true
	red_launch_mat.emission = Color(1.0, 0.20, 0.14)
	red_launch_mat.emission_energy_multiplier = 3.0

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi

# Merge static child MeshInstance3D nodes by (material, uv, normal) to keep Android FPS high
func _collect_meshes(node: Node, acc_xform: Transform3D, buckets: Dictionary) -> void:
	for child in node.get_children():
		var cx: Transform3D = acc_xform
		if child is Node3D:
			cx = acc_xform * (child as Node3D).transform
		if child is MeshInstance3D:
			var mi: MeshInstance3D = child as MeshInstance3D
			var m: Mesh = mi.mesh
			if m != null:
				for s in range(m.get_surface_count()):
					var mat: Material = mi.material_override
					if mat == null:
						mat = m.surface_get_material(s)
					if mat == null:
						continue
					var arrays: Array = m.surface_get_arrays(s)
					var has_uv: int = 1 if (arrays.size() > Mesh.ARRAY_TEX_UV and arrays[Mesh.ARRAY_TEX_UV] != null) else 0
					var has_nrm: int = 1 if (arrays.size() > Mesh.ARRAY_NORMAL and arrays[Mesh.ARRAY_NORMAL] != null) else 0
					var key: String = "%d_%d_%d" % [mat.get_instance_id(), has_uv, has_nrm]
					if not buckets.has(key):
						buckets[key] = {"mat": mat, "items": []}
					buckets[key]["items"].append({"mesh": m, "surf": s, "xform": cx})
		_collect_meshes(child, cx, buckets)

func _batch_group(grp: Node3D) -> Node3D:
	var buckets: Dictionary = {}
	_collect_meshes(grp, Transform3D.IDENTITY, buckets)
	if buckets.is_empty():
		return _batch_group(grp)
	var batched: Node3D = Node3D.new()
	for key in buckets.keys():
		var b: Dictionary = buckets[key]
		var items: Array = b["items"]
		if items.is_empty():
			continue
		var st: SurfaceTool = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for it in items:
			st.append_from(it["mesh"], int(it["surf"]), it["xform"])
		var am: ArrayMesh = st.commit()
		if am == null:
			continue
		var out_mi: MeshInstance3D = MeshInstance3D.new()
		out_mi.mesh = am
		out_mi.material_override = b["mat"]
		out_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batched.add_child(out_mi)
	grp.queue_free()
	return batched

# Inward-facing textured quad so left & right wall text NEVER mirrors
func _add_ribbon_quad(parent: Node3D, length_z: float, height_y: float, pos: Vector3, mat: Material, face_side: float) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(length_z, height_y)
	mi.mesh = qm
	mi.position = pos
	mi.rotation_degrees = Vector3(0.0, 90.0 if face_side < 0.0 else -90.0, 0.0)
	mi.material_override = mat
	parent.add_child(mi)
	return mi

# Open-Top Enclosed Stadium Bowl Bay (fully enclosed tall sides, wide open sky overhead!)
func build_cliff_cluster(side: float, add_light_tower: bool) -> Node3D:
	var grp: Node3D = Node3D.new()
	# Prop is placed at side * 26.8 -> inner seawall aligns cleanly at x = ±19.6
	var wall_x: float = -side * 7.2

	# 1. Solid Riptide-Style Sloped Armored Seawall Bumper (NO transparent/open railing!)
	# Subtle white shoreline foam strip right at waterline
	_add_box(grp, Vector3(0.75, 0.08, 23.6), Vector3(wall_x - side * 2.45, 0.05, 0.0), foam_line_mat)
	# Heavy dark wet base impact curb
	_add_box(grp, Vector3(4.2, 1.35, 23.6), Vector3(wall_x - side * 0.25, 0.45, 0.0), fender_mat)
	# Solid angled armored steel/concrete bumper wall (leans slightly back away from water)
	_add_box(grp, Vector3(1.65, 2.25, 23.6), Vector3(wall_x - side * 1.45, 1.65, 0.0), bumper_mat, Vector3(0.0, 0.0, -side * 16.0))
	# Crisp amber & orange race stripe proud of the sloped bumper face (zero clipping!)
	_add_box(grp, Vector3(0.24, 0.28, 23.6), Vector3(wall_x - side * 2.34, 1.30, 0.0), amber_glow_mat, Vector3(0.0, 0.0, -side * 16.0))
	_add_box(grp, Vector3(0.24, 0.46, 23.6), Vector3(wall_x - side * 2.16, 2.06, 0.0), stripe_orange_mat, Vector3(0.0, 0.0, -side * 16.0))
	# Solid steel coping cap sealing the top of the bumper + solid concrete backing wall
	_add_box(grp, Vector3(4.4, 3.8, 23.6), Vector3(wall_x + side * 0.45, 2.0, 0.0), concrete_mat)
	_add_box(grp, Vector3(1.65, 0.58, 23.6), Vector3(wall_x - side * 1.32, 2.95, 0.0), steel_mat)
	# Solid lower LED ribbon fascia mounted firmly above the coping cap
	_add_box(grp, Vector3(0.45, 1.05, 23.6), Vector3(wall_x - side * 1.42, 3.72, 0.0), board_dark_mat)
	_add_ribbon_quad(grp, 22.8, 0.94, Vector3(wall_x - side * 1.68, 3.72, 0.0), ribbon_led_mat, side)

	# 2. Lower Bowl Spectator Grandstand (5 stepped concrete tiers + crowd mosaic)
	for tier in range(5):
		var tx: float = wall_x + side * (3.6 + float(tier) * 2.1)
		var ty: float = 3.6 + float(tier) * 1.75
		_add_box(grp, Vector3(2.45, 1.7, 22.6), Vector3(tx, ty, 0.0), concrete_dark_mat)
		_add_box(grp, Vector3(1.95, 1.14, 22.0), Vector3(tx - side * 0.4, ty + 1.0, 0.0), crowd_mat)

	# Vertical concrete pilaster columns breaking up the long grandstand rhythm
	for pz in [-10.8, 10.8]:
		_add_box(grp, Vector3(0.95, 25.0, 1.15), Vector3(wall_x + side * 21.0, 12.5, float(pz)), concrete_trim_mat)

	# 3. Mid-Level Glass VIP Skyboxes & Continuous Non-Mirrored LED Ribbon Board
	var box_x: float = wall_x + side * 14.0
	_add_box(grp, Vector3(4.6, 3.6, 22.6), Vector3(box_x, 13.6, 0.0), concrete_mat)
	_add_box(grp, Vector3(0.5, 2.2, 20.6), Vector3(box_x - side * 2.35, 13.7, 0.0), glass_mat)
	_add_box(grp, Vector3(0.32, 1.28, 22.6), Vector3(box_x - side * 2.25, 15.85, 0.0), board_dark_mat)
	_add_ribbon_quad(grp, 22.4, 1.18, Vector3(box_x - side * 2.45, 15.85, 0.0), ribbon_led_mat, side)
	for sz in [-6.5, 0.0, 6.5]:
		_add_box(grp, Vector3(0.35, 0.65, 3.8), Vector3(box_x - side * 2.2, 13.5, float(sz)), skybox_glow_mat)

	# 4. Upper Bowl Grandstand (4 tall tiers rising to the stadium rim!)
	for ut in range(4):
		var utx: float = wall_x + side * (14.2 + float(ut) * 2.1)
		var uty: float = 17.5 + float(ut) * 2.05
		_add_box(grp, Vector3(2.45, 1.95, 22.6), Vector3(utx, uty, 0.0), concrete_dark_mat)
		_add_box(grp, Vector3(1.9, 1.25, 22.0), Vector3(utx - side * 0.42, uty + 1.15, 0.0), crowd_mat)

	# 5. Tall Solid Outer Stadium Shell Wall (completely encloses sides; top rim open to sky!)
	_add_box(grp, Vector3(2.4, 34.0, 23.6), Vector3(wall_x + side * 22.0, 17.0, 0.0), concrete_dark_mat)
	# Crisp white/steel top rim fascia cornice wrapping the open stadium bowl edge
	_add_box(grp, Vector3(4.8, 1.2, 23.6), Vector3(wall_x + side * 20.6, 33.8, 0.0), steel_light_mat)
	_add_box(grp, Vector3(0.6, 0.55, 23.6), Vector3(wall_x + side * 18.2, 33.1, 0.0), stripe_orange_mat)

	# 6. Short Angled Cantilever Sunshade Lip (ONLY covers back upper seats — leaves the entire sky WIDE OPEN!)
	var lip_x: float = wall_x + side * 17.6
	_add_box(grp, Vector3(8.5, 0.65, 23.6), Vector3(lip_x, 32.0, 0.0), steel_mat, Vector3(0.0, 0.0, side * 10.0))
	_add_box(grp, Vector3(1.2, 0.42, 22.6), Vector3(lip_x - side * 3.8, 31.3, 0.0), steel_light_mat, Vector3(0.0, 0.0, side * 10.0))

	# 7. Tall Stadium Floodlight Masts anchored on the outer rim (pointing down into the open arena!)
	if add_light_tower:
		var mx: float = wall_x + side * 19.6
		_add_box(grp, Vector3(0.75, 8.5, 0.75), Vector3(mx, 37.6, 0.0), steel_mat)
		_add_box(grp, Vector3(1.1, 1.8, 5.2), Vector3(mx - side * 1.1, 41.6, 0.0), steel_mat, Vector3(0.0, 0.0, side * 28.0))
		_add_box(grp, Vector3(0.45, 1.35, 4.6), Vector3(mx - side * 1.55, 41.3, 0.0), flood_glow_mat, Vector3(0.0, 0.0, side * 28.0))

	return _batch_group(grp)

# VIP Floating Paddock, Marshal Watch Deck & Vertical Leaderboard Timing Tower
func build_marina_pier(side: float) -> Node3D:
	var pier: Node3D = Node3D.new()
	_add_box(pier, Vector3(5.6, 1.1, 22.4), Vector3(side * 1.8, 0.65, 0.0), concrete_mat)
	_add_box(pier, Vector3(0.75, 0.08, 23.6), Vector3(-side * 1.75, 0.05, 0.0), foam_line_mat)
	_add_box(pier, Vector3(1.15, 1.45, 23.6), Vector3(-side * 1.15, 0.65, 0.0), bumper_mat, Vector3(0.0, 0.0, -side * 14.0))
	_add_box(pier, Vector3(0.42, 0.32, 22.4), Vector3(-side * 1.12, 1.0, 0.0), amber_glow_mat)

	# Marshal Watch Booth (race control hangar)
	var booth_x: float = side * 3.1
	_add_box(pier, Vector3(3.8, 4.6, 6.8), Vector3(booth_x, 3.2, 0.0), white_mat)
	_add_box(pier, Vector3(4.0, 1.65, 5.8), Vector3(booth_x - side * 0.15, 4.1, 0.0), glass_mat)
	_add_box(pier, Vector3(4.8, 0.55, 7.8), Vector3(booth_x - side * 0.1, 5.8, 0.0), steel_mat)
	_add_box(pier, Vector3(4.9, 0.30, 7.8), Vector3(booth_x - side * 0.1, 6.2, 0.0), stripe_orange_mat)

	# Tall Vertical Leaderboard Timing Pylon Tower
	var tower_x: float = side * 1.4
	_add_box(pier, Vector3(2.4, 19.5, 2.6), Vector3(tower_x, 10.0, -7.8), board_dark_mat)
	_add_box(pier, Vector3(2.8, 0.55, 3.0), Vector3(tower_x, 19.9, -7.8), steel_light_mat)
	for row in range(8):
		var ry: float = 4.6 + float(row) * 1.75
		var strip_mat: Material = amber_glow_mat if row % 2 == 0 else flood_glow_mat
		_add_box(pier, Vector3(0.28, 0.45, 2.0), Vector3(tower_x - side * 1.25, ry, -7.8), strip_mat)
		_add_box(pier, Vector3(2.0, 0.45, 0.28), Vector3(tower_x, ry, -6.48), strip_mat)

	# Crisp inward-facing sponsor banner quads
	_add_ribbon_quad(pier, 9.5, 2.1, Vector3(-side * 0.18, 2.2, -5.5), banner_red_mat, side)
	_add_ribbon_quad(pier, 9.5, 2.1, Vector3(-side * 0.18, 2.2, 5.5), banner_gold_mat, side)

	# Stepped seating bridge + flush outer perimeter wall aligned with grandstands (x = ±41.6)
	_add_box(pier, Vector3(14.0, 11.0, 23.6), Vector3(side * 12.8, 5.5, 0.0), concrete_dark_mat)
	_add_box(pier, Vector3(3.2, 34.0, 23.6), Vector3(side * 21.0, 17.0, 0.0), concrete_dark_mat)
	_add_box(pier, Vector3(4.8, 1.2, 23.6), Vector3(side * 19.8, 33.8, 0.0), steel_light_mat)

	return _batch_group(pier)

# Clean Open-Air Track Gantry Portal with Sector Banner & Triple Red Launch Lamps
func build_sea_arch() -> Node3D:
	var arch: Node3D = Node3D.new()
	for s in [-1.0, 1.0]:
		var sx: float = float(s) * 22.8
		_add_box(arch, Vector3(1.4, 21.0, 1.4), Vector3(sx, 10.5, -1.1), steel_mat)
		_add_box(arch, Vector3(1.4, 21.0, 1.4), Vector3(sx, 10.5, 1.1), steel_mat)
		for by in [5.5, 11.5, 17.5]:
			_add_box(arch, Vector3(0.5, 0.5, 2.6), Vector3(sx, float(by), 0.0), steel_light_mat)
		var top_l: MeshInstance3D = MeshInstance3D.new()
		var sm: SphereMesh = SphereMesh.new()
		sm.radius = 0.68
		top_l.mesh = sm
		top_l.position = Vector3(sx, 21.4, 0.0)
		top_l.material_override = amber_glow_mat
		arch.add_child(top_l)

	# Clean steel cross-bridge with front-facing banner (no bulky ceiling hanging box!)
	_add_box(arch, Vector3(47.8, 3.4, 2.6), Vector3(0.0, 18.2, 0.0), steel_mat)
	var qm_b: QuadMesh = QuadMesh.new()
	qm_b.size = Vector2(40.4, 2.9)
	var mi_b: MeshInstance3D = MeshInstance3D.new()
	mi_b.mesh = qm_b
	mi_b.position = Vector3(0.0, 18.2, 1.38)
	mi_b.material_override = banner_red_mat
	arch.add_child(mi_b)

	# Triple glowing red launch lights under bridge
	for lx in [-5.0, 0.0, 5.0]:
		var lamp: MeshInstance3D = MeshInstance3D.new()
		var lm: SphereMesh = SphereMesh.new()
		lm.radius = 0.78
		lamp.mesh = lm
		lamp.position = Vector3(float(lx), 16.0, 1.1)
		lamp.material_override = red_launch_mat
		arch.add_child(lamp)

	return _batch_group(arch)

# Inflatable Championship Turn Pylon Buoys
func build_gate_buoy_pair() -> Node3D:
	var pair: Node3D = Node3D.new()
	for s in [-1.0, 1.0]:
		var side: float = float(s)
		var b: MeshInstance3D = MeshInstance3D.new()
		var cm: CylinderMesh = CylinderMesh.new()
		cm.top_radius = 0.18
		cm.bottom_radius = 0.85
		cm.height = 2.6
		cm.radial_segments = 10
		b.mesh = cm
		b.position = Vector3(side * 17.4, 0.85, 0.0)
		b.material_override = red_buoy_mat if side < 0.0 else yellow_buoy_mat
		pair.add_child(b)

		var ring: MeshInstance3D = MeshInstance3D.new()
		var rm: CylinderMesh = CylinderMesh.new()
		rm.top_radius = 0.56
		rm.bottom_radius = 0.64
		rm.height = 0.34
		ring.mesh = rm
		ring.position = Vector3(side * 17.4, 0.95, 0.0)
		ring.material_override = white_mat
		pair.add_child(ring)
	return pair

# Grand Championship Start/Finish Stadium Gantry (Checkered + Triple Red Lamps)
func build_finish_arch() -> Node3D:
	var arch: Node3D = Node3D.new()
	for px in [-22.4, 22.4]:
		_add_box(arch, Vector3(2.2, 22.0, 2.2), Vector3(float(px), 11.0, 0.0), steel_mat)
		var beacon: MeshInstance3D = MeshInstance3D.new()
		var bm: SphereMesh = SphereMesh.new()
		bm.radius = 1.15
		beacon.mesh = bm
		beacon.position = Vector3(float(px), 22.6, 0.0)
		beacon.material_override = red_launch_mat
		arch.add_child(beacon)

	_add_box(arch, Vector3(47.0, 4.4, 2.4), Vector3(0.0, 16.0, 0.0), steel_mat)
	var qm_f: QuadMesh = QuadMesh.new()
	qm_f.size = Vector2(42.0, 3.8)
	var mi_f: MeshInstance3D = MeshInstance3D.new()
	mi_f.mesh = qm_f
	mi_f.position = Vector3(0.0, 16.0, 1.28)
	mi_f.material_override = checkered_mat
	arch.add_child(mi_f)
	_add_box(arch, Vector3(42.0, 0.55, 2.7), Vector3(0.0, 13.6, 0.0), flood_glow_mat)

	for lx in [-5.2, 0.0, 5.2]:
		var lamp: MeshInstance3D = MeshInstance3D.new()
		var lm: SphereMesh = SphereMesh.new()
		lm.radius = 1.05
		lamp.mesh = lm
		lamp.position = Vector3(float(lx), 12.6, 1.25)
		lamp.material_override = red_launch_mat
		arch.add_child(lamp)

	var batched_arch: Node3D = _batch_group(arch)
	batched_arch.visible = false
	return batched_arch

# Subtle gulls/camera drones circling high in the open sky above the stadium rim
func build_seagull_flock() -> Node3D:
	var flock: Node3D = Node3D.new()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.92, 0.95, 0.98)
	var m: BoxMesh = BoxMesh.new()
	m.size = Vector3(1.1, 0.16, 0.42)
	for i in range(4):
		var d: Node3D = Node3D.new()
		var l: MeshInstance3D = MeshInstance3D.new()
		l.mesh = m
		l.position = Vector3(-0.5, 0.0, 0.0)
		l.material_override = mat
		d.add_child(l)
		var r: MeshInstance3D = MeshInstance3D.new()
		r.mesh = m
		r.position = Vector3(0.5, 0.0, 0.0)
		r.material_override = mat
		d.add_child(r)
		d.position = Vector3((float(i) - 1.5) * 4.8, 35.0 + float(i % 2) * 3.0, -float(i) * 3.2)
		flock.add_child(d)
	return flock
