class_name PlayerBody
extends CharacterBody2D

const RUN_SPEED := 152.0
const RUN_ACCEL := 2300.0
const RUN_DECEL := 2700.0
const AIR_CONTROL := 0.78
const JUMP_HEIGHT := 66.0
const APEX_TIME := 0.32
const FALL_GRAVITY_MULT := 1.5
const MAX_FALL := 320.0
const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.15
const JUMP_CUT := 0.42
const WALL_SLIDE_MAX := 55.0
const WALL_JUMP_VX := 235.0
const WALL_LOCK_TIME := 0.16
const DASH_SPEED := 345.0
const DASH_TIME := 0.16
const DASH_END_SPEED := 200.0
const HOOK_RANGE := 150.0
const HOOK_SPEED := 430.0
const HOOK_MAX_TIME := 0.6
const ANIM_FPS := 20.0

var game: Node2D
var sprite: Sprite2D
var cam: Camera2D
var hook_line: Line2D
var hook_line2: Line2D
var hook_claw: Sprite2D

var anims := {}
var current_anim := ""
var frame_timer := 0.0

var rise_gravity := 0.0
var fall_gravity := 0.0
var jump_speed := 0.0
var facing := 1
var has_dash := true
var coyote := 0.0
var buffer := 0.0
var wall_lock := 0.0
var dash_left := 0.0
var dash_dir := Vector2.RIGHT
var trail_timer := 0.0
var was_on_floor := true
var fall_speed_memo := 0.0
var hook_target: Node2D = null
var hook_time := 0.0
var shake_time := 0.0
var turbo_time := 0.0
var sil_shader: Shader
var cam_look := Vector2.ZERO
var ray_left: RayCast2D
var ray_right: RayCast2D
var wall_coyote := 0.0
var last_wall_dir := 0.0
var carrying := 0
var carry_icon: Sprite2D
var cam_kick := Vector2.ZERO
var input_lock := 0.0
var has_djump := true
var djump_anim := 0.0
var momento := 0.0
var pe_timer := 0.0

func _ready() -> void:
	anims = {
		"idle": [load("res://assets/sprites/gari/Idle.png"), 11],
		"run": [load("res://assets/sprites/gari/Run.png"), 12],
		"jump": [load("res://assets/sprites/gari/Jump.png"), 1],
		"fall": [load("res://assets/sprites/gari/Fall.png"), 1],
		"dash": [load("res://assets/sprites/gari/Double Jump.png"), 6],
		"wall": [load("res://assets/sprites/gari/Wall Jump.png"), 5],
	}

	sprite = Sprite2D.new()
	sprite.position = Vector2(0, -2)
	add_child(sprite)
	_set_anim("idle")

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(13, 20)
	shape.shape = rect
	shape.position = Vector2(0, 2)
	add_child(shape)

	cam = Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 9.0
	add_child(cam)

	hook_line = Line2D.new()
	hook_line.width = 4.0
	hook_line.default_color = Color(0.29, 0.2, 0.09)
	hook_line.top_level = true
	hook_line.visible = false
	add_child(hook_line)
	hook_line2 = Line2D.new()
	hook_line2.width = 2.0
	hook_line2.default_color = Color(0.91, 0.64, 0.29)
	hook_line2.top_level = true
	hook_line2.visible = false
	add_child(hook_line2)
	hook_claw = Sprite2D.new()
	hook_claw.texture = load("res://assets/sprites/garra.png")
	hook_claw.top_level = true
	hook_claw.visible = false
	add_child(hook_claw)

	ray_left = RayCast2D.new()
	ray_left.target_position = Vector2(-9, 0)
	add_child(ray_left)
	ray_right = RayCast2D.new()
	ray_right.target_position = Vector2(9, 0)
	add_child(ray_right)

	carry_icon = Sprite2D.new()
	carry_icon.texture = load("res://assets/sprites/trash.png")
	carry_icon.position = Vector2(0, -22)
	carry_icon.visible = false
	add_child(carry_icon)

	rise_gravity = 2.0 * JUMP_HEIGHT / (APEX_TIME * APEX_TIME)
	fall_gravity = rise_gravity * FALL_GRAVITY_MULT
	jump_speed = -2.0 * JUMP_HEIGHT / APEX_TIME

	sil_shader = Shader.new()
	sil_shader.code = "shader_type canvas_item;\nuniform vec4 tint : source_color = vec4(1.0);\nvoid fragment() {\n\tCOLOR = vec4(tint.rgb, texture(TEXTURE, UV).a * tint.a);\n}"

