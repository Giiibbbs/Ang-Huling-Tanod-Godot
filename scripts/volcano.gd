class_name Volcano
extends Node3D
## The volcano in the north: awake but calm. A lava lake glows deep in the crater, smoke rises from the top,
## and embers float up. On Day 5 it rumbles; on Night 5 it erupts: lava pours over the rim down the old gullies
## (worked out in height_field.gd), glowing rocks rain down on the slopes, and by the next morning the streams
## have cooled into black rock.
## The shape itself is made in height_field.gd; this adds the lava, rocks, light and smoke.
## Smoke and ember pictures: Kenney "Particle Pack" (CC0).

var hf: HeightField
var _light := OmniLight3D.new()
var _time := 0.0
var _lava_mat := ShaderMaterial.new()
var _smoke_main: GPUParticles3D

# ---- the eruption
const BOMB_TIME := 90.0          # seconds of the night when rocks fly
var game                         # main.gd
var rumbling := false            # Day 5: the ground shakes now and then
var erupting := false
var erupted := false             # it has happened (the streams stay, hot or cooled)
var cooled := false
var _t := 0.0                    # seconds since the eruption started
var _rumble_in := 8.0
var _fronts: Array[float] = []
var _passed: Array[int] = []     # per stream: how many of its points the lava has passed
var _flow_mats: Array[ShaderMaterial] = []
var _flow_lights: Array = []     # per stream: [[light, distance down the stream], ...]
var _column: GPUParticles3D
var _fountain: GPUParticles3D
var _bomb_in := 3.0
var _bombs: Array = []           # rocks in the air: {"node", "from", "to", "t", "time", "ring"}
var _leftovers: Array[Node3D] = []   # scorch marks and rocks left by this eruption (removed on a retry)
var _check_in := 0.0

func _ready() -> void:
	_lava_mat.shader = load("res://shaders/lava.gdshader")
	var c := HeightField.VOLCANO
	var top := Vector3(c.x, HeightField.LAVA_LEVEL, c.y)

	# the lava lake in the crater: a flat disc
	var lake := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = HeightField.RIM_RADIUS * 0.82
	disc.bottom_radius = HeightField.RIM_RADIUS * 0.82
	disc.height = 0.05
	disc.radial_segments = 24
	lake.mesh = disc
	var lake_mat: ShaderMaterial = _lava_mat.duplicate()
	lake_mat.set_shader_parameter("flow_speed", 0.04)
	lake.material_override = lake_mat
	lake.position = top
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lake)

	# the crater's glow, lighting the rim and the smoke from below
	_light.light_color = Color("#ff7a2a")
	_light.omni_range = 14.0
	_light.position = top + Vector3(0, 2.0, 0)
	add_child(_light)
	_smoke_main = _smoke(top + Vector3(0, 1.0, 0))
	add_child(_smoke_main)
	add_child(_embers(top + Vector3(0, 0.5, 0), 2.2, 24))
	_rocks()
	_build_streams()
	# the eruption's ash column and lava fountain (off until Night 5)
	_column = _smoke(top + Vector3(0, 3.0, 0))
	_column.amount = 40
	_column.lifetime = 8.0
	_column.preprocess = 0.0
	(_column.draw_pass_1 as QuadMesh).size = Vector2(7.0, 7.0)
	var cm := _column.process_material as ParticleProcessMaterial
	cm.initial_velocity_min = 4.0
	cm.initial_velocity_max = 7.0
	cm.color_ramp = Fx._ramp([Color(0.12, 0.1, 0.1, 0.0), Color(0.16, 0.13, 0.12, 0.85), Color(0.3, 0.28, 0.27, 0.6), Color(0.45, 0.44, 0.43, 0.0)])
	_column.emitting = false
	add_child(_column)
	_fountain = _embers(top + Vector3(0, 0.5, 0), 1.6, 160)
	_fountain.preprocess = 0.0
	var fm := _fountain.process_material as ParticleProcessMaterial
	fm.initial_velocity_min = 6.0
	fm.initial_velocity_max = 13.0
	fm.gravity = Vector3(0, -9.0, 0)
	fm.spread = 30.0
	(_fountain.draw_pass_1 as QuadMesh).size = Vector2(0.3, 0.3)
	_fountain.emitting = false
	add_child(_fountain)

