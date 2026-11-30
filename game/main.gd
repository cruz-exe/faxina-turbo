extends Node2D

enum State { TITLE, LEVELS, PLAYING, DEAD, RESULT, CREDITS, PAUSED }

const CORES_COLETA := {
	1: Color("4a9fe0"),
	2: Color("e05a4a"),
	3: Color("3fa66a"),
	4: Color("e0b840"),
}

const TILE := Levels.TILE
const TINT_DIRTY := Color(0.86, 0.88, 0.86)

var state := State.TITLE
var level_index := 0
var ticks := 0
var cutscene := false
var deaths := 0
var session_best := {}
var colored_total := 0
var colored_done := 0
var gates: Array = []
var entulho_cells := {}
var map_grid: Array = []
var collected := 0
var total_trash := 0
var death_y := 10000.0
var last_medal := ""

var player: PlayerBody
var level_root: Node2D
var tiles_root: Node2D
var horizon: Node2D

var sky_rect: TextureRect
var sky_gradient: Gradient
var transition_rect: ColorRect
var smog: CPUParticles2D
var motes: CPUParticles2D
var bar_top: ColorRect
var bar_bottom: ColorRect
var grade_rect: ColorRect
var caption_label: Label
var skip_hint: Label
var intro_tween: Tween
var intro_truck: Node2D
var intro_spawn := Vector2.ZERO
var result_root: Control
var menu_pulse: Tween
var result_medal_icon: TextureRect
var hud_layer: CanvasLayer
var timer_label: Label
var trash_label: Label
var target_label: Label
var name_label: Label
var keycaps_live: Array = []
var painel_controles: Control
var painel_mini: Control
var mostra_controles := true
var pause_layer: CanvasLayer
var pause_buttons: Array = []
var pause_index := 0
var pause_pulse: Tween
var levels_pulse: Tween
var signs_live: Array = []
var wipe_rect: ColorRect
var wipe_busy := false
var title_layer: CanvasLayer
var result_layer: CanvasLayer
var result_title: Label
var result_time: Label
var result_medal: Label
var result_trash: Label
var result_fact: Label
var result_hint: Control
var credits_layer: CanvasLayer
var credits_scroll: VBoxContainer
var credits_tween: Tween
var credits_hint: Label
var menu_buttons: Array = []
var menu_index := 0

var sfx := {}
var rng := RandomNumberGenerator.new()

var tex_ground_top: Texture2D
var tex_ground_fill: Texture2D
var tex_trash: Texture2D
var tex_crate: Texture2D
var tex_flag: Array[Texture2D] = []
var tex_bg := {}
var tex_glow: GradientTexture2D
var font_display: FontFile
var font_body: FontFile
var font_bold: FontFile
var font_small: FontFile
var levels_layer: CanvasLayer
var level_buttons: Array = []
var levels_index := 0
var levels_box: VBoxContainer
var result_rank: Label
var result_stars: Array = []
var result_break: Array = []
var dialogue_layer: CanvasLayer
var dlg_panel: PanelContainer
var dlg_name: Label
var dlg_text: Label
var dlg_hint: Control
var dlg_lines: Array = []
var dlg_line_idx := 0
var dlg_active := false
var dlg_tween: Tween
var dlg_pitch := 1.0
var dlg_dim: ColorRect
var current_npc := {}
var npcs_talked := {}
var obj_label: Label
var pip_dash: Polygon2D
var pip_djump: Polygon2D

const VOZES := { "tonho": 0.72, "rosa": 1.28, "guarda": 1.0, "pescador": 0.85, "beto": 1.08 }
const NOMES := { "tonho": "SEU TONHO", "rosa": "DONA ROSA", "guarda": "GUARDA", "pescador": "PESCADOR", "beto": "BETO" }
var prologue_done := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_setup_sfx()
	_load_fonts()
	_load_textures()
	_build_sky()
	_build_hud()
	_build_vignette()
	_build_title()
	_build_levels_menu()
	_build_result()
	_build_death()
	_build_pause()
	_build_credits()
	_build_dialogue()
	_build_letterbox()
	_build_transition()
	_build_wipe()
	_show_state()
	if OS.get_environment("FAXINA_TEST") == "1":
		_run_selftest()

func _load_fonts() -> void:
	font_display = FontFile.new()
	font_display.load_dynamic_font("res://assets/fonts/PixelifySans.ttf")
	font_body = FontFile.new()
	font_body.load_dynamic_font("res://assets/fonts/PixelOperator.ttf")
	font_bold = FontFile.new()
	font_bold.load_dynamic_font("res://assets/fonts/PixelOperator-Bold.ttf")
	font_small = FontFile.new()
	font_small.load_dynamic_font("res://assets/fonts/PixelOperator8.ttf")
	for f: FontFile in [font_display, font_body, font_bold, font_small]:
		f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		f.hinting = TextServer.HINTING_NONE
		f.generate_mipmaps = false

func _soft_circle(size_px: int, hard: float) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, hard, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = size_px
	tex.height = size_px
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex

var terr_surf := {}
var terr_fill: Array = []
var terr_bottom: Array = []
var tex_px: ImageTexture
var tex_fosso: GradientTexture2D
var death_layer: CanvasLayer
var death_count_label: Label
var toasts_shown := {}
var toast_chip: PanelContainer
var toast_label: Label
var hook_hint: Control
var hooks_done := 0

func _load_textures() -> void:
	tex_glow = _soft_circle(48, 0.2)
	var img := Image.create(3, 3, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	tex_px = ImageTexture.create_from_image(img)
	var fg := Gradient.new()
	fg.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	fg.colors = PackedColorArray([Color(0.1, 0.08, 0.06, 0.0), Color(0.1, 0.08, 0.06, 0.45), Color(0.08, 0.06, 0.05, 0.85)])
	tex_fosso = GradientTexture2D.new()
	tex_fosso.gradient = fg
	tex_fosso.width = 16
	tex_fosso.height = 64
	tex_fosso.fill_from = Vector2(0.5, 0.0)
	tex_fosso.fill_to = Vector2(0.5, 1.0)
	terr_surf = { "green": [], "sand": [], "snow": [] }
	for i in [0, 1, 2, 3]:
		terr_surf["green"].append(load("res://assets/sprites/terr_%04d.png" % i))
		terr_surf["sand"].append(load("res://assets/sprites/terr_%04d.png" % (i + 40)))
		terr_surf["snow"].append(load("res://assets/sprites/terr_%04d.png" % (i + 80)))
		terr_fill.append(load("res://assets/sprites/terr_%04d.png" % (i + 120)))
		terr_bottom.append(load("res://assets/sprites/terr_%04d.png" % (i + 140)))
	tex_ground_top = load("res://assets/sprites/ground_top.png")
	tex_ground_fill = load("res://assets/sprites/ground_fill.png")
	tex_trash = load("res://assets/sprites/trash.png")
	tex_crate = load("res://assets/sprites/crate.png")
	tex_flag = [load("res://assets/sprites/flag_0.png"), load("res://assets/sprites/flag_1.png")]
	for i in [8, 9, 10, 11, 12, 13, 14, 15]:
		tex_bg[i] = load("res://assets/sprites/bg_%02d.png" % i)

func _setup_input() -> void:
	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("move_up", [KEY_W, KEY_UP])
	_add_action("move_down", [KEY_S, KEY_DOWN])
	_add_action("jump", [KEY_SPACE, KEY_W, KEY_UP])
	_add_action("dash", [KEY_SHIFT, KEY_X])
	_add_action("hook", [KEY_C, KEY_J])
	_add_action("restart", [KEY_R])
	_add_action("talk", [KEY_E])
	_add_action("next", [KEY_ENTER, KEY_KP_ENTER])
	_add_action("back", [KEY_ESCAPE])
	_add_action("controls", [KEY_TAB])

func _add_action(action_name: String, keys: Array) -> void:
	if InputMap.has_action(action_name):
		return
	InputMap.add_action(action_name)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action_name, ev)