func set_carry_color(c: Color) -> void:
	if c.a == 0.0:
		carry_icon.visible = false
		return
	carry_icon.visible = true
	carry_icon.self_modulate = c.lightened(0.25)
	var tw := carry_icon.create_tween().set_loops()
	tw.tween_property(carry_icon, "position:y", -25.0, 0.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(carry_icon, "position:y", -21.0, 0.4).set_trans(Tween.TRANS_SINE)

func set_camera_limits(w: int, h: int) -> void:
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = w
	cam.limit_bottom = h
	cam.reset_smoothing()

func _set_anim(anim_name: String) -> void:
	if current_anim == anim_name:
		return
	current_anim = anim_name
	sprite.texture = anims[anim_name][0]
	sprite.hframes = anims[anim_name][1]
	sprite.frame = 0
	frame_timer = 0.0

func _physics_process(delta: float) -> void:
	coyote = maxf(coyote - delta, 0.0)
	buffer = maxf(buffer - delta, 0.0)
	wall_lock = maxf(wall_lock - delta, 0.0)
	if Input.is_action_just_pressed("jump"):
		buffer = JUMP_BUFFER

	if hook_target != null:
		_hook_motion(delta)
	elif dash_left > 0.0:
		_dash_motion(delta)
	else:
		_normal_motion(delta)

	cam_look.x = lerpf(cam_look.x, facing * 24.0, 3.5 * delta)
	cam_look.y = lerpf(cam_look.y, clampf(velocity.y * 0.05, -6.0, 20.0), 2.5 * delta)
	cam_kick = cam_kick.lerp(Vector2.ZERO, 13.0 * delta)
	var shake_offset := Vector2.ZERO
	if shake_time > 0.0:
		shake_time -= delta
		shake_offset = Vector2(randf_range(-1.1, 1.1), randf_range(-0.8, 0.8))
	cam.offset = cam_look + cam_kick + shake_offset
	input_lock = maxf(input_lock - delta, 0.0)
	var zoom_target := 1.04 if turbo_time > 0.0 else 1.0
	cam.zoom = cam.zoom.lerp(Vector2.ONE * zoom_target, 4.0 * delta)

	if turbo_time > 0.0:
		turbo_time -= delta
		sprite.self_modulate = Color(1.35, 1.18, 0.75)
		_spawn_trail(delta)
	else:
		var alvo := Color.WHITE if has_dash else Color(0.72, 0.78, 0.9)
		sprite.self_modulate = sprite.self_modulate.lerp(alvo, 10.0 * delta)
		if absf(velocity.x) > 195.0:
			_spawn_trail(delta)

	_update_animation(delta)

func _normal_motion(delta: float) -> void:
	var axis := Input.get_axis("move_left", "move_right")
	if axis != 0.0:
		facing = 1 if axis > 0.0 else -1

	var top_speed := RUN_SPEED * (1.35 if turbo_time > 0.0 else 1.0)
	if carrying != 0:
		top_speed *= 0.72
	if is_on_floor() and axis != 0.0 and absf(velocity.x) >= top_speed * 0.92 and signf(velocity.x) == signf(axis):
		momento = minf(momento + delta, 1.1)
	elif is_on_floor() and (axis == 0.0 or signf(velocity.x) != signf(axis)):
		momento = 0.0
	top_speed += (momento / 1.1) * 55.0
	var accel := RUN_ACCEL if is_on_floor() else RUN_ACCEL * AIR_CONTROL
	var decel := RUN_DECEL if is_on_floor() else RUN_DECEL * AIR_CONTROL
	if wall_lock <= 0.0 and input_lock <= 0.0:
		if axis != 0.0 and absf(velocity.x) > top_speed and signf(velocity.x) == signf(axis):
			velocity.x = move_toward(velocity.x, axis * top_speed, decel * 0.25 * delta)
		elif axis != 0.0:
			velocity.x = move_toward(velocity.x, axis * top_speed, accel * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, decel * delta)

	var no_apice := absf(velocity.y) < 42.0 and Input.is_action_pressed("jump") and not is_on_floor()
	if velocity.y < 0.0:
		velocity.y += rise_gravity * (0.55 if no_apice else 1.0) * delta
		if Input.is_action_just_released("jump"):
			velocity.y *= JUMP_CUT
	else:
		velocity.y = minf(velocity.y + fall_gravity * (0.55 if no_apice else 1.0) * delta, MAX_FALL)

	var wall_dir := 0.0
	if not is_on_floor():
		if ray_right.is_colliding():
			wall_dir = -1.0
		elif ray_left.is_colliding():
			wall_dir = 1.0
	if wall_dir != 0.0:
		last_wall_dir = wall_dir
		wall_coyote = 0.1
		if velocity.y > 0.0:
			velocity.y = minf(velocity.y, WALL_SLIDE_MAX)
	else:
		wall_coyote = maxf(wall_coyote - delta, 0.0)

	if buffer > 0.0:
		if is_on_floor() or coyote > 0.0:
			_jump()
		elif wall_dir != 0.0 or wall_coyote > 0.0:
			_wall_jump()
		elif has_djump:
			_double_jump()

	if Input.is_action_just_pressed("dash"):
		if not is_on_floor() and has_dash:
			_start_dash()
		elif is_on_floor():
			game.toast("dash_ar", "o dash é AÉREO: pule antes! No chão, corra sem parar pra acumular velocidade")
	elif Input.is_action_just_pressed("hook"):
		_start_hook()

	fall_speed_memo = velocity.y
	move_and_slide()

	if is_on_floor():
		coyote = COYOTE_TIME
		has_dash = true
		has_djump = true
		if not was_on_floor and fall_speed_memo > 130.0:
			_land_effects()
		var vel_abs := absf(velocity.x)
		if vel_abs > 90.0:
			pe_timer -= delta
			if pe_timer <= 0.0:
				var intervalo := 0.24
				if vel_abs > 195.0:
					intervalo = 0.06
				elif vel_abs > 160.0:
					intervalo = 0.12
				pe_timer = intervalo
				game.spawn_pezinho(global_position + Vector2(-facing * 6.0, 10.0), facing, vel_abs)
		else:
			pe_timer = 0.0
	was_on_floor = is_on_floor()

func _jump() -> void:
	buffer = 0.0
	coyote = 0.0
	velocity.y = jump_speed
	sprite.scale = Vector2(0.82, 1.18)
	game.play_sfx("jump")

func _double_jump() -> void:
	buffer = 0.0
	has_djump = false
	velocity.y = jump_speed * 0.92
	djump_anim = 0.35
	sprite.scale = Vector2(0.8, 1.2)
	game.spawn_dash_burst(global_position + Vector2(0, 10), Vector2(0, 1), Color(1, 1, 1, 0.75))
	game.play_sfx("jump")

func _wall_jump() -> void:
	buffer = 0.0
	wall_coyote = 0.0
	velocity.y = jump_speed
	velocity.x = last_wall_dir * WALL_JUMP_VX
	facing = 1 if last_wall_dir > 0.0 else -1
	wall_lock = WALL_LOCK_TIME
	sprite.scale = Vector2(0.82, 1.18)
	cam_kick = Vector2(last_wall_dir * 4.0, -3.0)
	game.spawn_dash_burst(global_position + Vector2(-last_wall_dir * 8.0, 0), Vector2(-last_wall_dir, 0.2), Color(0.6, 0.95, 0.7, 0.8))
	game.play_sfx("jump")

func _start_dash() -> void:
	var aim := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
	if aim == Vector2.ZERO:
		aim = Vector2(facing, 0.0)
	dash_dir = aim.normalized()
	dash_left = DASH_TIME
	has_dash = false
	trail_timer = 0.0
	cam_kick = dash_dir * 3.5
	cam.zoom = Vector2(1.025, 1.025)
	game.spawn_dash_burst(global_position, -dash_dir)
	game.spawn_dash_ring(global_position, dash_dir)
	game.play_sfx("dash")

func _dash_motion(delta: float) -> void:
	dash_left -= delta
	velocity = dash_dir * DASH_SPEED
	if dash_left <= 0.0:
		velocity = dash_dir * DASH_END_SPEED
	_spawn_trail(delta)
	move_and_slide()
	if is_on_wall() and absf(dash_dir.x) > 0.5:
		var corrigiu := false
		for off in [5.0, 9.0]:
			if not test_move(global_transform.translated(Vector2(0, -off)), Vector2(dash_dir.x * 6.0, 0)):
				global_position.y -= off
				corrigiu = true
				break
		if not corrigiu:
			dash_left = 0.0
			velocity = Vector2(0, velocity.y * 0.4)
			game.spawn_dust(global_position + Vector2(facing * 8.0, 0))
	if is_on_floor():
		has_dash = true
		was_on_floor = true

func _start_hook() -> void:
	if carrying != 0:
		return
	var target: Node2D = game.find_hook_target(global_position, HOOK_RANGE)
	if target == null:
		return
	hook_target = target
	hook_time = 0.0
	hook_line.visible = true
	hook_line2.visible = true
	hook_claw.visible = true
	game.hooks_done += 1
	game.play_sfx("dash")

func _hook_motion(delta: float) -> void:
	hook_time += delta
	if not is_instance_valid(hook_target) or hook_time > HOOK_MAX_TIME:
		_end_hook()
		move_and_slide()
		return
	if Input.is_action_just_pressed("jump"):
		_end_hook()
		velocity.y = jump_speed
		game.play_sfx("jump")
		move_and_slide()
		return
	if Input.is_action_just_pressed("dash") and has_dash:
		_end_hook()
		_start_dash()
		move_and_slide()
		return
	var to_target := hook_target.global_position - global_position
	velocity = to_target.normalized() * HOOK_SPEED
	var meio := (global_position + hook_target.global_position) / 2.0
	meio += to_target.orthogonal().normalized() * sin(hook_time * 42.0) * 2.5
	var pontos := PackedVector2Array([global_position, meio, hook_target.global_position])
	hook_line.points = pontos
	hook_line2.points = pontos
	hook_claw.global_position = hook_target.global_position
	hook_claw.rotation = to_target.angle()
	_spawn_trail(delta)
	move_and_slide()
	if get_slide_collision_count() > 0:
		_end_hook()
		return
	if is_instance_valid(hook_target) and global_position.distance_to(hook_target.global_position) < 14.0:
		_end_hook()

func _end_hook() -> void:
	hook_target = null
	hook_line.visible = false
	hook_line2.visible = false
	hook_claw.visible = false
	if velocity.y < -80.0:
		velocity.y = -260.0
	velocity.x = clampf(velocity.x, -240.0, 240.0)

func start_turbo(duration: float) -> void:
	turbo_time = duration

func launch_from_cannon(launch: Vector2) -> void:
	dash_left = 0.0
	_end_hook()
	velocity = launch
	facing = 1 if launch.x >= 0.0 else -1
	has_dash = true
	wall_lock = 0.55
	shake_time = 0.2
	cam_kick = launch.normalized() * 9.0
	sprite.scale = Vector2(0.7, 1.35)
	game.spawn_dash_burst(global_position, -launch.normalized(), Color(1.0, 0.62, 0.25, 0.9))
	game.play_sfx("jump")

func boost_up() -> void:
	velocity.y = -400.0
	has_dash = true
	sprite.scale = Vector2(0.75, 1.3)
	cam_kick = Vector2(0, -5.0)
	game.spawn_dash_burst(global_position + Vector2(0, 8), Vector2(0, 1), Color(0.6, 0.88, 1.0, 0.85))
	game.play_sfx("jump")

func knockback(dir: Vector2, force := 320.0) -> void:
	dash_left = 0.0
	_end_hook()
	velocity = dir.normalized() * force + Vector2(0, -180.0)
	input_lock = 0.12
	wall_lock = 0.12
	shake_time = 0.1
	cam_kick = dir.normalized() * 6.0

func refill_dash() -> void:
	has_dash = true
	sprite.modulate = Color(1.6, 1.3, 0.7)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color.WHITE, 0.25)