## Slow grey smoke rising from the crater and drifting with the wind.
func _smoke(at: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 22
	p.lifetime = 10.0
	p.preprocess = 10.0
	p.position = at
	p.visibility_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 30, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 1.5
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(0.25, 0.1, 0.15)     # a light wind
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.scale_min = 0.8
	pm.scale_max = 1.3
	pm.scale_curve = Fx._shrink_curve(0.5, 2.6)
	pm.color_ramp = Fx._ramp([Color(0.45, 0.42, 0.4, 0.0), Color(0.5, 0.47, 0.45, 0.45), Color(0.6, 0.58, 0.56, 0.3), Color(0.7, 0.7, 0.7, 0.0)])
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(4.0, 4.0)
	var m := Fx._particle_material(0.0, false, Fx.tex("smoke_04"))
	quad.material = m
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p

## Little glowing sparks floating up.
func _embers(at: Vector3, radius: float, amount: int) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 2.5
	p.preprocess = 2.5
	p.position = at
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 25.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 2.5
	pm.gravity = Vector3(0.2, -0.4, 0.0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	pm.scale_curve = Fx._shrink_curve(1.0, 0.0)
	pm.color_ramp = Fx._ramp([Color(1.0, 0.85, 0.4, 1.0), Color(1.0, 0.45, 0.1, 1.0), Color(1.0, 0.3, 0.05, 0.0)])
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.12, 0.12)
	quad.material = Fx._particle_material(4.0, true, Fx.dot())
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p

## Jagged dark rocks standing out of the volcano's slopes.
func _rocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var dark := MeshKit.mat("#35312e")
	var dark2 := MeshKit.mat("#45403b")
	var placed := 0
	var tries := 0
	while placed < 20 and tries < 600:
		tries += 1
		var a := rng.randf() * TAU
		var d := rng.randf_range(HeightField.RIM_RADIUS + 0.6, 14.0)
		var x := HeightField.VOLCANO.x + cos(a) * d
		var z := HeightField.VOLCANO.y + sin(a) * d
		var h := hf.at(x, z)
		if h < 5.0 or hf.near_lava(x, z):
			continue
		var big := d < HeightField.RIM_RADIUS + 2.5    # bigger crags around the rim
		var r := rng.randf_range(0.5, 0.9) * (1.4 if big else 1.0)
		var rock := MeshKit.rock(self, r, dark if placed % 2 else dark2, Vector3(x, h - 0.3, z))
		rock.scale = Vector3(rng.randf_range(0.7, 1.0), rng.randf_range(2.2, 3.4), rng.randf_range(0.7, 1.0))   # tall, jagged
		rock.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))
		placed += 1

func _process(delta: float) -> void:
	_time += delta
	var flicker := 0.85 + sin(_time * 3.1) * 0.08 + sin(_time * 7.3) * 0.05
	_light.light_energy = (9.0 if erupting else 3.0) * flicker
	_light.omni_range = 26.0 if erupting else 14.0
	if rumbling and game and game.phase == game.Phase.DAY:
		_rumble_in -= delta
		if _rumble_in <= 0.0:
			_rumble_in = randf_range(22.0, 40.0)
			_tremor(0.45)
	if erupting:
		_erupt_step(delta)

## Is a spot lit by the lava glow? (Enemies close to the lava can be seen at night.)
func lights(x: float, z: float) -> bool:
	if Vector2(x, z).distance_to(HeightField.VOLCANO) < HeightField.RIM_RADIUS + 4.0:
		return true
	if erupting:
		for o in [Vector2.ZERO, Vector2(2.5, 0), Vector2(-2.5, 0), Vector2(0, 2.5), Vector2(0, -2.5)]:
			if hf.is_lava(x + o.x, z + o.y):
				return true
	return false

## The ground shakes and the volcano puffs (Day 5's warnings).
func _tremor(power: float) -> void:
	game.rig.shake(power)
	var puff := _smoke(Vector3(HeightField.VOLCANO.x, HeightField.LAVA_LEVEL + 1.0, HeightField.VOLCANO.y))
	puff.amount = 12
	puff.preprocess = 0.0
	puff.one_shot = true
	puff.explosiveness = 0.8
	puff.finished.connect(puff.queue_free)
	add_child(puff)

# ---------------------------------------------------------------- the lava streams