func _setup_sfx() -> void:
	for sfx_name in ["jump", "land", "dash", "pickup", "finish", "death", "blip"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/sfx/%s.ogg" % sfx_name)
		p.volume_db = -6.0
		add_child(p)
		sfx[sfx_name] = p

func play_sfx(sfx_name: String) -> void:
	var p: AudioStreamPlayer = sfx.get(sfx_name)
	if p == null:
		return
	p.pitch_scale = rng.randf_range(0.95, 1.06)
	p.play()

func _physics_process(_delta: float) -> void:
	_update_keycaps()
	if painel_controles != null:
		var em_jogo := state == State.PLAYING and not cutscene and not dlg_active
		if em_jogo and Input.is_action_just_pressed("controls"):
			mostra_controles = not mostra_controles
			play_sfx("blip")
		painel_controles.visible = em_jogo and mostra_controles
		painel_mini.visible = em_jogo and not mostra_controles
	if Input.is_action_just_pressed("back") and state != State.TITLE:
		if state == State.PLAYING:
			_set_pause(true)
			return
		if state == State.PAUSED:
			_set_pause(false)
			return
		if dlg_active:
			_end_dialogue()
		cutscene = false
		state = State.TITLE
		_show_state()
		return
	match state:
		State.TITLE:
			if Input.is_action_just_pressed("move_down"):
				menu_index = (menu_index + 1) % menu_buttons.size()
				play_sfx("land")
				_update_menu()
			elif Input.is_action_just_pressed("move_up"):
				menu_index = (menu_index - 1 + menu_buttons.size()) % menu_buttons.size()
				play_sfx("land")
				_update_menu()
			elif Input.is_action_just_pressed("next") or Input.is_action_just_pressed("jump"):
				play_sfx("pickup")
				_menu_activate()
		State.LEVELS:
			if Input.is_action_just_pressed("move_down"):
				levels_index = (levels_index + 1) % level_buttons.size()
				play_sfx("land")
				_refresh_levels_menu()
			elif Input.is_action_just_pressed("move_up"):
				levels_index = (levels_index - 1 + level_buttons.size()) % level_buttons.size()
				play_sfx("land")
				_refresh_levels_menu()
			elif Input.is_action_just_pressed("next") or Input.is_action_just_pressed("jump"):
				play_sfx("pickup")
				if levels_index < Levels.LEVELS.size():
					level_index = levels_index
					_wipe_to(level_index, true)
				else:
					state = State.TITLE
					_show_state()
			elif Input.is_action_just_pressed("restart"):
				state = State.TITLE
				_show_state()
		State.PLAYING:
			if player != null and hook_hint != null and is_instance_valid(hook_hint):
				if not cutscene and not dlg_active and player.carrying == 0 and level_index > 0:
					var alvo := find_hook_target(player.global_position, 150.0)
					if alvo != null:
						hook_hint.visible = true
						hook_hint.global_position = alvo.global_position + Vector2(-8, -44)
					else:
						hook_hint.visible = false
				else:
					hook_hint.visible = false
			if player != null:
				for s: Control in signs_live:
					if is_instance_valid(s):
						var centro: Vector2 = s.global_position + s.size * 0.5
						var dist := absf(player.global_position.x - centro.x) + absf(player.global_position.y - centro.y) * 0.6
						var alvo := clampf((250.0 - dist) / 110.0, 0.0, 1.0)
						s.modulate.a = lerpf(s.modulate.a, alvo, 0.14)
			player_inv = maxf(player_inv - 1.0 / 60.0, 0.0)
			if player != null and player_inv > 0.0:
				player.visible = int(player_inv * 12.0) % 2 == 0
			elif player != null and state == State.PLAYING:
				player.visible = true
			if player != null:
				pip_dash.color = Color("f08a24") if player.has_dash else Color(0.45, 0.5, 0.58, 0.6)
				pip_djump.color = Color(0.95, 0.95, 0.95) if player.has_djump else Color(0.45, 0.5, 0.58, 0.6)
			if player != null and not cutscene and not dlg_active:
				for t in get_tree().get_nodes_in_group("trash"):
					if is_instance_valid(t) and not t.has_meta("cd") and t.global_position.distance_to(player.global_position) < 34.0:
						t.global_position = t.global_position.move_toward(player.global_position, 150.0 / 60.0)
			if dlg_active:
				if Input.is_action_just_pressed("next") or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("talk"):
					_advance_dialogue()
			else:
				if not cutscene:
					ticks += 1
					timer_label.text = _fmt_time(ticks / 60.0)
				elif Input.is_action_just_pressed("next") or Input.is_action_just_pressed("jump"):
					_skip_intro()
				if not cutscene and not current_npc.is_empty() and Input.is_action_just_pressed("talk"):
					_start_dialogue(current_npc)
				elif not cutscene and player != null and player.carrying != 0 and Input.is_action_just_pressed("talk"):
					_drop_colored()
				if Input.is_action_just_pressed("restart"):
					_skip_intro()
					_wipe_to(level_index)
				elif not cutscene and player != null and player.global_position.y > death_y:
					_die()
		State.DEAD:
			if Input.is_action_just_pressed("restart") or Input.is_action_just_pressed("next") or Input.is_action_just_pressed("jump"):
				_wipe_to(level_index)
		State.RESULT:
			if Input.is_action_just_pressed("restart"):
				_wipe_to(level_index)
			elif Input.is_action_just_pressed("next"):
				if level_index + 1 < Levels.LEVELS.size():
					level_index += 1
					_wipe_to(level_index, true)
				else:
					state = State.CREDITS
					_show_state()
		State.CREDITS:
			if Input.is_action_just_pressed("next") or Input.is_action_just_pressed("restart"):
				state = State.TITLE
				_show_state()
		State.PAUSED:
			if Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("move_up"):
				pause_index = 1 - pause_index
				play_sfx("land")
				_refresh_pause()
			elif Input.is_action_just_pressed("next") or Input.is_action_just_pressed("jump"):
				play_sfx("pickup")
				if pause_index == 0:
					_set_pause(false)
				else:
					_set_pause(false)
					if dlg_active:
						_end_dialogue()
					cutscene = false
					state = State.TITLE
					_show_state()

func _fmt_time(t: float) -> String:
	return "%d:%05.2f" % [int(t / 60.0), fmod(t, 60.0)]

func build_level(i: int, with_intro := false) -> void:
	var data: Dictionary = Levels.LEVELS[i]
	if level_root != null:
		level_root.queue_free()
	level_root = Node2D.new()
	level_root.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(level_root)
	tiles_root = Node2D.new()
	level_root.add_child(tiles_root)

	ticks = 0
	collected = 0
	total_trash = 0
	colored_total = 0
	colored_done = 0
	gates = []
	entulho_cells = {}
	boss_hp_hide()
	current_npc = {}
	if dlg_active:
		dlg_active = false
		dialogue_layer.visible = false
		_cutscene_off()
	if with_intro:
		deaths = 0
	state = State.PLAYING

	var map: Array = data["map"]
	map_grid = map.duplicate()
	var rows := map.size()
	var cols := 0
	for row in map:
		cols = maxi(cols, row.length())
	var level_w := cols * TILE
	var level_h := rows * TILE
	death_y = level_h + 40.0

	var fechado: bool = String(map[0]).count("#") > cols / 2
	_build_horizon(data, level_w, level_h, fechado)
	_make_smog(level_w, level_h)
	var bx := TILE * 2.0
	while bx + TILE * 12.0 < level_w:
		var c0 := int(bx / TILE)
		var c1 := mini(int((bx + TILE * 12.0) / TILE) + 1, cols)
		var livre := true
		for rr in range(1, 5):
			if not livre:
				break
			if rr >= rows:
				continue
			for cc in range(c0, c1):
				if cc < map[rr].length() and map[rr][cc] == "#":
					livre = false
					break
		if livre:
			_make_bunting(level_root, Vector2(bx, 3.2 * TILE), Vector2(bx + TILE * 12.0, 2.5 * TILE))
		bx += TILE * 16.0

	var ground_tint: Color = data.get("ground_tint", Color.WHITE)
	var calcadao: Texture2D = null
	if data.get("ground_top", "") == "calcadao":
		calcadao = load("res://assets/sprites/calcadao.png")
	var biome := "green"
	if data.get("scenery", "") == "porto":
		biome = "snow"
	elif data.get("scenery", "") == "praia":
		biome = "sand"
	var solid_at := func(c: int, r: int) -> bool:
		if r < 0 or r >= rows:
			return true
		var row_s: String = map[r]
		if c < 0 or c >= cols:
			return true
		if c >= row_s.length():
			return false
		return row_s[c] == "#"
	var solids := StaticBody2D.new()
	level_root.add_child(solids)
	var spawn := Vector2(2 * TILE, 2 * TILE)

	for r in rows:
		var row: String = map[r]
		var run_start := -1
		for c in cols:
			var ch := row[c] if c < row.length() else "."
			var pos := Vector2(c * TILE + TILE / 2.0, r * TILE + TILE / 2.0)
			if ch == "#":
				var up: bool = solid_at.call(c, r - 1)
				var down: bool = solid_at.call(c, r + 1)
				var lf: bool = solid_at.call(c - 1, r)
				var rt: bool = solid_at.call(c + 1, r)
				var side := 2
				if not lf and not rt:
					side = 0
				elif not lf:
					side = 1
				elif not rt:
					side = 3
				var spr := Sprite2D.new()
				if not up:
					spr.texture = calcadao if calcadao != null else terr_surf[biome][side]
				else:
					spr.texture = terr_fill[2]
				spr.position = pos
				spr.self_modulate = ground_tint
				tiles_root.add_child(spr)
				if not down and not solid_at.call(c, r + 2) and (side == 0 or side == 1 or side == 3):
					var base_r := r + 2
					while base_r < rows and not solid_at.call(c, base_r):
						base_r += 1
					if base_r < rows and base_r - r <= 9:
						var pole := Line2D.new()
						pole.width = 3.0
						pole.default_color = Color(0.42, 0.29, 0.16)
						pole.points = PackedVector2Array([
							Vector2(pos.x, r * TILE + TILE),
							Vector2(pos.x, base_r * TILE),
						])
						pole.z_index = -1
						tiles_root.add_child(pole)
				if run_start < 0:
					run_start = c
			else:
				if run_start >= 0:
					_add_solid_rect(solids, run_start, c, r)
					run_start = -1
				match ch:
					"T":
						_make_trash(pos)
					"G":
						_make_trash(pos, true)
					"M":
						_make_cacamba(pos)
					"J":
						_make_geyser(pos)
					"F":
						_make_flag(pos)
					"P":
						spawn = pos
					"o":
						_prop_fisico(pos, tex_crate, Vector2.ZERO)
					"i":
						_prop(pos, "res://assets/sprites/prop_poste.png", Vector2(0, -30))
					"c":
						_prop_fisico(pos, load("res://assets/sprites/prop_cone.png"), Vector2(0, -1))
					"b":
						_prop(pos, "res://assets/sprites/prop_lixeira.png", Vector2(0, -4))
					"l":
						_make_pilha(pos)
					"E":
						_make_entulho(pos, c, r)
					"1", "2", "3", "4":
						_make_colored(pos, int(ch))
					"5", "6", "7", "8":
						_make_bin(pos, int(ch) - 4)
					"D":
						_make_gate(pos)
					"V":
						_make_tapume(pos)
					"t":
						_make_mola(pos)
					"k":
						_make_cristal(pos)
					"q":
						_make_crumble(pos)
					"B":
						_make_boss(pos)
		if run_start >= 0:
			_add_solid_rect(solids, run_start, cols, r)

	signs_live.clear()
	for sign_data in data.get("signs", []):
		var sign := _rich_hint(sign_data["t"], Color(1, 1, 1, 0.95), 4)
		sign.position = Vector2(sign_data["c"] * TILE, sign_data["r"] * TILE)
		sign.modulate.a = 0.0
		tiles_root.add_child(sign)
		signs_live.append(sign)

	for npc_data in data.get("npcs", []):
		_make_npc(npc_data)

	var surf_row := func(cc: int) -> int:
		var r := 0
		while r < rows and not solid_at.call(cc, r):
			r += 1
		return r
	var fosso_ini := -1
	for c in cols + 1:
		var aberto: bool = c < cols and not solid_at.call(c, rows - 1) and not solid_at.call(c, rows - 2) and not solid_at.call(c, rows - 3)
		if aberto and fosso_ini < 0:
			fosso_ini = c
		elif not aberto and fosso_ini >= 0:
			var topo: int = mini(surf_row.call(fosso_ini - 1), surf_row.call(c))
			topo = clampi(topo, 2, rows - 3)
			var span_w := (c - fosso_ini) * TILE
			var span_h := (rows - topo) * TILE - 8
			var sombra := Sprite2D.new()
			sombra.texture = tex_fosso
			sombra.centered = false
			sombra.position = Vector2(fosso_ini * TILE, topo * TILE + 8)
			sombra.scale = Vector2(span_w / 16.0, span_h / 64.0)
			sombra.z_index = -1
			tiles_root.add_child(sombra)
			for cc in range(fosso_ini, c):
				var base := Sprite2D.new()
				base.texture = terr_fill[2]
				base.position = Vector2(cc * TILE + TILE / 2.0, (rows - 1) * TILE + TILE / 2.0)
				base.self_modulate = Color(0.5, 0.42, 0.35)
				tiles_root.add_child(base)
				_make_espinho(Vector2(cc * TILE + TILE / 2.0, (rows - 2) * TILE + TILE / 2.0))
			fosso_ini = -1

	for car_cfg in data.get("cars", []):
		_make_car_spawner(car_cfg, level_w)

	if data.get("scenery", "") == "praia":
		var cpalm := 6
		while cpalm < cols:
			var sr: int = surf_row.call(cpalm)
			if sr >= 8 and sr < rows - 2:
				var palm := Sprite2D.new()
				palm.texture = load("res://assets/sprites/palmeira.png")
				palm.position = Vector2(cpalm * TILE + 9, sr * TILE - 44)
				palm.z_index = -1
				palm.self_modulate = Color(0.92, 0.96, 0.9)
				tiles_root.add_child(palm)
			cpalm += 14

	player = PlayerBody.new()
	player.game = self
	hook_hint = _keycap("C")
	hook_hint.visible = false
	hook_hint.z_index = 5
	level_root.add_child(hook_hint)
	var hh := hook_hint.create_tween().set_loops()
	hh.tween_property(hook_hint, "modulate:a", 0.65, 0.4).set_trans(Tween.TRANS_SINE)
	hh.tween_property(hook_hint, "modulate:a", 1.0, 0.4).set_trans(Tween.TRANS_SINE)

	player.global_position = spawn
	level_root.add_child(player)
	player.set_camera_limits(level_w, level_h)
	if boss != null and is_instance_valid(boss):
		boss.jogador = player
		boss.arena_w = level_w
		boss.iniciar()

	_update_tint(data)
	name_label.text = data["name"]
	target_label.text = "OURO %s" % _fmt_time(data["gold"])
	trash_label.text = "LIXO 0/%d" % total_trash
	timer_label.text = _fmt_time(0.0)
	_show_state()
	_flash_transition(Color(0.03, 0.05, 0.08), 1.0, 0.3)
	if with_intro:
		_play_intro(spawn, data.get("intro", ""))

func _play_intro(spawn: Vector2, caption: String) -> void:
	cutscene = true
	intro_spawn = spawn
	player.visible = false
	player.set_physics_process(false)
	_cutscene_on(caption)
	player.cam.offset = Vector2(-70, 0)
	player.cam.zoom = Vector2(1.15, 1.15)

	intro_truck = Node2D.new()
	var body := Sprite2D.new()
	body.texture = load("res://assets/sprites/truck.png")
	body.scale = Vector2(1.6, 1.6)
	intro_truck.add_child(body)
	var sack := Sprite2D.new()
	sack.texture = tex_trash
	sack.position = Vector2(-8, -22)
	intro_truck.add_child(sack)
	var carona := Sprite2D.new()
	carona.texture = load("res://assets/sprites/npc_guarda_0.png")
	carona.position = Vector2(-20, -26)
	intro_truck.add_child(carona)
	var fumaca := CPUParticles2D.new()
	fumaca.amount = 22
	fumaca.lifetime = 0.55
	fumaca.texture = load("res://assets/particles/smoke.png")
	fumaca.direction = Vector2(-1, -0.2)
	fumaca.spread = 24.0
	fumaca.initial_velocity_min = 30.0
	fumaca.initial_velocity_max = 70.0
	fumaca.gravity = Vector2(0, -18)
	fumaca.scale_amount_min = 0.03
	fumaca.scale_amount_max = 0.07
	fumaca.color = Color(0.85, 0.83, 0.78, 0.6)
	fumaca.position = Vector2(-36, 14)
	fumaca.emitting = true
	intro_truck.add_child(fumaca)
	intro_truck.position = spawn + Vector2(-360, -9)
	level_root.add_child(intro_truck)
	var wob := body.create_tween().set_loops()
	wob.tween_property(body, "position:y", -1.5, 0.09).set_trans(Tween.TRANS_SINE)
	wob.tween_property(body, "position:y", 1.0, 0.09).set_trans(Tween.TRANS_SINE)

	intro_tween = create_tween()
	intro_tween.tween_interval(1.0)
	intro_tween.tween_property(intro_truck, "position:x", spawn.x + 30.0, 2.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	intro_tween.parallel().tween_property(player.cam, "offset:x", 12.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	intro_tween.tween_callback(func():
		fumaca.emitting = false
		spawn_dust(intro_truck.position + Vector2(-24, 14))
		play_sfx("land")
		var freio := intro_truck.create_tween()
		freio.tween_property(intro_truck, "rotation", 0.07, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		freio.tween_property(intro_truck, "rotation", -0.015, 0.14)
		freio.tween_property(intro_truck, "rotation", 0.0, 0.12))
	intro_tween.tween_interval(0.8)
	intro_tween.tween_callback(_intro_hop)
	intro_tween.tween_interval(1.1)
	intro_tween.tween_callback(func():
		fumaca.emitting = true
		var arranca := intro_truck.create_tween()
		arranca.tween_property(intro_truck, "rotation", -0.06, 0.18).set_trans(Tween.TRANS_QUAD)
		arranca.tween_property(intro_truck, "rotation", 0.0, 0.35))
	intro_tween.tween_property(intro_truck, "position:x", spawn.x + 660.0, 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	intro_tween.tween_callback(func():
		if intro_truck != null and is_instance_valid(intro_truck):
			intro_truck.queue_free()
		intro_truck = null)

func _intro_hop() -> void:
	if player == null or intro_truck == null:
		return
	player.visible = true
	player.global_position = intro_truck.position + Vector2(4, -30)
	var hx := create_tween()
	hx.tween_property(player, "global_position:x", intro_spawn.x, 0.5).set_trans(Tween.TRANS_LINEAR)
	var hy := create_tween()
	hy.tween_property(player, "global_position:y", intro_truck.position.y - 52.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hy.tween_property(player, "global_position:y", intro_spawn.y, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	hy.tween_callback(func():
		spawn_dust(intro_spawn + Vector2(0, 8))
		play_sfx("land")
		player.sprite.scale = Vector2(1.25, 0.75)
		_give_control())

func _give_control() -> void:
	if player != null:
		player.cam_look = player.cam.offset
		player.set_physics_process(true)
	cutscene = false
	_cutscene_off()
	_show_objective()
	if level_index == 0 and not prologue_done:
		prologue_done = true
		if not current_npc.is_empty():
			npcs_talked["%d_%d" % [level_index, int(current_npc["c"])]] = true
		var ztw := create_tween()
		ztw.tween_property(player.cam, "zoom", Vector2(1.45, 1.45), 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_start_dialogue({
			"spr": "beto",
			"lines": [
				"Meu nome é Beto. Desde moleque eu via meu tio limpar essa cidade sozinho.",
				"Hoje a vassoura é minha. E Vila Maré vai voltar a brilhar.",
				"Lixo pra mim não é problema... é combustível!",
			],
		})
		return
	if not current_npc.is_empty():
		var chave := "%d_%d" % [level_index, int(current_npc["c"])]
		if not npcs_talked.has(chave):
			npcs_talked[chave] = true
			_start_dialogue(current_npc)

func _show_objective() -> void:
	if obj_label == null:
		return
	if colored_total > 0:
		obj_label.text = "RECICLE NA ORDEM DOS NÚMEROS\nNA LIXEIRA DA COR CERTA. ISSO ABRE O PORTÃO!"
	else:
		obj_label.text = "LIMPE O BAIRRO: COLETE O LIXO\nE CHEGUE À BANDEIRA!"
	obj_label.visible = true
	obj_label.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(obj_label, "modulate:a", 1.0, 0.3)
	tw.tween_interval(2.4)
	tw.tween_property(obj_label, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func(): obj_label.visible = false)

func _skip_intro() -> void:
	if not cutscene:
		return
	if intro_tween != null and intro_tween.is_valid():
		intro_tween.kill()
	if intro_truck != null and is_instance_valid(intro_truck):
		intro_truck.queue_free()
	intro_truck = null
	if player != null:
		player.visible = true
		player.global_position = intro_spawn
		player.cam.zoom = Vector2.ONE
		player.cam.offset = Vector2.ZERO
	_give_control()

func _add_solid_rect(solids: StaticBody2D, c_start: int, c_end: int, r: int) -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2((c_end - c_start) * TILE, TILE)
	shape.shape = rect
	shape.position = Vector2((c_start + c_end) * TILE / 2.0, r * TILE + TILE / 2.0)
	solids.add_child(shape)

func _plx(scroll: float) -> Parallax2D:
	var p := Parallax2D.new()
	p.scroll_scale = Vector2(scroll, 1.0)
	horizon.add_child(p)
	return p

func _strip(parent: Node2D, tex: Texture2D, scale: float, level_w: int, center_y: float, gap := 0.0) -> void:
	var w := tex.get_width() * scale + gap
	var strip_w := maxi(level_w, 1400)
	var x := w / 2.0
	while x < strip_w + w:
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.scale = Vector2(scale, scale)
		spr.position = Vector2(x, center_y)
		parent.add_child(spr)
		x += w

func _kenney_band(data: Dictionary, level_w: int, ground_y: float, scroll: float) -> void:
	var band := _plx(scroll)
	band.modulate = Color(0.88, 0.96, 0.94, 0.6)
	var indices: Array = data["bg"]
	var scale := 3.0
	var tile_w := int(24 * scale)
	var k := 0
	var x := tile_w / 2.0
	while x < maxi(level_w, 1400) + tile_w:
		var spr := Sprite2D.new()
		spr.texture = tex_bg[indices[k % indices.size()]]
		spr.scale = Vector2(scale, scale)
		spr.position = Vector2(x, ground_y - (24 * scale) / 2.0)
		band.add_child(spr)
		x += tile_w
		k += 1

func _build_horizon(data: Dictionary, level_w: int, level_h: int, fechado := false) -> void:
	horizon = Node2D.new()
	horizon.z_index = -5
	level_root.add_child(horizon)
	if fechado:
		return
	var ground_y := level_h - 4.0 * TILE
	var scenery: String = data.get("scenery", "")
	if scenery == "praia":
		var sea := _plx(0.32)
		_strip(sea, load("res://assets/sprites/praia_mar.png"), 1.0, level_w, ground_y - 40)
	elif scenery == "centro":
		var houses := _plx(0.22)
		_strip(houses, load("res://assets/sprites/favela_strip.png"), 0.7, level_w, ground_y - 55.0, 24.0)
		_kenney_band(data, level_w, ground_y, 0.42)
	elif scenery == "porto":
		var sea := _plx(0.3)
		var sea_tex: Texture2D = load("res://assets/sprites/praia_mar.png")
		_strip(sea, sea_tex, 1.0, level_w, ground_y - 40)
		sea.modulate = Color(0.6, 0.65, 0.75)
		var stacks := _plx(0.5)
		var crate_tex: Texture2D = load("res://assets/sprites/crate.png")
		var x := 60.0
		while x < maxi(level_w, 1400):
			var altura := 2 + (int(x / 90.0) % 3)
			for k in altura:
				var s := Sprite2D.new()
				s.texture = crate_tex
				s.scale = Vector2(2.2, 2.2)
				s.position = Vector2(x, ground_y - 20 - k * 40)
				s.self_modulate = [Color("c96a4a"), Color("4a8fc9"), Color("5aa86a")][int(x / 60.0) % 3]
				stacks.add_child(s)
			x += 130.0
	else:
		_kenney_band(data, level_w, ground_y, 0.4)
	var altas := _plx(0.12)
	var nuvem_tex := _soft_circle(64, 0.35)
	var k := 0
	var x := 120.0
	while x < maxi(level_w, 1400):
		var nuvem := Node2D.new()
		nuvem.position = Vector2(x, ground_y - 220.0 - (24.0 if k % 2 == 0 else 0.0))
		for blob in [[0.0, 0.0, 1.3], [-34.0, 6.0, 0.9], [32.0, 7.0, 0.85], [-14.0, -10.0, 0.95], [16.0, -8.0, 0.9]]:
			var s := Sprite2D.new()
			s.texture = nuvem_tex
			s.position = Vector2(blob[0], blob[1])
			s.scale = Vector2(blob[2], blob[2] * 0.62)
			s.modulate = Color(1, 1, 1, 0.34)
			nuvem.add_child(s)
		altas.add_child(nuvem)
		x += 280.0
		k += 1

func _prop(pos: Vector2, path: String, off: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.position = pos + off
	s.z_index = -1
	tiles_root.add_child(s)

func _prop_fisico(pos: Vector2, tex: Texture2D, off: Vector2) -> void:
	var node := Node2D.new()
	node.position = pos + off
	var s := Sprite2D.new()
	s.texture = tex
	node.add_child(s)
	var area := Area2D.new()
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 14.0
	shape.shape = circle
	area.add_child(shape)
	node.add_child(area)
	node.set_meta("caiu", false)
	area.body_entered.connect(func(b: Node2D):
		if b != player or state != State.PLAYING or node.get_meta("caiu"):
			return
		if player.velocity.length() < 190.0:
			return
		node.set_meta("caiu", true)
		var dir := signf(player.velocity.x)
		if dir == 0:
			dir = float(player.facing)
		spawn_dust(node.global_position)
		play_sfx("land")
		var tw := node.create_tween()
		tw.tween_property(s, "rotation", dir * 1.5, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(s, "position", Vector2(dir * 12.0, -7.0), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "position:y", 5.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): spawn_dust(node.global_position + Vector2(dir * 12.0, 5.0))))
	level_root.add_child(node)

func _make_cacamba(pos: Vector2) -> void:
	var area := Area2D.new()
	area.position = pos + Vector2(0, -3)
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/sprites/cacamba.png")
	spr.scale = Vector2(1.3, 1.3)
	spr.rotation = -0.3
	area.add_child(spr)
	var dir_tiro := Vector2(430, -500).normalized()
	var seta := Sprite2D.new()
	seta.texture = load("res://assets/sprites/seta_cacamba.png")
	seta.rotation = dir_tiro.angle() + PI / 2.0
	seta.position = Vector2(6, -40)
	area.add_child(seta)
	var tw := area.create_tween().set_loops()
	tw.tween_property(seta, "position", Vector2(6, -40) + dir_tiro * 7.0, 0.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(seta, "position", Vector2(6, -40), 0.4).set_trans(Tween.TRANS_SINE)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(26, 22)
	shape.shape = rect
	area.add_child(shape)
	area.body_entered.connect(func(body: Node2D):
		if body != player or state != State.PLAYING:
			return
		area.set_deferred("monitoring", false)
		player.launch_from_cannon(Vector2(430, -500))
		toast("cacamba", "voo de caçamba! segure a direção no ar")
		spawn_burst(area.global_position)
		var re := area.create_tween()
		re.tween_interval(0.8)
		re.tween_callback(func(): area.monitoring = true))
	level_root.add_child(area)

func _make_geyser(pos: Vector2) -> void:
	var area := Area2D.new()
	area.position = pos
	var base := Polygon2D.new()
	base.polygon = PackedVector2Array([Vector2(-8, 5), Vector2(8, 5), Vector2(8, 9), Vector2(-8, 9)])
	base.color = Color(0.32, 0.35, 0.38)
	area.add_child(base)
	var jet_g := Gradient.new()
	jet_g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	jet_g.colors = PackedColorArray([Color(0.75, 0.92, 1.0, 0.7), Color(0.65, 0.88, 1.0, 0.38), Color(0.8, 0.95, 1.0, 0.0)])
	var jet_tex := GradientTexture2D.new()
	jet_tex.gradient = jet_g
	jet_tex.width = 14
	jet_tex.height = 52
	jet_tex.fill_from = Vector2(0.5, 1.0)
	jet_tex.fill_to = Vector2(0.5, 0.0)
	var jato := Sprite2D.new()
	jato.texture = jet_tex
	jato.position = Vector2(0, -20)
	area.add_child(jato)
	var nucleo := Sprite2D.new()
	nucleo.texture = jet_tex
	nucleo.scale = Vector2(0.35, 0.94)
	nucleo.modulate = Color(1.25, 1.35, 1.45)
	nucleo.position = Vector2(0, -19)
	area.add_child(nucleo)
	var wob := area.create_tween().set_loops()
	wob.tween_property(jato, "scale:x", 1.22, 0.32).set_trans(Tween.TRANS_SINE)
	wob.tween_property(jato, "scale:x", 0.8, 0.32).set_trans(Tween.TRANS_SINE)
	var gotas := CPUParticles2D.new()
	gotas.amount = 10
	gotas.lifetime = 0.55
	gotas.texture = tex_px
	gotas.direction = Vector2.UP
	gotas.spread = 28.0
	gotas.initial_velocity_min = 60.0
	gotas.initial_velocity_max = 120.0
	gotas.gravity = Vector2(0, 420)
	gotas.scale_amount_min = 0.7
	gotas.scale_amount_max = 1.2
	gotas.color = Color(0.75, 0.92, 1.0, 0.85)
	gotas.position = Vector2(0, -44)
	area.add_child(gotas)
	var espuma := CPUParticles2D.new()
	espuma.amount = 6
	espuma.lifetime = 0.5
	espuma.texture = load("res://assets/particles/smoke.png")
	espuma.direction = Vector2.UP
	espuma.spread = 80.0
	espuma.initial_velocity_min = 10.0
	espuma.initial_velocity_max = 26.0
	espuma.gravity = Vector2.ZERO
	espuma.scale_amount_min = 0.025
	espuma.scale_amount_max = 0.045
	espuma.color = Color(0.9, 0.97, 1.0, 0.5)
	espuma.position = Vector2(0, 3)
	area.add_child(espuma)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 52)
	shape.shape = rect
	shape.position = Vector2(0, -18)
	area.add_child(shape)
	area.body_entered.connect(func(body: Node2D):
		if body == player and state == State.PLAYING:
			player.boost_up()
			toast("geiser", "o jato do bueiro te lança pro alto e renova o pulo!")
			spawn_dust(area.global_position))
	level_root.add_child(area)

func _make_pilha(pos: Vector2) -> void:
	for off in [Vector2(-6, 2), Vector2(6, 2), Vector2(0, -4)]:
		var s := Sprite2D.new()
		s.texture = tex_trash
		s.position = pos + off
		s.z_index = -1
		s.self_modulate = Color(0.85, 0.85, 0.85)
		tiles_root.add_child(s)

func _cell_free(c: int, r: int) -> bool:
	if r < 0 or r >= map_grid.size():
		return false
	var row: String = map_grid[r]
	if c < 0 or c >= row.length():
		return false
	if row[c] == "#":
		return false
	if entulho_cells.has(Vector2i(c, r)):
		return false
	return true

func _make_entulho(pos: Vector2, c: int, r: int) -> void:
	var body := StaticBody2D.new()
	body.position = pos + Vector2(TILE / 2.0, TILE / 2.0)
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/sprites/entulho.png")
	body.add_child(spr)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(32, 32)
	shape.shape = rect
	body.add_child(shape)
	var sensor := Area2D.new()
	var sshape := CollisionShape2D.new()
	var srect := RectangleShape2D.new()
	srect.size = Vector2(42, 36)
	sshape.shape = srect
	sensor.add_child(sshape)
	body.add_child(sensor)
	body.set_meta("cell", Vector2i(c, r))
	body.set_meta("busy", false)
	entulho_cells[Vector2i(c, r)] = body
	entulho_cells[Vector2i(c + 1, r)] = body
	entulho_cells[Vector2i(c, r + 1)] = body
	entulho_cells[Vector2i(c + 1, r + 1)] = body
	sensor.body_entered.connect(func(b: Node2D):
		if b == player and state == State.PLAYING:
			_try_push_entulho(body))
	level_root.add_child(body)

func _try_push_entulho(body: StaticBody2D) -> void:
	if body.get_meta("busy") or player == null:
		return
	var vx := player.velocity.x
	if absf(vx) < 200.0 or absf(player.velocity.y) > absf(vx) + 30.0:
		if player.velocity.length() >= 150.0:
			toast("entulho", "a pedra é pesada: empurre com o DASH ou correndo no pique máximo!")
		return
	var dir := 1 if vx > 0.0 else -1
	var cell: Vector2i = body.get_meta("cell")
	for k in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		entulho_cells.erase(cell + k)
	var c := cell.x
	var r := cell.y
	while _cell_free(c + (2 if dir > 0 else -1), r) and _cell_free(c + (2 if dir > 0 else -1), r + 1):
		c += dir
	var fell_out := false
	while _cell_free(c, r + 2) and _cell_free(c + 1, r + 2):
		r += 1
		if r > map_grid.size():
			fell_out = true
			break
	body.set_meta("busy", true)
	player.shake_time = 0.15
	spawn_dust(body.position)
	play_sfx("land")
	var alvo := Vector2(c * TILE + TILE, r * TILE + TILE)
	var tw := body.create_tween()
	tw.tween_property(body, "position", alvo, 0.06 * (absf(c - cell.x) + absf(r - cell.y)) + 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		spawn_dust(body.position + Vector2(0, 14))
		play_sfx("land")
		if fell_out:
			body.queue_free()
			return
		body.set_meta("cell", Vector2i(c, r))
		body.set_meta("busy", false)
		for k in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			entulho_cells[Vector2i(c, r) + k] = body)

func _drop_colored() -> void:
	var cor := player.carrying
	player.carrying = 0
	player.set_carry_color(Color.TRANSPARENT)
	_make_colored(player.global_position + Vector2(0, -4), cor, false)
	spawn_dust(player.global_position + Vector2(0, 8))
	play_sfx("land")

func _make_colored(pos: Vector2, cor: int, novo := true) -> void:
	if novo:
		total_trash += 1
		colored_total += 1
	var area := Area2D.new()
	area.position = pos
	var glow := Sprite2D.new()
	glow.texture = tex_glow
	glow.modulate = CORES_COLETA[cor]
	glow.modulate.a = 0.4
	glow.scale = Vector2(1.4, 1.4)
	glow.z_index = -1
	area.add_child(glow)
	var spr := Sprite2D.new()
	spr.texture = tex_trash
	spr.scale = Vector2(1.6, 1.6)
	spr.self_modulate = CORES_COLETA[cor].lightened(0.25)
	area.add_child(spr)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 11.0
	shape.shape = circle
	area.add_child(shape)
	area.body_entered.connect(func(b: Node2D):
		if b != player or state != State.PLAYING:
			return
		if player.carrying != 0:
			return
		player.carrying = cor
		player.set_carry_color(CORES_COLETA[cor])
		spawn_burst(area.global_position)
		play_sfx("pickup")
		toast("carregar", "carregando você fica lento e sem pegador. Leve até a lixeira da cor certa! (E solta)")
		area.queue_free())
	if not novo:
		area.monitoring = false
		var grace := area.create_tween()
		grace.tween_interval(0.55)
		grace.tween_callback(func(): area.set_deferred("monitoring", true))
	level_root.add_child(area)
	var tw := area.create_tween().set_loops()
	tw.tween_property(spr, "position:y", -3.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(spr, "position:y", 3.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _make_bin(pos: Vector2, cor: int) -> void:
	var area := Area2D.new()
	area.position = pos + Vector2(0, 1)
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/sprites/lixeira_cor.png")
	spr.scale = Vector2(1.4, 1.4)
	spr.position = Vector2(0, -3)
	spr.self_modulate = CORES_COLETA[cor]
	area.add_child(spr)
	var marca := Polygon2D.new()
	marca.polygon = PackedVector2Array([Vector2(0, -6), Vector2(5, 0), Vector2(0, 6), Vector2(-5, 0)])
	marca.color = CORES_COLETA[cor].lightened(0.25)
	marca.position = Vector2(0, -40)
	area.add_child(marca)
	var ntw := area.create_tween().set_loops()
	ntw.tween_property(marca, "position:y", -46.0, 0.5).set_trans(Tween.TRANS_SINE)
	ntw.tween_property(marca, "position:y", -40.0, 0.5).set_trans(Tween.TRANS_SINE)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(20, 22)
	shape.shape = rect
	area.add_child(shape)
	area.body_entered.connect(func(b: Node2D):
		if b != player or state != State.PLAYING:
			return
		if player.carrying == cor:
			player.carrying = 0
			player.set_carry_color(Color.TRANSPARENT)
			collected += 1
			colored_done += 1
			player.refill_dash()
			spawn_burst(area.global_position)
			_shockwave(area.global_position)
			play_sfx("finish")
			trash_label.text = "LIXO %d/%d" % [collected, total_trash]
			_update_tint(Levels.LEVELS[level_index])
			if colored_done >= colored_total:
				_open_gates()
		elif player.carrying != 0:
			play_sfx("death")
			player.shake_time = 0.1
			var aviso := _make_label("cor errada!", 16, Color(1.0, 0.6, 0.5), 4, "bold")
			aviso.position = area.global_position + Vector2(-34, -60)
			level_root.add_child(aviso)
			var atw := aviso.create_tween()
			atw.tween_property(aviso, "position:y", aviso.position.y - 16.0, 0.8)
			atw.parallel().tween_property(aviso, "modulate:a", 0.0, 0.8)
			atw.tween_callback(aviso.queue_free))
	level_root.add_child(area)

func _make_gate(pos: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = pos + Vector2(0, -TILE)
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/sprites/portao.png")
	body.add_child(spr)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 54)
	shape.shape = rect
	body.add_child(shape)
	gates.append(body)
	level_root.add_child(body)

func _make_espinho(pos: Vector2) -> void:
	var area := Area2D.new()
	area.position = pos
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/sprites/espinho.png")
	spr.position = Vector2(0, 3)
	area.add_child(spr)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 8)
	shape.shape = rect
	shape.position = Vector2(0, 4)
	area.add_child(shape)
	area.body_entered.connect(func(b: Node2D):
		if b == player and state == State.PLAYING and not cutscene and not dlg_active:
			_die())
	level_root.add_child(area)

func _make_car_spawner(cfg: Dictionary, level_w: int) -> void:
	var timer := Timer.new()
	timer.wait_time = cfg.get("every", 2.6)
	timer.autostart = true
	level_root.add_child(timer)
	timer.timeout.connect(func(): _spawn_car(cfg, level_w))
	var first := level_root.create_tween()
	first.tween_interval(cfg.get("delay", 0.6))
	first.tween_callback(func(): _spawn_car(cfg, level_w))

func _spawn_car(cfg: Dictionary, level_w: int) -> void:
	if state != State.PLAYING:
		return
	var dir: int = cfg.get("dir", 1)
	var speed: float = cfg.get("speed", 240.0)
	var y: float = cfg["r"] * TILE + TILE / 2.0 + 2.0
	var car := Area2D.new()
	car.z_index = -1
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/sprites/carro.png")
	spr.flip_h = dir < 0
	spr.self_modulate = [Color("e05a4a"), Color("4a9fe0"), Color("e8c15a"), Color("7ce8a8"), Color("d8dce0")][randi() % 5]
	car.add_child(spr)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(24, 11)
	shape.shape = rect
	car.add_child(shape)
	car.position = Vector2(-40.0 if dir > 0 else level_w + 40.0, y)
	car.body_entered.connect(func(b: Node2D):
		if b == player and state == State.PLAYING and not cutscene and not dlg_active:
			_die())
	level_root.add_child(car)
	var dist := level_w + 80.0
	var tw := car.create_tween()
	tw.tween_property(car, "position:x", (level_w + 40.0) if dir > 0 else -40.0, dist / speed)
	tw.tween_callback(car.queue_free)

func _make_crumble(pos: Vector2) -> void:
	var b := StaticBody2D.new()
	b.position = pos
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/sprites/crumble.png")
	b.add_child(spr)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 16)
	shape.shape = rect
	b.add_child(shape)
	var area := Area2D.new()
	var ashape := CollisionShape2D.new()
	var arect := RectangleShape2D.new()
	arect.size = Vector2(18, 8)
	ashape.shape = arect
	ashape.position = Vector2(0, -11)
	area.add_child(ashape)
	b.add_child(area)
	area.body_entered.connect(func(bd: Node2D):
		if bd == player and state == State.PLAYING and not b.get_meta("caindo", false):
			_crumble_quebrar(b, spr, shape))
	level_root.add_child(b)

func _crumble_quebrar(b: StaticBody2D, spr: Sprite2D, shape: CollisionShape2D) -> void:
	b.set_meta("caindo", true)
	toast("crumble", "bloco rachado! ele desmonta, não pare em cima")
	var tw := b.create_tween()
	for k in 6:
		tw.tween_property(spr, "position:x", 1.0 if k % 2 == 0 else -1.0, 0.05)
	tw.tween_callback(func():
		spr.position = Vector2.ZERO
		spr.visible = false
		shape.set_deferred("disabled", true)
		spawn_dust(b.global_position)
		play_sfx("land"))
	tw.tween_interval(2.2)
	tw.tween_callback(_crumble_voltar.bind(b, spr, shape))

func _crumble_voltar(b: StaticBody2D, spr: Sprite2D, shape: CollisionShape2D) -> void:
	if not is_instance_valid(b):
		return
	if player != null and is_instance_valid(player) and player.global_position.distance_to(b.global_position) < 26.0:
		var tw := b.create_tween()
		tw.tween_interval(0.4)
		tw.tween_callback(_crumble_voltar.bind(b, spr, shape))
		return
	spr.visible = true
	spr.scale = Vector2(0.4, 0.4)
	spr.modulate.a = 0.0
	shape.set_deferred("disabled", false)
	b.set_meta("caindo", false)
	var tw2 := b.create_tween()
	tw2.set_parallel(true)
	tw2.tween_property(spr, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw2.tween_property(spr, "modulate:a", 1.0, 0.18)

func _make_mola(pos: Vector2) -> void:
	var area := Area2D.new()
	area.position = pos + Vector2(0, 1)
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/sprites/mola_0.png")
	area.add_child(spr)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 12)
	shape.shape = rect
	shape.position = Vector2(0, 2)
	area.add_child(shape)
	area.body_entered.connect(func(b: Node2D):
		if b != player or state != State.PLAYING:
			return
		if player.velocity.y < -50.0:
			return
		player.velocity.y = -465.0
		player.has_dash = true
		player.sprite.scale = Vector2(0.7, 1.35)
		player.cam_kick = Vector2(0, -6.0)
		toast("mola", "trampolim! ele também recarrega o dash")
		spr.texture = load("res://assets/sprites/mola_1.png")
		spawn_dash_burst(area.global_position, Vector2(0, 1), Color(0.95, 0.6, 0.5, 0.85))
		play_sfx("jump")
		var tw := area.create_tween()
		tw.tween_interval(0.18)
		tw.tween_callback(func(): spr.texture = load("res://assets/sprites/mola_0.png")))
	level_root.add_child(area)

func _make_cristal(pos: Vector2) -> void:
	var area := Area2D.new()
	area.position = pos
	area.add_to_group("trash")
	area.set_meta("cd", false)
	var aditivo := CanvasItemMaterial.new()
	aditivo.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var halo := Sprite2D.new()
	halo.texture = tex_glow
	halo.material = aditivo
	halo.scale = Vector2(1.7, 1.7)
	halo.modulate = Color(0.2, 0.95, 0.5, 0.5)
	halo.z_index = -1
	area.add_child(halo)
	var contorno := Polygon2D.new()
	contorno.polygon = PackedVector2Array([Vector2(0, -13), Vector2(9, 0), Vector2(0, 13), Vector2(-9, 0)])
	contorno.color = Color("0b4d30")
	area.add_child(contorno)
	var gema := Polygon2D.new()
	gema.polygon = PackedVector2Array([Vector2(0, -10), Vector2(7, 0), Vector2(0, 10), Vector2(-7, 0)])
	gema.color = Color("2ee88a")
	area.add_child(gema)
	var brilho := Polygon2D.new()
	brilho.polygon = PackedVector2Array([Vector2(0, -5), Vector2(3.5, 0), Vector2(0, 5), Vector2(-3.5, 0)])
	brilho.color = Color(1, 1, 1, 0.95)
	brilho.position = Vector2(-1, -2)
	area.add_child(brilho)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 12.0
	shape.shape = circle
	area.add_child(shape)
	var pulso := area.create_tween().set_loops()
	pulso.tween_property(halo, "scale", Vector2(2.2, 2.2), 0.7).set_trans(Tween.TRANS_SINE)
	pulso.parallel().tween_property(halo, "modulate:a", 0.3, 0.7)
	pulso.tween_property(halo, "scale", Vector2(1.7, 1.7), 0.7).set_trans(Tween.TRANS_SINE)
	pulso.parallel().tween_property(halo, "modulate:a", 0.55, 0.7)
	var flutua := area.create_tween().set_loops()
	flutua.tween_property(gema, "position:y", -2.5, 0.8).set_trans(Tween.TRANS_SINE)
	flutua.parallel().tween_property(contorno, "position:y", -2.5, 0.8).set_trans(Tween.TRANS_SINE)
	flutua.parallel().tween_property(brilho, "position:y", -4.5, 0.8).set_trans(Tween.TRANS_SINE)
	flutua.tween_property(gema, "position:y", 2.5, 0.8).set_trans(Tween.TRANS_SINE)
	flutua.parallel().tween_property(contorno, "position:y", 2.5, 0.8).set_trans(Tween.TRANS_SINE)
	flutua.parallel().tween_property(brilho, "position:y", 0.5, 0.8).set_trans(Tween.TRANS_SINE)
	area.body_entered.connect(func(b: Node2D):
		if b != player or state != State.PLAYING or area.get_meta("cd"):
			return
		area.set_meta("cd", true)
		player.refill_dash()
		spawn_dash_burst(area.global_position, Vector2(0, -1), Color(0.35, 0.95, 0.6, 0.95))
		_shockwave(area.global_position)
		play_sfx("pickup")
		toast("cristal", "cristal verde: aperte C que o pegador te puxa até ele. E ele recarrega o dash!")
		area.scale = Vector2(1.45, 1.45)
		var punch := area.create_tween()
		punch.tween_property(area, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		punch.tween_interval(0.2)
		punch.tween_callback(func(): area.set_meta("cd", false)))
	level_root.add_child(area)

var boss: BossGolem = null
var boss_chip: PanelContainer
var boss_pips: Array = []
var player_hp := 3
var player_inv := 0.0
var hearts_chip: PanelContainer
var heart_pips: Array = []

func _make_boss(pos: Vector2) -> void:
	boss = BossGolem.new()
	boss.game = self
	boss.position = pos + Vector2(0, TILE / 2.0)
	boss.chao_y = pos.y + TILE / 2.0
	level_root.add_child(boss)

func show_boss_card(nome: String) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _panel_style("res://assets/ui/banner_red.png", 12, 26, 6))
	card.add_child(_make_label(nome, 24, Color.WHITE, 4, "display"))
	card.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	card.position = Vector2(-150, -80)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.modulate.a = 0.0
	hud_layer.add_child(card)
	var tw := create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.3)
	tw.tween_interval(1.4)
	tw.tween_property(card, "modulate:a", 0.0, 0.3)
	tw.tween_callback(card.queue_free)

func boss_hp_show(total: int) -> void:
	boss_chip = PanelContainer.new()
	boss_chip.add_theme_stylebox_override("panel", _panel_style("res://assets/ui/panel_slate.png", 10, 10, 4))
	boss_chip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	boss_chip.position = Vector2(-90, -34)
	boss_chip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	boss_chip.add_child(row)
	boss_pips = []
	for k in total:
		var pip := TextureRect.new()
		pip.texture = load("res://assets/sprites/coracao.png")
		pip.custom_minimum_size = Vector2(16, 16)
		pip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pip.stretch_mode = TextureRect.STRETCH_SCALE
		row.add_child(pip)
		boss_pips.append(pip)
	hud_layer.add_child(boss_chip)
	player_hp = 3
	player_inv = 0.0
	hearts_chip = PanelContainer.new()
	hearts_chip.add_theme_stylebox_override("panel", _panel_style("res://assets/ui/panel_slate.png", 10, 8, 3))
	hearts_chip.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hearts_chip.position = Vector2(8, 40)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 3)
	hearts_chip.add_child(hrow)
	heart_pips = []
	for k in 3:
		var h := TextureRect.new()
		h.texture = load("res://assets/sprites/coracao.png")
		h.custom_minimum_size = Vector2(14, 14)
		h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		h.stretch_mode = TextureRect.STRETCH_SCALE
		hrow.add_child(h)
		heart_pips.append(h)
	hud_layer.add_child(hearts_chip)

func damage_player(dir: float) -> void:
	if player_inv > 0.0 or player == null or state != State.PLAYING:
		return
	player_inv = 1.0
	player_hp -= 1
	for i in heart_pips.size():
		heart_pips[i].modulate = Color.WHITE if i < player_hp else Color(0.3, 0.32, 0.38)
	player.knockback(Vector2(dir, 0), 320.0)
	player.sprite.modulate = Color(2.2, 0.9, 0.9)
	var tw := player.create_tween()
	tw.tween_property(player.sprite, "modulate", Color.WHITE, 0.3)
	do_hitstop(0.06)
	play_sfx("death")
	if player_hp <= 0:
		_die()

func boss_hp_update(hp_atual: int) -> void:
	for i in boss_pips.size():
		var pip: TextureRect = boss_pips[i]
		if i >= hp_atual and pip.modulate != Color(0.35, 0.4, 0.45):
			pip.modulate = Color(0.35, 0.4, 0.45)
			pip.pivot_offset = Vector2(8, 8)
			var tw := pip.create_tween()
			tw.tween_property(pip, "rotation", 0.6, 0.25)
			tw.parallel().tween_property(pip, "scale", Vector2(0.6, 0.6), 0.25)

func boss_hp_hide() -> void:
	if boss_chip != null and is_instance_valid(boss_chip):
		boss_chip.queue_free()
	if hearts_chip != null and is_instance_valid(hearts_chip):
		hearts_chip.queue_free()
	boss_pips = []
	heart_pips = []
	boss = null

func _make_tapume(pos: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = pos + Vector2(0, -TILE)
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/sprites/tapume.png")
	body.add_child(spr)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(10, 54)
	shape.shape = rect
	body.add_child(shape)
	var sensor := Area2D.new()
	var s2 := CollisionShape2D.new()
	var r2 := RectangleShape2D.new()
	r2.size = Vector2(34, 54)
	s2.shape = r2
	sensor.add_child(s2)
	body.add_child(sensor)
	sensor.body_entered.connect(func(b: Node2D):
		if b != player or state != State.PLAYING:
			return
		if absf(player.velocity.x) >= 195.0:
			spawn_burst(body.global_position)
			spawn_dust(body.global_position)
			play_sfx("land")
			player.shake_time = 0.15
			body.queue_free()
		else:
			toast("tapume", "o tapume só quebra em ALTA velocidade: corrida embalada, dash ou turbo!"))
	level_root.add_child(body)

func _open_gates() -> void:
	for gate: StaticBody2D in gates:
		if not is_instance_valid(gate):
			continue
		spawn_dust(gate.position + Vector2(0, 20))
		play_sfx("finish")
		var tw := gate.create_tween()
		tw.tween_property(gate, "position:y", gate.position.y + 60.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(gate, "modulate:a", 0.0, 0.6)
		tw.tween_callback(gate.queue_free)
	gates = []

func _make_npc(npc_data: Dictionary) -> void:
	var pos := Vector2(npc_data["c"] * TILE + TILE / 2.0, npc_data["r"] * TILE + TILE / 2.0)
	var npc := Node2D.new()
	npc.position = pos + Vector2(0, -3)
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/sprites/npc_%s_0.png" % npc_data["spr"])
	spr.flip_h = npc_data.get("flip", false)
	npc.add_child(spr)
	var frame := [true]
	var anim := npc.create_tween().set_loops()
	anim.tween_interval(0.5)
	anim.tween_callback(func():
		var idx := "1" if frame[0] else "0"
		spr.texture = load("res://assets/sprites/npc_%s_%s.png" % [npc_data["spr"], idx])
		frame[0] = not frame[0])

	var prompt := _rich_hint("E falar")
	prompt.position = Vector2(-28, -44)
	prompt.visible = false
	npc.add_child(prompt)
	var balao := _make_label("...", 8, Color(1, 1, 1, 0.7), 3, "small")
	balao.position = Vector2(-4, -26)
	npc.add_child(balao)
	var btw := npc.create_tween().set_loops()
	btw.tween_property(balao, "position:y", -29.0, 0.5).set_trans(Tween.TRANS_SINE)
	btw.tween_property(balao, "position:y", -25.0, 0.5).set_trans(Tween.TRANS_SINE)

	var area := Area2D.new()
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 46.0
	shape.shape = circle
	area.add_child(shape)
	npc.add_child(area)
	area.body_entered.connect(func(body: Node2D):
		if body != player:
			return
		prompt.visible = true
		balao.visible = false
		current_npc = npc_data
		var chave := "%d_%d" % [level_index, int(npc_data["c"])]
		if not npcs_talked.has(chave) and not dlg_active and not cutscene and state == State.PLAYING:
			npcs_talked[chave] = true
			_start_dialogue(npc_data))
	area.body_exited.connect(func(body: Node2D):
		if body == player:
			prompt.visible = false
			balao.visible = true
			if current_npc == npc_data:
				current_npc = {})
	level_root.add_child(npc)

func _build_dialogue() -> void:
	dialogue_layer = CanvasLayer.new()
	dialogue_layer.layer = 26
	add_child(dialogue_layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialogue_layer.add_child(root)
	dlg_dim = ColorRect.new()
	dlg_dim.color = Color(0.03, 0.04, 0.08, 0.0)
	dlg_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dlg_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dlg_dim)
	dlg_panel = PanelContainer.new()
	dlg_panel.add_theme_stylebox_override("panel", _panel_style("res://assets/ui/panel_cream.png", 12, 18, 10))
	dlg_panel.anchor_left = 0.5
	dlg_panel.anchor_right = 0.5
	dlg_panel.anchor_top = 1.0
	dlg_panel.anchor_bottom = 1.0
	dlg_panel.offset_left = -240
	dlg_panel.offset_right = 240
	dlg_panel.offset_top = -112
	dlg_panel.offset_bottom = -28
	root.add_child(dlg_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	dlg_panel.add_child(box)
	dlg_name = _make_label("", 16, Color("b05c1a"), 0, "bold")
	dlg_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(dlg_name)
	dlg_text = _make_label("", 16, Color(0.24, 0.19, 0.13), 0)
	dlg_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlg_text.custom_minimum_size = Vector2(440, 36)
	box.add_child(dlg_text)
	var hint_row := HBoxContainer.new()
	hint_row.add_theme_constant_override("separation", 4)
	hint_row.size_flags_horizontal = Control.SIZE_SHRINK_END
	hint_row.add_child(_keycap("ENTER"))
	hint_row.add_child(_make_label("▼", 16, Color(0.5, 0.42, 0.3), 0))
	dlg_hint = hint_row
	box.add_child(dlg_hint)
	dialogue_layer.visible = false

func _start_dialogue(npc_data: Dictionary) -> void:
	if dlg_active:
		return
	dlg_active = true
	dlg_lines = npc_data.get("lines", [npc_data.get("text", "...")])
	dlg_line_idx = 0
	dlg_pitch = VOZES.get(npc_data["spr"], 1.0)
	dlg_name.text = npc_data.get("nome", NOMES.get(npc_data["spr"], "???"))
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	dialogue_layer.visible = true
	dlg_panel.modulate.a = 0.0
	dlg_dim.color.a = 0.0
	_cutscene_on("")
	var tw := create_tween().set_parallel()
	tw.tween_property(dlg_panel, "modulate:a", 1.0, 0.18)
	tw.tween_property(dlg_dim, "color:a", 0.32, 0.25)
	_show_dlg_line()

func _show_dlg_line() -> void:
	var full := "\"%s\"" % dlg_lines[dlg_line_idx]
	dlg_text.text = full
	dlg_text.visible_characters = 0
	if dlg_tween != null and dlg_tween.is_valid():
		dlg_tween.kill()
	dlg_tween = create_tween()
	dlg_tween.tween_method(_dlg_reveal, 0.0, float(full.length()), full.length() * 0.035)

func _dlg_reveal(v: float) -> void:
	var n := int(v)
	if n == dlg_text.visible_characters:
		return
	dlg_text.visible_characters = n
	if n % 2 == 0 and n < dlg_text.text.length():
		var ch := dlg_text.text[maxi(n - 1, 0)]
		if ch != " " and ch != "." and ch != ",":
			var p: AudioStreamPlayer = sfx["blip"]
			p.pitch_scale = dlg_pitch * randf_range(0.94, 1.1)
			p.volume_db = -14.0
			p.play()

func _advance_dialogue() -> void:
	if dlg_text.visible_characters < dlg_text.text.length() and dlg_text.visible_characters != -1:
		if dlg_tween != null and dlg_tween.is_valid():
			dlg_tween.kill()
		dlg_text.visible_characters = -1
		return
	dlg_line_idx += 1
	if dlg_line_idx < dlg_lines.size():
		_show_dlg_line()
	else:
		_end_dialogue()

func _end_dialogue() -> void:
	dlg_active = false
	dialogue_layer.visible = false
	_cutscene_off()
	if player != null and state == State.PLAYING:
		player.set_physics_process(true)
		if player.cam.zoom.x > 1.2:
			var ztw := create_tween()
			ztw.tween_property(player.cam, "zoom", Vector2.ONE, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _make_trash(pos: Vector2, golden := false) -> void:
	total_trash += 1
	var area := Area2D.new()
	area.position = pos
	area.add_to_group("trash")
	if golden:
		area.set_meta("golden", true)
	var glow := Sprite2D.new()
	glow.texture = tex_glow
	glow.modulate = Color(1.0, 0.9, 0.3, 0.5) if golden else Color(1.0, 0.72, 0.28, 0.33)
	if golden:
		glow.scale = Vector2(1.5, 1.5)
	glow.z_index = -1
	area.add_child(glow)
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/sprites/trash_gold.png") if golden else tex_trash
	if golden:
		spr.scale = Vector2(1.2, 1.2)
	area.add_child(spr)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 11.0
	shape.shape = circle
	area.add_child(shape)
	area.body_entered.connect(_on_trash_hit.bind(area))
	level_root.add_child(area)
	var tw := area.create_tween().set_loops()
	tw.tween_property(spr, "position:y", -3.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(spr, "position:y", 3.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _make_flag(pos: Vector2) -> void:
	var area := Area2D.new()
	area.position = pos
	var mastro := Line2D.new()
	mastro.width = 2.0
	mastro.default_color = Color(0.78, 0.76, 0.7)
	mastro.points = PackedVector2Array([Vector2(-8, 9), Vector2(-8, -22)])
	area.add_child(mastro)
	var spr := Sprite2D.new()
	spr.texture = tex_flag[0]
	spr.scale = Vector2(1.4, 1.4)
	spr.position = Vector2(4, -13)
	area.add_child(spr)
	var glow := Sprite2D.new()
	glow.texture = tex_glow
	glow.modulate = Color(0.5, 1.0, 0.6, 0.25)
	glow.position = Vector2(0, -8)
	glow.z_index = -1
	area.add_child(glow)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(20, 30)
	shape.shape = rect
	area.add_child(shape)
	area.body_entered.connect(_on_finish)
	level_root.add_child(area)
	var flip := [true]
	var tw := area.create_tween().set_loops()
	tw.tween_interval(0.25)
	tw.tween_callback(func():
		spr.texture = tex_flag[1] if flip[0] else tex_flag[0]
		flip[0] = not flip[0])

func _on_trash_hit(body: Node2D, area: Area2D) -> void:
	if body != player or state != State.PLAYING:
		return
	collected += 1
	spawn_burst(area.global_position)
	_shockwave(area.global_position)
	var chip := trash_label.get_parent() as PanelContainer
	chip.modulate = Color(1.5, 1.4, 1.1)
	var ctw := chip.create_tween()
	ctw.tween_property(chip, "modulate", Color.WHITE, 0.3)
	if area.has_meta("golden"):
		player.start_turbo(2.2)
		_shockwave(area.global_position)
		_shockwave(area.global_position + Vector2(0, -4))
	area.queue_free()
	player.refill_dash()
	play_sfx("pickup")
	trash_label.text = "LIXO %d/%d" % [collected, total_trash]
	_update_tint(Levels.LEVELS[level_index])

func _update_tint(data: Dictionary) -> void:
	var t := 0.0 if total_trash == 0 else float(collected) / float(total_trash)
	var noite_w := pow(float(level_index) / float(maxi(Levels.LEVELS.size() - 1, 1)), 1.3)
	var tint := TINT_DIRTY.lerp(Color.WHITE, t)
	tint = tint * Color(1.0 - noite_w * 0.24, 1.0 - noite_w * 0.18, 1.0 - noite_w * 0.04)
	tiles_root.modulate = tint
	horizon.modulate = tint.lerp(Color.WHITE, 0.35) * Color(1.0 - noite_w * 0.2, 1.0 - noite_w * 0.15, 1.0 - noite_w * 0.03)
	var sky := (data["sky_dirty"] as Color).lerp(data["sky_clean"] as Color, 0.22 + 0.78 * t)
	var noite := pow(float(level_index) / float(maxi(Levels.LEVELS.size() - 1, 1)), 1.3)
	sky = sky.lerp(Color("1b2438"), noite * 0.5)
	var tarde := Color(1.0 + noite * 0.12, 1.0 - noite * 0.06, 1.0 - noite * 0.14)
	sky_gradient.set_color(0, (sky * tarde).darkened(0.12))
	sky_gradient.set_color(1, (sky * tarde).lightened(0.22))
	if smog != null and is_instance_valid(smog):
		smog.modulate.a = (1.0 - t) * 0.42
	if motes != null and is_instance_valid(motes):
		motes.modulate.a = t * 0.7

func _on_finish(body: Node2D) -> void:
	if body != player or state != State.RESULT and state != State.PLAYING:
		return
	if state != State.PLAYING:
		return
	state = State.RESULT
	play_sfx("finish")
	_confetti(player.global_position + Vector2(0, -12))
	player.cam.zoom = Vector2(1.1, 1.1)
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	var data: Dictionary = Levels.LEVELS[level_index]
	var t := ticks / 60.0
	var all_clean := collected >= total_trash
	var time_pts := 0
	if t <= data["author"]:
		time_pts = 3
	elif t <= data["gold"]:
		time_pts = 2
	elif t <= data["silver"]:
		time_pts = 1
	var trash_pts := 0
	if all_clean:
		trash_pts = 2
	elif total_trash > 0 and float(collected) / float(total_trash) >= 0.7:
		trash_pts = 1
	var death_pts := 1 if deaths == 0 else 0
	var pts := time_pts + trash_pts + death_pts
	var ranks := ["D", "C", "B", "A", "S", "SS", "SSS"]
	var rank_colors := [Color("8a6a4a"), Color("9aa4ad"), Color("6fa8dc"), Color("5bbf7a"), Color("e5b420"), Color("f08c2e"), Color("e8452e")]
	last_medal = ranks[pts]
	result_rank.text = last_medal
	result_rank.add_theme_color_override("font_color", rank_colors[pts])
	var ganhas := [time_pts >= 2, trash_pts == 2, death_pts == 1]
	for k in 3:
		var st: TextureRect = result_stars[k]
		st.texture = load("res://assets/ui/estrela_cheia.png" if ganhas[k] else "res://assets/ui/estrela_vazia.png")
		st.scale = Vector2.ZERO
		var stw := st.create_tween()
		stw.tween_interval(0.35 + 0.18 * k)
		stw.tween_property(st, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if ganhas[k]:
			stw.parallel().tween_callback(play_sfx.bind("blip")).set_delay(0.01)
	result_title.text = "FASE LIMPA!" if all_clean else "FASE CONCLUÍDA!"
	result_break[0].text = "tempo %s  ·  alvo S %s   +%d" % [_fmt_time(t), _fmt_time(data["author"]), time_pts]
	result_break[1].text = "lixo %d/%d   +%d" % [collected, total_trash, trash_pts]
	result_break[2].text = "quedas %d   +%d" % [deaths, death_pts]
	result_fact.text = Levels.FACTS[level_index % Levels.FACTS.size()]
	var best: Dictionary = session_best.get(level_index, {})
	if best.is_empty() or pts > best.get("pts", -1) or (pts == best.get("pts", -1) and t < best.get("t", 9999.0)):
		session_best[level_index] = { "pts": pts, "t": t, "rank": last_medal }
	for filho in result_hint.get_children():
		filho.queue_free()
	var hint_txt := "R tentar de novo · ENTER próxima fase"
	if level_index + 1 >= Levels.LEVELS.size():
		hint_txt = "R tentar de novo · ENTER créditos"
	result_hint.add_child(_rich_hint(hint_txt, Color(0.38, 0.31, 0.22), 0))
	_show_state()
	result_root.modulate.a = 0.0
	result_root.position = Vector2(0, 24)
	var rtw := create_tween().set_parallel()
	rtw.tween_property(result_root, "modulate:a", 1.0, 0.3)
	rtw.tween_property(result_root, "position", Vector2.ZERO, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _die() -> void:
	deaths += 1
	play_sfx("death")
	state = State.DEAD
	if player != null:
		var p := CPUParticles2D.new()
		p.position = player.global_position
		p.one_shot = true
		p.amount = 14
		p.lifetime = 0.5
		p.explosiveness = 1.0
		p.texture = tex_px
		p.direction = Vector2.UP
		p.spread = 180.0
		p.initial_velocity_min = 80.0
		p.initial_velocity_max = 190.0
		p.gravity = Vector2(0, 300)
		p.scale_amount_min = 1.0
		p.scale_amount_max = 2.2
		p.color = Color(1.0, 0.5, 0.35)
		p.finished.connect(p.queue_free)
		level_root.add_child(p)
		p.emitting = true
		player.visible = false
		player.set_physics_process(false)
		player.velocity = Vector2.ZERO
	if player != null:
		spawn_death_ring(player.global_position)
	do_hitstop(0.06)
	death_count_label.text = "quedas nesta fase: %d" % deaths
	_show_state()
	_flash_transition(Color(0.7, 0.25, 0.2), 0.45, 0.4)

func _build_death() -> void:
	death_layer = CanvasLayer.new()
	death_layer.layer = 18
	add_child(death_layer)
	var shade := ColorRect.new()
	shade.color = Color(0.12, 0.04, 0.05, 0.62)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	death_layer.add_child(shade)
	var box := _center_box(death_layer)
	box.add_child(_make_label("VACILOU!", 44, Color("e8604c"), 8, "display"))
	death_count_label = _make_label("quedas nesta fase: 0", 16, Color(1, 1, 1, 0.8))
	box.add_child(death_count_label)
	box.add_child(_make_label(" ", 6))
	var btn := PanelContainer.new()
	btn.add_theme_stylebox_override("panel", _panel_style("res://assets/ui/bar_red.png", 12, 12, 6))
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.add_child(_make_label("» TENTAR DE NOVO «", 16, Color.WHITE, 0, "bold"))
	box.add_child(btn)
	var pulso := btn.create_tween().set_loops()
	pulso.tween_property(btn, "modulate", Color(1.16, 1.14, 1.05), 0.45).set_trans(Tween.TRANS_SINE)
	pulso.tween_property(btn, "modulate", Color.WHITE, 0.45).set_trans(Tween.TRANS_SINE)
	box.add_child(_rich_hint("R ou ENTER", Color(1, 1, 1, 0.7), 3))

func _build_pause() -> void:
	pause_layer = CanvasLayer.new()
	pause_layer.layer = 27
	pause_layer.visible = false
	add_child(pause_layer)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.06, 0.1, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_layer.add_child(shade)
	var box := _center_box(pause_layer)
	box.add_child(_make_label("PAUSA", 40, Color("f2c14e"), 8, "display"))
	box.add_child(_make_label("tem certeza que quer voltar pro menu?", 16, Color(1, 1, 1, 0.85)))
	box.add_child(_make_label(" ", 6))
	pause_buttons = []
	for texto in ["CONTINUAR", "VOLTAR PRO MENU"]:
		var b := PanelContainer.new()
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.add_child(_make_label(texto, 16, Color.WHITE, 0, "bold"))
		box.add_child(b)
		pause_buttons.append(b)
	box.add_child(_make_label(" ", 6))
	box.add_child(_rich_hint("W S escolher · ENTER confirmar · ESC continuar", Color(1, 1, 1, 0.6), 3))

func _refresh_pause() -> void:
	if pause_pulse != null and pause_pulse.is_valid():
		pause_pulse.kill()
	for i in pause_buttons.size():
		var b: PanelContainer = pause_buttons[i]
		var lb: Label = b.get_child(0)
		if i == pause_index:
			b.add_theme_stylebox_override("panel", _panel_style("res://assets/ui/bar_red.png", 12, 10, 6))
			lb.text = "» %s «" % lb.text.replace("» ", "").replace(" «", "")
			lb.add_theme_color_override("font_color", Color.WHITE)
			pause_pulse = b.create_tween().set_loops()
			pause_pulse.tween_property(b, "modulate", Color(1.16, 1.14, 1.05), 0.45).set_trans(Tween.TRANS_SINE)
			pause_pulse.tween_property(b, "modulate", Color.WHITE, 0.45).set_trans(Tween.TRANS_SINE)
		else:
			b.add_theme_stylebox_override("panel", _panel_style("res://assets/ui/bar_gray.png", 12, 10, 6))
			lb.text = lb.text.replace("» ", "").replace(" «", "")
			lb.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
			b.modulate = Color.WHITE

func _set_pause(ligar: bool) -> void:
	if ligar:
		state = State.PAUSED
		pause_index = 0
		get_tree().paused = true
		pause_layer.visible = true
		play_sfx("blip")
		_refresh_pause()
	else:
		get_tree().paused = false
		pause_layer.visible = false
		state = State.PLAYING

func _make_smog(level_w: int, level_h: int) -> void:
	smog = CPUParticles2D.new()
	smog.amount = clampi(level_w / 30, 20, 60)
	smog.lifetime = 5.0
	smog.preprocess = 5.0
	smog.texture = load("res://assets/particles/smoke.png")
	smog.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	smog.emission_rect_extents = Vector2(level_w / 2.0, level_h / 2.0)
	smog.position = Vector2(level_w / 2.0, level_h / 2.0)
	smog.direction = Vector2(-1, 0)
	smog.spread = 25.0
	smog.gravity = Vector2.ZERO
	smog.initial_velocity_min = 8.0
	smog.initial_velocity_max = 22.0
	smog.scale_amount_min = 0.05
	smog.scale_amount_max = 0.12
	smog.color = Color(0.56, 0.58, 0.56, 0.36)
	smog.z_index = 4
	smog.modulate.a = 0.55
	level_root.add_child(smog)
	motes = CPUParticles2D.new()
	motes.amount = 34
	motes.lifetime = 6.0
	motes.preprocess = 6.0
	motes.texture = _soft_circle(14, 0.3)
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(level_w / 2.0, level_h / 2.0)
	motes.position = Vector2(level_w / 2.0, level_h / 2.0)
	motes.direction = Vector2(-0.3, -1)
	motes.spread = 40.0
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 5.0
	motes.initial_velocity_max = 14.0
	motes.scale_amount_min = 0.3
	motes.scale_amount_max = 0.8
	motes.color = Color(1.0, 0.95, 0.72, 0.5)
	motes.z_index = 3
	motes.modulate.a = 0.0
	level_root.add_child(motes)

func _shockwave(pos: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = tex_glow
	s.position = pos
	s.scale = Vector2(0.3, 0.3)
	s.modulate = Color(1.0, 0.85, 0.4, 0.5)
	s.z_index = 3
	level_root.add_child(s)
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "scale", Vector2(1.6, 1.6), 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(s.queue_free)

func _confetti(pos: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.amount = 28
	p.lifetime = 0.9
	p.explosiveness = 1.0
	p.texture = tex_px
	p.direction = Vector2.UP
	p.spread = 65.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 260.0
	p.gravity = Vector2(0, 320)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -300.0
	p.angular_velocity_max = 300.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	ramp.colors = PackedColorArray(BUNT_COLORS)
	p.color_initial_ramp = ramp
	p.finished.connect(p.queue_free)
	level_root.add_child(p)
	p.emitting = true

func do_hitstop(dur := 0.08) -> void:
	Engine.time_scale = 0.05
	var t := get_tree().create_timer(dur, true, false, true)
	t.timeout.connect(func(): Engine.time_scale = 1.0)

func spawn_dash_burst(pos: Vector2, dir: Vector2, cor := Color(1.0, 0.85, 0.55, 0.8)) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.amount = 8
	p.lifetime = 0.26
	p.explosiveness = 1.0
	p.texture = tex_px
	p.direction = dir
	p.spread = 24.0
	p.initial_velocity_min = 100.0
	p.initial_velocity_max = 200.0
	p.gravity = Vector2.ZERO
	p.scale_amount_min = 0.9
	p.scale_amount_max = 1.8
	p.color = cor
	p.finished.connect(p.queue_free)
	level_root.add_child(p)
	p.emitting = true

func spawn_dash_ring(pos: Vector2, dir: Vector2) -> void:
	var ring := Line2D.new()
	ring.closed = true
	ring.width = 1.4
	ring.default_color = Color(1, 1, 1, 0.8)
	var pts := PackedVector2Array()
	for k in 16:
		var a := TAU * float(k) / 16.0
		pts.append(Vector2(cos(a) * 11.0, sin(a) * 6.0))
	ring.points = pts
	ring.position = pos
	ring.rotation = dir.angle()
	ring.z_index = 4
	level_root.add_child(ring)
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(1.45, 1.45), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "modulate:a", 0.0, 0.32)
	tw.chain().tween_callback(ring.queue_free)

func spawn_death_ring(pos: Vector2) -> void:
	var tex_c: Texture2D = load("res://assets/particles/circle.png")
	for k in 8:
		var a := TAU * float(k) / 8.0
		var dot := Sprite2D.new()
		dot.texture = tex_c
		dot.position = pos
		dot.scale = Vector2(0.55, 0.55)
		dot.modulate = Color(1, 1, 1, 0.95)
		dot.z_index = 6
		level_root.add_child(dot)
		var tw := dot.create_tween()
		tw.set_parallel(true)
		tw.tween_property(dot, "position", pos + Vector2(cos(a), sin(a)) * 30.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(dot, "scale", Vector2(0.1, 0.1), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(dot, "modulate:a", 0.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(dot.queue_free)

const BUNT_COLORS := [Color("2fbf6f"), Color("ffd23f"), Color("ff5d5d"), Color("4ec0ca"), Color("ff8fb0")]

func _make_bunting(parent: Node2D, from: Vector2, to: Vector2) -> void:
	var points := PackedVector2Array()
	var n := 16
	for k in n + 1:
		var t := float(k) / float(n)
		var p := from.lerp(to, t)
		p.y += sin(t * PI) * 14.0
		points.append(p)
	var line := Line2D.new()
	line.points = points
	line.width = 1.5
	line.default_color = Color(0.35, 0.3, 0.28)
	parent.add_child(line)
	var ci := 0
	for k in range(1, n, 2):
		var dirv := (points[k + 1] - points[k - 1]).normalized()
		var tri := Polygon2D.new()
		tri.polygon = PackedVector2Array([Vector2(-4, 0), Vector2(4, 0), Vector2(0, 9)])
		tri.position = points[k]
		tri.rotation = dirv.angle()
		tri.color = BUNT_COLORS[ci % BUNT_COLORS.size()]
		ci += 1
		parent.add_child(tri)

func find_hook_target(from: Vector2, max_range: float) -> Node2D:
	var best: Node2D = null
	var best_dist := max_range
	var space := get_viewport().get_world_2d().direct_space_state
	for node in get_tree().get_nodes_in_group("trash"):
		if not is_instance_valid(node) or not node.visible:
			continue
		var d: float = from.distance_to(node.global_position)
		if d >= best_dist:
			continue
		var q := PhysicsRayQueryParameters2D.create(from, node.global_position)
		if space.intersect_ray(q).is_empty():
			best_dist = d
			best = node
	return best

func spawn_burst(pos: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.amount = 10
	p.lifetime = 0.45
	p.explosiveness = 1.0
	p.texture = tex_px
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = 50.0
	p.initial_velocity_max = 150.0
	p.gravity = Vector2(0, 260)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -220.0
	p.angular_velocity_max = 220.0
	p.color = Color(1.0, 0.82, 0.35)
	p.finished.connect(p.queue_free)
	level_root.add_child(p)
	p.emitting = true

func spawn_pezinho(pos: Vector2, dir: int, forte: float) -> void:
	var n := 1
	if forte > 195.0:
		n = 3
	elif forte > 160.0:
		n = 2
	for k in n:
		var s := Sprite2D.new()
		s.texture = tex_px
		s.scale = Vector2.ONE * randf_range(1.0, 1.7)
		s.modulate = Color(0.87, 0.8, 0.66, 0.8)
		s.position = pos + Vector2(randf_range(-4.0, 3.0), randf_range(-3.0, 1.0))
		s.z_index = -1
		level_root.add_child(s)
		var tw := s.create_tween().set_parallel()
		tw.tween_property(s, "position", s.position + Vector2(-dir * randf_range(7.0, 16.0), -randf_range(3.0, 9.0)), 0.32)
		tw.tween_property(s, "modulate:a", 0.0, 0.32)
		tw.chain().tween_callback(s.queue_free)

func spawn_dust(pos: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.amount = 8
	p.lifetime = 0.4
	p.explosiveness = 1.0
	p.texture = tex_px
	p.direction = Vector2.UP
	p.spread = 65.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 80.0
	p.gravity = Vector2(0, 200)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.6
	p.color = Color(0.72, 0.6, 0.45, 0.9)
	p.finished.connect(p.queue_free)
	level_root.add_child(p)
	p.emitting = true

func _build_sky() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -10
	add_child(layer)
	sky_gradient = Gradient.new()
	sky_gradient.offsets = PackedFloat32Array([0.0, 1.0])
	sky_gradient.colors = PackedColorArray([Color("6f7a76"), Color("9aa39c")])
	var tex := GradientTexture2D.new()
	tex.gradient = sky_gradient
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	sky_rect = TextureRect.new()
	sky_rect.texture = tex
	sky_rect.stretch_mode = TextureRect.STRETCH_SCALE
	sky_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(sky_rect)

func _build_vignette() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.02, 0.03, 0.06, 0.32)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.02, 0.5)
	var rect := TextureRect.new()
	rect.texture = tex
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)

func _build_letterbox() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 24
	add_child(layer)
	grade_rect = ColorRect.new()
	grade_rect.color = Color(0.35, 0.2, 0.05, 0.0)
	grade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	grade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(grade_rect)
	bar_top = ColorRect.new()
	bar_top.color = Color(0.02, 0.02, 0.03)
	bar_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar_top.offset_bottom = 0
	layer.add_child(bar_top)
	bar_bottom = ColorRect.new()
	bar_bottom.color = Color(0.02, 0.02, 0.03)
	bar_bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar_bottom.offset_top = 0
	layer.add_child(bar_bottom)
	caption_label = _make_label("", 16, Color(1, 1, 1, 0.95), 3)
	caption_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	caption_label.offset_top = -78
	caption_label.offset_bottom = -52
	caption_label.visible = false
	layer.add_child(caption_label)

func _cutscene_on(caption: String) -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(bar_top, "offset_bottom", 44.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(bar_bottom, "offset_top", -44.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(grade_rect, "color:a", 0.14, 0.45)
	caption_label.text = caption
	caption_label.visible = caption != ""
	caption_label.visible_ratio = 0.0
	if caption != "":
		var tw2 := create_tween()
		tw2.tween_interval(0.35)
		tw2.tween_property(caption_label, "visible_ratio", 1.0, 1.1)

func _cutscene_off() -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(bar_top, "offset_bottom", 0.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(bar_bottom, "offset_top", 0.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(grade_rect, "color:a", 0.0, 0.4)
	var tw2 := create_tween()
	tw2.tween_property(caption_label, "modulate:a", 0.0, 0.3)
	tw2.tween_callback(func():
		caption_label.visible = false
		caption_label.modulate.a = 1.0)

func _build_transition() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	transition_rect = ColorRect.new()
	transition_rect.color = Color(0.03, 0.05, 0.08)
	transition_rect.modulate.a = 0.0
	transition_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	transition_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(transition_rect)

func _build_wipe() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 31
	add_child(layer)
	wipe_rect = ColorRect.new()
	wipe_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	wipe_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nuniform float raio = 900.0;\nuniform vec2 centro = vec2(320.0, 180.0);\nvoid fragment() {\n\tfloat d = distance(UV * vec2(640.0, 360.0), centro);\n\tCOLOR = vec4(0.03, 0.05, 0.08, step(raio, d));\n}\n"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	wipe_rect.material = mat
	layer.add_child(wipe_rect)

func _wipe_raio(v: float) -> void:
	(wipe_rect.material as ShaderMaterial).set_shader_parameter("raio", v)

func _wipe_centro() -> void:
	var c := Vector2(320.0, 180.0)
	if player != null and is_instance_valid(player):
		c = player.get_global_transform_with_canvas().origin
	(wipe_rect.material as ShaderMaterial).set_shader_parameter("centro", c)

func _wipe_meio(i: int, with_intro: bool) -> void:
	build_level(i, with_intro)
	(wipe_rect.material as ShaderMaterial).set_shader_parameter("centro", Vector2(320.0, 180.0))

func _wipe_fim() -> void:
	wipe_busy = false

func _wipe_to(i: int, with_intro := false) -> void:
	if wipe_busy:
		return
	wipe_busy = true
	_wipe_centro()
	play_sfx("dash")
	var tw := create_tween()
	tw.tween_method(_wipe_raio, 760.0, 0.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(_wipe_meio.bind(i, with_intro))
	tw.tween_interval(0.08)
	tw.tween_method(_wipe_raio, 0.0, 760.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_wipe_fim)

func _flash_transition(c: Color, from_a: float, time: float) -> void:
	transition_rect.color = c
	transition_rect.modulate.a = from_a
	var tw := transition_rect.create_tween()
	tw.tween_property(transition_rect, "modulate:a", 0.0, time)

func _make_label(text: String, size: int, color := Color.WHITE, outline := 4, kind := "body") -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var f := font_body
	if kind == "display":
		f = font_display
	elif kind == "bold":
		f = font_bold
	elif kind == "small":
		f = font_small
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.1, 0.12))
	l.add_theme_constant_override("outline_size", outline)
	return l

func _panel_style(path: String, margin: int, cm_h: int, cm_v: int) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(path)
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = cm_h
	sb.content_margin_right = cm_h
	sb.content_margin_top = cm_v
	sb.content_margin_bottom = cm_v
	return sb

const KEY_SPRITES := {
	"A": ["A", KEY_A, ""],
	"D": ["D", KEY_D, ""],
	"C": ["C", KEY_C, ""],
	"E": ["E", KEY_E, ""],
	"R": ["R", KEY_R, ""],
	"W": ["W", KEY_W, ""],
	"S": ["S", KEY_S, ""],
	"X": ["X", KEY_X, ""],
	"J": ["J", KEY_J, ""],
	"SHIFT": ["SHIFT", KEY_SHIFT, ""],
	"TAB": ["TAB", KEY_TAB, ""],
	"ESPACO": ["SPACE", KEY_SPACE, ""],
	"ESPAÇO": ["SPACE", KEY_SPACE, ""],
	"ENTER": ["EMPTY2", KEY_ENTER, "ENTER"],
	"ESC": ["EMPTY2", KEY_ESCAPE, "ESC"],
}

func _keycap(texto: String, jumbo := false) -> Control:
	var info: Array = KEY_SPRITES[texto]
	var sheet: String = info[0]
	var overlay: String = info[2]
	if jumbo and sheet == "SPACE":
		sheet = "EMPTY2"
	var tex: Texture2D = load("res://assets/ui/keys/%s_%s.png" % ["kj" if jumbo else "kc", sheet])
	var frames := 3 if jumbo else 2
	var fw := int(tex.get_width() / frames)
	var fh := tex.get_height()
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(0, 0, fw, fh)
	var rect := TextureRect.new()
	rect.texture = at
	rect.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(fw, fh)
	wrap.add_child(rect)
	var lbl: Label = null
	if overlay != "":
		lbl = _make_label(overlay, 8, Color(0.84, 0.85, 0.8), 0, "small")
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		wrap.add_child(lbl)
	keycaps_live.append({ "node": wrap, "at": at, "fw": fw, "frames": frames, "key": info[1], "cur": 0, "t": 0.0, "lbl": lbl })
	return wrap

func _update_keycaps() -> void:
	for i in range(keycaps_live.size() - 1, -1, -1):
		var reg: Dictionary = keycaps_live[i]
		if not is_instance_valid(reg["node"]):
			keycaps_live.remove_at(i)
			continue
		var apertada := Input.is_physical_key_pressed(reg["key"])
		var cur: int = reg["cur"]
		if reg["frames"] == 2:
			cur = 1 if apertada else 0
		elif apertada:
			cur = 1
			reg["t"] = 0.0
		elif cur == 1:
			cur = 2
			reg["t"] = 0.0
		elif cur == 2:
			reg["t"] += 1.0 / 60.0
			if reg["t"] >= 0.07:
				cur = 0
		if cur != reg["cur"]:
			reg["cur"] = cur
			var at: AtlasTexture = reg["at"]
			var r: Rect2 = at.region
			r.position.x = float(cur * reg["fw"])
			at.region = r
			var lbl: Label = reg["lbl"]
			if lbl != null:
				lbl.offset_top = float(cur)
				lbl.offset_bottom = float(cur)

func _rich_hint(texto: String, cor := Color(1, 1, 1, 0.92), outline := 4) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	for linha in texto.split("\n"):
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 4)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var acumulado := ""
		for palavra in linha.split(" "):
			var limpo := palavra.rstrip(":!?,.")
			if KEY_SPRITES.has(limpo):
				if acumulado != "":
					h.add_child(_make_label(acumulado, 16, cor, outline))
					acumulado = ""
				h.add_child(_keycap(limpo))
			else:
				acumulado += (" " if acumulado != "" else "") + palavra
		if acumulado != "":
			h.add_child(_make_label(acumulado, 16, cor, outline))
		v.add_child(h)
	return v

func _linha_controle(teclas: Array, texto: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	var caixa := HBoxContainer.new()
	caixa.add_theme_constant_override("separation", 2)
	caixa.alignment = BoxContainer.ALIGNMENT_END
	caixa.custom_minimum_size = Vector2(64, 0)
	for t in teclas:
		caixa.add_child(_keycap(t, true))
	h.add_child(caixa)
	var l := _make_label(texto, 8, Color(1, 1, 1, 0.8), 2, "small")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size = Vector2(44, 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	return h

func _chip(label: Label, preset: int, pos: Vector2) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", _panel_style("res://assets/ui/panel_slate.png", 10, 12, 2))
	chip.set_anchors_preset(preset)
	chip.position = pos
	chip.grow_horizontal = Control.GROW_DIRECTION_BOTH if preset == Control.PRESET_CENTER_TOP else (Control.GROW_DIRECTION_BEGIN if preset == Control.PRESET_TOP_RIGHT else Control.GROW_DIRECTION_END)
	chip.add_child(label)
	return chip

func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 5
	add_child(hud_layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(root)

	timer_label = _make_label("0:00.00", 32, Color.WHITE, 0, "bold")
	root.add_child(_chip(timer_label, Control.PRESET_CENTER_TOP, Vector2(0, 4)))

	trash_label = _make_label("LIXO 0/0", 16, Color(1.0, 0.85, 0.6), 0, "bold")
	root.add_child(_chip(trash_label, Control.PRESET_TOP_LEFT, Vector2(8, 6)))

	pip_dash = Polygon2D.new()
	pip_dash.polygon = PackedVector2Array([Vector2(0, -7), Vector2(5, 0), Vector2(0, 7), Vector2(-5, 0)])
	pip_dash.position = Vector2(18, 46)
	hud_layer.add_child(pip_dash)
	pip_djump = Polygon2D.new()
	pip_djump.polygon = PackedVector2Array([Vector2(0, -5), Vector2(4, 0), Vector2(0, 5), Vector2(-4, 0)])
	pip_djump.position = Vector2(34, 46)
	hud_layer.add_child(pip_djump)

	target_label = _make_label("", 16, Color(0.95, 0.85, 0.4), 0, "bold")
	root.add_child(_chip(target_label, Control.PRESET_TOP_RIGHT, Vector2(-8, 6)))

	name_label = _make_label("", 16, Color(1, 1, 1, 0.8), 3)
	name_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	name_label.position = Vector2(10, -28)
	root.add_child(name_label)

	painel_controles = VBoxContainer.new()
	painel_controles.add_theme_constant_override("separation", 1)
	painel_controles.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	painel_controles.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	painel_controles.grow_vertical = Control.GROW_DIRECTION_BEGIN
	painel_controles.position = Vector2(-6, -26)
	painel_controles.modulate = Color(1, 1, 1, 0.8)
	for linha in [[["A", "D"], "mover"], [["ESPAÇO"], "pular"], [["SHIFT"], "dash"], [["C"], "gancho"], [["E"], "falar"], [["R"], "reiniciar"], [["TAB"], "esconder"]]:
		painel_controles.add_child(_linha_controle(linha[0], linha[1]))
	root.add_child(painel_controles)

	painel_mini = HBoxContainer.new()
	painel_mini.add_theme_constant_override("separation", 3)
	painel_mini.alignment = BoxContainer.ALIGNMENT_END
	painel_mini.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	painel_mini.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	painel_mini.grow_vertical = Control.GROW_DIRECTION_BEGIN
	painel_mini.position = Vector2(-6, -26)
	painel_mini.modulate = Color(1, 1, 1, 0.5)
	painel_mini.add_child(_keycap("TAB"))
	painel_mini.add_child(_make_label("controles", 8, Color(1, 1, 1, 0.8), 2, "small"))
	root.add_child(painel_mini)

	obj_label = _make_label("", 24, Color(1.0, 0.85, 0.5), 6, "display")
	obj_label.set_anchors_preset(Control.PRESET_CENTER)
	obj_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	obj_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	obj_label.position = Vector2(0, -70)
	obj_label.visible = false
	root.add_child(obj_label)

	toast_chip = PanelContainer.new()
	toast_chip.add_theme_stylebox_override("panel", _panel_style("res://assets/ui/panel_slate.png", 10, 14, 6))
	toast_chip.anchor_left = 0.5
	toast_chip.anchor_right = 0.5
	toast_chip.anchor_top = 1.0
	toast_chip.anchor_bottom = 1.0
	toast_chip.offset_top = -68
	toast_chip.offset_bottom = -38
	toast_chip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_label = _make_label("", 16, Color(1.0, 0.92, 0.75), 0, "bold")
	toast_chip.add_child(toast_label)
	toast_chip.visible = false
	root.add_child(toast_chip)

func toast(chave: String, txt: String) -> void:
	if toasts_shown.has(chave):
		return
	toasts_shown[chave] = true
	toast_label.text = txt
	toast_chip.visible = true
	toast_chip.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(toast_chip, "modulate:a", 1.0, 0.25)
	tw.tween_interval(3.2)
	tw.tween_property(toast_chip, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func(): toast_chip.visible = false)

func _center_box(layer: CanvasLayer) -> VBoxContainer:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(box)
	return box

func _build_title() -> void:
	title_layer = CanvasLayer.new()
	title_layer.layer = 10
	add_child(title_layer)

	var dio := Node2D.new()
	title_layer.add_child(dio)
	var fav_tex: Texture2D = load("res://assets/sprites/favela_strip.png")
	var camadas := [
		[0.5, 342.0, Color(0.4, 0.38, 0.52), -140.0],
		[0.56, 338.0, Color(0.62, 0.58, 0.72), -40.0],
		[0.62, 334.0, Color.WHITE, 40.0],
	]
	for cam in camadas:
		var esc: float = cam[0]
		var passo := 1000.0 * esc - 30.0
		var x := cam[3] as float
		while x < 700.0 + passo:
			var casa := Sprite2D.new()
			casa.texture = fav_tex
			casa.scale = Vector2(esc, esc)
			casa.position = Vector2(x + passo / 2.0, cam[1])
			casa.modulate = cam[2]
			dio.add_child(casa)
			x += passo
	var beto := Sprite2D.new()
	beto.texture = load("res://assets/sprites/gari/Idle.png")
	beto.hframes = 11
	beto.scale = Vector2(1.4, 1.4)
	beto.position = Vector2(556, 262)
	dio.add_child(beto)
	var btw := beto.create_tween().set_loops()
	btw.tween_interval(0.09)
	btw.tween_callback(func(): beto.frame = (beto.frame + 1) % 11)
	var barra := Polygon2D.new()
	barra.polygon = PackedVector2Array([Vector2(0, 344), Vector2(640, 344), Vector2(640, 360), Vector2(0, 360)])
	barra.color = Color(0.08, 0.07, 0.12)
	dio.add_child(barra)
	_make_bunting(dio, Vector2(-16, 34), Vector2(214, 22))
	_make_bunting(dio, Vector2(426, 22), Vector2(656, 34))

	var ods := _make_label("ODS 11 e ODS 12 · cuide da sua cidade · um jogo de Gabriel Cruz Méta", 8, Color(1, 1, 1, 0.6), 0, "small")
	ods.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ods.offset_top = -14
	title_layer.add_child(ods)

	var box := _center_box(title_layer)
	box.add_child(_make_label("FAXINA TURBO", 48, Color("ff8021"), 8, "display"))
	box.add_child(_make_label("o lixo é o seu combustível", 16, Color("cfeffc")))
	box.add_child(_make_label(" ", 4))
	menu_buttons.clear()
	for entry in ["JOGAR", "FASES", "CRÉDITOS", "SAIR"]:
		var b := PanelContainer.new()
		b.custom_minimum_size = Vector2(190, 36)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var lb := _make_label(entry, 16, Color.WHITE, 0, "bold")
		b.add_child(lb)
		box.add_child(b)
		menu_buttons.append(b)
	_update_menu()

func _update_menu() -> void:
	if menu_pulse != null and menu_pulse.is_valid():
		menu_pulse.kill()
	for i in menu_buttons.size():
		var b: PanelContainer = menu_buttons[i]
		var lb: Label = b.get_child(0)
		if i == menu_index:
			b.add_theme_stylebox_override("panel", _panel_style("res://assets/ui/bar_red.png", 12, 10, 6))
			lb.text = "» %s «" % lb.text.replace("» ", "").replace(" «", "")
			lb.add_theme_color_override("font_color", Color.WHITE)
			menu_pulse = b.create_tween().set_loops()
			menu_pulse.tween_property(b, "modulate", Color(1.16, 1.14, 1.05), 0.45).set_trans(Tween.TRANS_SINE)
			menu_pulse.tween_property(b, "modulate", Color.WHITE, 0.45).set_trans(Tween.TRANS_SINE)
		else:
			b.add_theme_stylebox_override("panel", _panel_style("res://assets/ui/bar_gray.png", 12, 10, 6))
			lb.text = lb.text.replace("» ", "").replace(" «", "")
			lb.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
			b.modulate = Color.WHITE

func _menu_activate() -> void:
	match menu_index:
		0:
			level_index = 0
			_wipe_to(0, true)
		1:
			state = State.LEVELS
			_refresh_levels_menu()
			_show_state()
		2:
			state = State.CREDITS
			_show_state()
		3:
			get_tree().quit()

func _build_levels_menu() -> void:
	levels_layer = CanvasLayer.new()
	levels_layer.layer = 10
	add_child(levels_layer)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.07, 0.12, 0.85)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	levels_layer.add_child(shade)
	var titulo := _make_label("FASES", 28, Color("ff8021"), 6, "display")
	titulo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	titulo.position = Vector2(-60, 10)
	titulo.size = Vector2(120, 34)
	levels_layer.add_child(titulo)
	var clip := Control.new()
	clip.position = Vector2(120, 52)
	clip.size = Vector2(400, 296)
	clip.clip_contents = true
	levels_layer.add_child(clip)
	levels_box = VBoxContainer.new()
	levels_box.add_theme_constant_override("separation", 4)
	levels_box.position = Vector2(0, 0)
	clip.add_child(levels_box)
	level_buttons.clear()
	for i in Levels.LEVELS.size():
		var b := PanelContainer.new()
		b.custom_minimum_size = Vector2(400, 30)
		var lb := _make_label("", 16, Color.WHITE, 0, "bold")
		b.add_child(lb)
		levels_box.add_child(b)
		level_buttons.append(b)
	var back := PanelContainer.new()
	back.custom_minimum_size = Vector2(400, 30)
	back.add_child(_make_label("VOLTAR", 16, Color.WHITE, 0, "bold"))
	levels_box.add_child(back)
	level_buttons.append(back)

func _refresh_levels_menu() -> void:
	if levels_pulse != null and levels_pulse.is_valid():
		levels_pulse.kill()
	for i in level_buttons.size():
		var b: PanelContainer = level_buttons[i]
		var lb: Label = b.get_child(0)
		if i < Levels.LEVELS.size():
			var best: Dictionary = session_best.get(i, {})
			var best_str := "—"
			if not best.is_empty():
				best_str = "%s  %s" % [best["rank"], _fmt_time(best["t"])]
			lb.text = "%d. %s    %s" % [i + 1, Levels.LEVELS[i]["name"], best_str]
		else:
			lb.text = "VOLTAR"
		if i == levels_index:
			lb.text = "»  " + lb.text
			b.add_theme_stylebox_override("panel", _panel_style("res://assets/ui/bar_red.png", 12, 10, 4))
			lb.add_theme_color_override("font_color", Color.WHITE)
			levels_pulse = b.create_tween().set_loops()
			levels_pulse.tween_property(b, "modulate", Color(1.22, 1.18, 1.06), 0.4).set_trans(Tween.TRANS_SINE)
			levels_pulse.tween_property(b, "modulate", Color.WHITE, 0.4).set_trans(Tween.TRANS_SINE)
		else:
			b.add_theme_stylebox_override("panel", _panel_style("res://assets/ui/bar_gray.png", 12, 10, 4))
			lb.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
			b.modulate = Color(1, 1, 1, 0.72)
	var altura_item := 34.0
	var total_h := level_buttons.size() * altura_item
	var alvo := clampf(levels_index * altura_item - 130.0, 0.0, maxf(total_h - 296.0, 0.0))
	var tw := create_tween()
	tw.tween_property(levels_box, "position:y", -alvo, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _build_result() -> void:
	result_layer = CanvasLayer.new()
	result_layer.layer = 10
	add_child(result_layer)
	result_root = Control.new()
	result_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	result_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result_layer.add_child(result_root)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.07, 0.12, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	result_root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	result_root.add_child(center)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", -6)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(stack)

	var banner := PanelContainer.new()
	banner.add_theme_stylebox_override("panel", _panel_style("res://assets/ui/banner_red.png", 12, 26, 4))
	banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	result_title = _make_label("FASE LIMPA!", 24, Color.WHITE, 3, "display")
	banner.add_child(result_title)
	stack.add_child(banner)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style("res://assets/ui/panel_cream.png", 12, 34, 20))
	stack.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)

	result_rank = _make_label("SSS", 60, Color("e5b420"), 8, "display")
	var nota := _make_label("NOTA", 16, Color(0.5, 0.42, 0.3), 0, "bold")
	result_break = []
	for k in 3:
		var linha := _make_label("", 16, Color(0.34, 0.28, 0.2), 0)
		result_break.append(linha)
	result_fact = _make_label("", 16, Color(0.85, 0.93, 1.0), 0)
	result_fact.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_fact.custom_minimum_size = Vector2(360, 0)
	result_hint = VBoxContainer.new()

	var fact_panel := PanelContainer.new()
	fact_panel.add_theme_stylebox_override("panel", _panel_style("res://assets/ui/panel_slate.png", 10, 14, 8))
	fact_panel.add_child(result_fact)

	box.add_child(nota)
	box.add_child(result_rank)
	var stars_row := HBoxContainer.new()
	stars_row.add_theme_constant_override("separation", 6)
	stars_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	result_stars = []
	for k in 3:
		var st := TextureRect.new()
		st.texture = load("res://assets/ui/estrela_vazia.png")
		st.stretch_mode = TextureRect.STRETCH_SCALE
		st.custom_minimum_size = Vector2(30, 26)
		st.pivot_offset = Vector2(15, 13)
		stars_row.add_child(st)
		result_stars.append(st)
	box.add_child(stars_row)
	for linha: Label in result_break:
		box.add_child(linha)
	box.add_child(_make_label(" ", 4))
	box.add_child(fact_panel)
	box.add_child(_make_label(" ", 4))
	box.add_child(result_hint)

func _credits_section(heading: String, names: Array) -> void:
	var h := _make_label(heading, 16, Color(1.0, 0.62, 0.25, 0.9), 3, "bold")
	h.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	credits_scroll.add_child(h)
	for n: String in names:
		var l := _make_label(n, 16, Color(1, 1, 1, 0.88), 3)
		l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		credits_scroll.add_child(l)
	var gap := _make_label(" ", 14)
	gap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	credits_scroll.add_child(gap)

func _build_credits() -> void:
	credits_layer = CanvasLayer.new()
	credits_layer.layer = 10
	add_child(credits_layer)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.07, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	credits_layer.add_child(bg)

	credits_scroll = VBoxContainer.new()
	credits_scroll.custom_minimum_size = Vector2(640, 0)
	credits_scroll.add_theme_constant_override("separation", 6)
	credits_layer.add_child(credits_scroll)

	var t1 := _make_label("FAXINA TURBO", 40, Color("ff8021"), 8, "display")
	t1.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	credits_scroll.add_child(t1)
	var t2 := _make_label("VILA MARÉ ESTÁ LIMPA!", 20, Color("7ce8a8"), 4, "display")
	t2.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	credits_scroll.add_child(t2)
	var gap0 := _make_label(" ", 20)
	gap0.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	credits_scroll.add_child(gap0)

	_credits_section("DIREÇÃO, DESIGN E PROGRAMAÇÃO", ["GABRIEL CRUZ MÉTA"])
	_credits_section("HISTÓRIA", ["GABRIEL CRUZ MÉTA"])
	_credits_section("ARTE", [
		"Kenney (kenney.nl) · pacotes CC0",
		"Pixel Frog · Pixel Adventure (CC0)",
		"Eduardo Martinelli · casario (CC0)",
		"ansimuz · Magic Cliffs (CC0)",
		"software_atelier · City Tileset (CC0)",
		"Tuomo Untinen · palmeira (CC-BY 3.0)",
		"BeamedEighth · SimpleKeys (teclas)",
	])
	_credits_section("FONTES", ["Pixelify Sans (OFL)", "Pixel Operator (CC0)"])
	_credits_section("SONS", ["Kenney · Interface e Impact Sounds (CC0)"])
	_credits_section("FEITO COM", ["Godot Engine 4"])
	_credits_section("REFERÊNCIAS", ["Celeste · Dustforce", "Neon White · Super Meat Boy"])
	_credits_section("ODS 11 · ODS 12", ["cuide da sua cidade"])
	_credits_section("AGRADECIMENTOS", ["Seu Tonho", "e você, que jogou!"])
	var fim := _make_label("OBRIGADO POR JOGAR!", 24, Color.WHITE, 5, "display")
	fim.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	credits_scroll.add_child(fim)

	credits_hint = _make_label("ENTER volta ao título", 16, Color(1, 1, 1, 0.5), 3)
	credits_hint.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	credits_hint.position = Vector2(-190, 8)
	credits_hint.size = Vector2(180, 20)
	credits_layer.add_child(credits_hint)

	var walker := Sprite2D.new()
	walker.texture = load("res://assets/sprites/gari/Run.png")
	walker.hframes = 12
	walker.scale = Vector2(1.6, 1.6)
	walker.position = Vector2(-40, 336)
	credits_layer.add_child(walker)
	var tw := walker.create_tween().set_loops()
	tw.tween_property(walker, "position:x", 700.0, 8.0)
	tw.tween_callback(func(): walker.position.x = -40)
	var tw2 := walker.create_tween().set_loops()
	tw2.tween_interval(0.06)
	tw2.tween_callback(func(): walker.frame = (walker.frame + 1) % 12)

func _start_credits_scroll() -> void:
	if credits_tween != null and credits_tween.is_valid():
		credits_tween.kill()
	var h := credits_scroll.get_combined_minimum_size().y
	credits_scroll.position = Vector2(0, 380)
	credits_tween = credits_scroll.create_tween().set_loops()
	credits_tween.tween_property(credits_scroll, "position:y", -h - 30.0, (h + 420.0) / 42.0)
	credits_tween.tween_interval(1.2)
	credits_tween.tween_callback(func(): credits_scroll.position = Vector2(0, 380))
	credits_tween.tween_interval(0.4)

func _show_state() -> void:
	title_layer.visible = state == State.TITLE
	levels_layer.visible = state == State.LEVELS
	death_layer.visible = state == State.DEAD
	result_layer.visible = state == State.RESULT
	var was_credits := credits_layer.visible
	credits_layer.visible = state == State.CREDITS
	hud_layer.visible = state == State.PLAYING or state == State.RESULT
	if level_root != null:
		level_root.visible = state == State.PLAYING or state == State.RESULT
	if (state == State.TITLE or state == State.LEVELS) and sky_gradient != null:
		sky_gradient.set_color(0, Color("35548a"))
		sky_gradient.set_color(1, Color("f2a95c"))
	if state == State.CREDITS and not was_credits:
		_start_credits_scroll()

func _shot(file_name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png("user://" + file_name)

func _run_selftest() -> void:
	await get_tree().create_timer(0.5).timeout
	_shot("shot_1_title.png")
	for i in Levels.LEVELS.size():
		level_index = i
		build_level(i)
		await get_tree().create_timer(0.35).timeout
		_shot("shot_lv%d.png" % i)
	level_index = 0
	build_level(0, true)
	await get_tree().create_timer(2.6).timeout
	_shot("shot_truck.png")
	_skip_intro()
	await get_tree().create_timer(0.3).timeout
	_on_finish(player)
	await get_tree().create_timer(0.5).timeout
	_shot("shot_result.png")
	state = State.CREDITS
	_show_state()
	await get_tree().create_timer(3.0).timeout
	_shot("shot_credits.png")
	get_tree().quit()