func _land_effects() -> void:
	sprite.scale = Vector2(1.22, 0.78)
	shake_time = 0.06
	game.spawn_dust(global_position + Vector2(0, 11))
	game.play_sfx("land")

func _spawn_trail(delta: float) -> void:
	trail_timer -= delta
	if trail_timer > 0.0:
		return
	trail_timer = 0.04
	var ghost := Sprite2D.new()
	ghost.texture = sprite.texture
	ghost.hframes = sprite.hframes
	ghost.frame = sprite.frame
	ghost.flip_h = sprite.flip_h
	ghost.global_position = global_position + sprite.position
	ghost.z_index = -1
	var mat := ShaderMaterial.new()
	mat.shader = sil_shader
	mat.set_shader_parameter("tint", Color(1.0, 0.62, 0.2, 0.65))
	ghost.material = mat
	get_parent().add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_method(func(a: float):
		mat.set_shader_parameter("tint", Color(1.0, 0.55 + a * 0.35, 0.2 + a * 0.3, a * 0.65)),
		1.0, 0.0, 0.28)
	tw.tween_callback(ghost.queue_free)

func _update_animation(delta: float) -> void:
	sprite.flip_h = facing < 0
	sprite.scale = sprite.scale.lerp(Vector2.ONE, 12.0 * delta)
	var inclina := clampf(velocity.x * 0.00075, -0.13, 0.13)
	if not is_on_floor():
		inclina *= 0.5
	sprite.rotation = lerpf(sprite.rotation, inclina, 9.0 * delta)

	djump_anim = maxf(djump_anim - delta, 0.0)
	var axis := Input.get_axis("move_left", "move_right")
	if djump_anim > 0.0 and not is_on_floor():
		_set_anim("dash")
	elif hook_target != null or dash_left > 0.0:
		_set_anim("jump")
	elif not is_on_floor():
		if (ray_left.is_colliding() or ray_right.is_colliding()) and velocity.y > 0.0:
			_set_anim("wall")
		elif velocity.y < 0.0:
			_set_anim("jump")
		else:
			_set_anim("fall")
	elif absf(velocity.x) > 20.0:
		_set_anim("run")
	else:
		_set_anim("idle")

	frame_timer += delta
	if frame_timer >= 1.0 / ANIM_FPS:
		frame_timer -= 1.0 / ANIM_FPS
		sprite.frame = (sprite.frame + 1) % sprite.hframes