## One ribbon of lava for each stream, laid over the ground. Hidden until the eruption (the shader shows it
## only up to the lava's front).
func _build_streams() -> void:
	for f in hf.flows.size():
		var fl: Dictionary = hf.flows[f]
		var pts: PackedVector2Array = fl.points
		var widths: PackedFloat32Array = fl.widths
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		const ACROSS := [-1.0, -0.5, 0.0, 0.5, 1.0]
		var rows := []
		for k in pts.size():
			var ahead := pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]
			var side := Vector2(-ahead.y, ahead.x).normalized()
			var row := []
			for o in ACROSS:
				var q: Vector2 = pts[k] + side * widths[k] * o
				var y := maxf(hf.at(q.x, q.y), 0.12) + 0.08 + 0.12 * (1.0 - absf(o))
				row.append(Vector3(q.x, y, q.y))
			rows.append(row)
		for k in pts.size() - 1:
			for c in ACROSS.size() - 1:
				var quad := [[k, c], [k, c + 1], [k + 1, c + 1], [k, c], [k + 1, c + 1], [k + 1, c]]
				for v in quad:
					st.set_uv(Vector2(float(v[1]) / (ACROSS.size() - 1), v[0] * HeightField.FLOW_STEP / 1.4))
					st.set_uv2(Vector2(v[0] * HeightField.FLOW_STEP, 0.0))
					st.add_vertex(rows[v[0]][v[1]])
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m: ShaderMaterial = _lava_mat.duplicate()
		m.set_shader_parameter("front", -1.0)
		m.set_shader_parameter("flow_speed", 0.35)
		m.set_shader_parameter("crust_amount", 0.42)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_flow_mats.append(m)
		_fronts.append(-1.0)
		_passed.append(0)
		# a few lights along the stream, switched on as the lava reaches them
		var lights := []
		for frac in [0.35, 0.95]:
			var k := int((pts.size() - 1) * frac)
			var l := OmniLight3D.new()
			l.light_color = Color("#ff6a20")
			l.omni_range = 9.0
			l.light_energy = 0.0
			l.position = Vector3(pts[k].x, maxf(hf.at(pts[k].x, pts[k].y), 0.12) + 1.6, pts[k].y)
			add_child(l)
			lights.append([l, k * HeightField.FLOW_STEP])
		_flow_lights.append(lights)

## Night 5: the volcano blows. Lava starts down the streams one after another.
func erupt() -> void:
	erupting = true
	erupted = true
	rumbling = false
	_t = 0.0
	_bomb_in = 2.5
	_column.emitting = true
	_fountain.emitting = true
	_smoke_main.amount_ratio = 1.0
	var top := Vector3(HeightField.VOLCANO.x, HeightField.RIM_HEIGHT, HeightField.VOLCANO.y)
	Fx.explosion(self, top)
	Fx.explosion(self, top + Vector3(1.5, 1.0, -1.0))
	game.rig.shake(1.4)
	for f in _fronts.size():
		_fronts[f] = -1.0 - f * 5.0        # each stream starts a few seconds after the last

func _erupt_step(delta: float) -> void:
	_t += delta
	for f in _fronts.size():
		var fl: Dictionary = hf.flows[f]
		var length: float = fl.length
		if _fronts[f] < length:
			var speed := lerpf(0.9, 0.28, clampf(_fronts[f] / 16.0, 0.0, 1.0)) if _fronts[f] >= 0.0 else 1.0
			_fronts[f] = minf(_fronts[f] + delta * speed, length)
			_flow_mats[f].set_shader_parameter("front", _fronts[f])
			if _fronts[f] >= 0.0:
				hf.heat_flow(f, _fronts[f])
				# the lava takes the ground: no one can cross, and anything built there burns
				var pts: PackedVector2Array = fl.points
				while _passed[f] < pts.size() and _passed[f] * HeightField.FLOW_STEP <= _fronts[f]:
					var p := pts[_passed[f]]
					var w: float = fl.widths[_passed[f]]
					game.paths.set_blocked(Vector3(p.x, 0, p.y), w, true)
					game.burn_at(Vector3(p.x, 0, p.y), w + 0.3)
					_passed[f] += 1
		for pair in _flow_lights[f]:
			var l: OmniLight3D = pair[0]
			l.light_energy = move_toward(l.light_energy, 2.4 if _fronts[f] >= pair[1] else 0.0, delta * 1.5)
	# glowing rocks thrown out of the crater (only early in the night)
	if _t < BOMB_TIME:
		_bomb_in -= delta
		if _bomb_in <= 0.0:
			_bomb_in = randf_range(1.0, 2.6)
			_throw_bomb()
	else:
		_fountain.emitting = false
	_fly_bombs(delta)
	# people caught on the lava get out of its way
	_check_in -= delta
	if _check_in <= 0.0:
		_check_in = 0.25
		game.escape_lava()

## A glowing rock flies from the crater to a random spot on the slopes (a red ring warns where it lands).
func _throw_bomb() -> void:
	var to2 := Vector2.ZERO
	for tries in 12:
		var a := randf() * TAU
		var d := randf_range(6.0, 26.0)
		to2 = HeightField.VOLCANO + Vector2(cos(a), sin(a)) * d
		if not hf.is_lava(to2.x, to2.y):
			break
	var to := Vector3(to2.x, maxf(hf.at(to2.x, to2.y), 0.12), to2.y)
	var from := Vector3(HeightField.VOLCANO.x, HeightField.RIM_HEIGHT, HeightField.VOLCANO.y)
	var rock := MeshKit.rock(self, 0.35, MeshKit.glow("#ff6a1a", 2.5), from)
	rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var trail := Fx.fire(0.5, 10)
	rock.add_child(trail)
	var ring := MeshKit.cylinder(self, 1.5, 1.5, 0.04, 20, MeshKit.glow("#ff3a10", 1.5), to + Vector3(0, 0.08, 0))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.transparency = 0.5
	_bombs.append({"node": rock, "from": from, "to": to, "t": 0.0, "time": randf_range(1.8, 2.6), "ring": ring})

func _fly_bombs(delta: float) -> void:
	for b in _bombs.duplicate():
		b.t += delta
		var k: float = clampf(b.t / b.time, 0.0, 1.0)
		var p: Vector3 = (b.from as Vector3).lerp(b.to, k)
		p.y += sin(k * PI) * 9.0
		(b.node as Node3D).position = p
		(b.node as Node3D).rotation += Vector3(3.0, 2.0, 0) * delta
		(b.ring as MeshInstance3D).transparency = 0.5 - 0.4 * k
		if k >= 1.0:
			_bombs.erase(b)
			b.node.queue_free()
			b.ring.queue_free()
			_land_bomb(b.to)

func _land_bomb(at: Vector3) -> void:
	if at.y <= 0.2:
		Fx.splash(game, at, 0.8)
		return
	Fx.explosion(game, at)
	game.bomb_hit(at)
	# a scorch mark and a smoking black rock are left behind
	var mark := MeshKit.cylinder(self, 1.1, 1.1, 0.03, 12, MeshKit.mat("#1c1816"), at + Vector3(0, 0.06, 0))
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_leftovers.append(mark)
	var rock := MeshKit.rock(self, 0.3, MeshKit.mat("#2b2624", "#ff5a10"), at + Vector3(0, 0.15, 0))
	rock.set_meta("hot", true)
	_leftovers.append(rock)

## Dawn after the eruption: the streams cool into black rock you can walk on again.
func cool() -> void:
	erupting = false
	cooled = true
	_column.emitting = false
	_fountain.emitting = false
	for b in _bombs:
		b.node.queue_free()
		b.ring.queue_free()
	_bombs.clear()
	for f in _fronts.size():
		var fl: Dictionary = hf.flows[f]
		_fronts[f] = fl.length
		_flow_mats[f].set_shader_parameter("front", fl.length)
		_flow_mats[f].set_shader_parameter("cool", 0.9)
		hf.cool_flow(f)
		for k in (fl.points as PackedVector2Array).size():
			var p: Vector2 = fl.points[k]
			game.paths.set_blocked(Vector3(p.x, 0, p.y), fl.widths[k], false)
		for pair in _flow_lights[f]:
			(pair[0] as OmniLight3D).light_energy = 0.0
	for r in _leftovers:
		if r.has_meta("hot"):
			(r as MeshInstance3D).material_override = MeshKit.mat("#2b2624")

## A day later the last glow is gone.
func cold() -> void:
	for m in _flow_mats:
		m.set_shader_parameter("cool", 1.0)

## Playing Night 5 again: put the volcano back as it was at dusk.
func reset_eruption() -> void:
	if not erupted:
		return
	for f in _fronts.size():
		var fl: Dictionary = hf.flows[f]
		hf.cool_flow(f)
		for k in mini(_passed[f], (fl.points as PackedVector2Array).size()):
			var p: Vector2 = fl.points[k]
			game.paths.set_blocked(Vector3(p.x, 0, p.y), fl.widths[k], false)
		_fronts[f] = -1.0
		_passed[f] = 0
		_flow_mats[f].set_shader_parameter("front", -1.0)
		_flow_mats[f].set_shader_parameter("cool", 0.0)
		for pair in _flow_lights[f]:
			(pair[0] as OmniLight3D).light_energy = 0.0
	for b in _bombs:
		b.node.queue_free()
		b.ring.queue_free()
	_bombs.clear()
	for n in _leftovers:
		n.queue_free()
	_leftovers.clear()
	erupting = false
	erupted = false
	cooled = false
	_column.emitting = false
	_fountain.emitting = false
