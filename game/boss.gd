class_name BossGolem
extends Node2D

const HP_MAX := 8

var game: Node2D
var jogador: PlayerBody
var hp := HP_MAX
var fase := 1
var estado := "intro"
var exposto := false
var hit_cd := 0.0
var corpo: Node2D
var partes: Array = []
var core: Sprite2D
var olho_l: Sprite2D
var olho_r: Sprite2D
var braco_l: Node2D
var braco_r: Node2D
var cone: Polygon2D
var alerta: Label
var chao_y := 0.0
var arena_w := 1260.0
var sacos: Array = []
var facing := -1

func _ready() -> void:
	corpo = Node2D.new()
	add_child(corpo)

	var pelvis := Sprite2D.new()
	pelvis.texture = load("res://assets/sprites/crate.png")
	pelvis.scale = Vector2(2, 2)
	pelvis.position = Vector2(0, -18)
	pelvis.self_modulate = Color(0.75, 0.7, 0.6)
	corpo.add_child(pelvis)

	core = Sprite2D.new()
	core.texture = game._soft_circle(48, 0.4)
	core.modulate = Color(0.32, 0.9, 0.91, 0.9)
	core.position = Vector2(0, -52)
	corpo.add_child(core)
	var ctw := core.create_tween().set_loops()
	ctw.tween_property(core, "scale", Vector2(0.9, 0.9), 0.8).set_trans(Tween.TRANS_SINE)
	ctw.tween_property(core, "scale", Vector2(1.1, 1.1), 0.8).set_trans(Tween.TRANS_SINE)

	var torso1 := Sprite2D.new()
	torso1.texture = load("res://assets/sprites/trash.png")
	torso1.scale = Vector2(3.4, 2.6)
	torso1.position = Vector2(0, -42)
	corpo.add_child(torso1)
	var torso2 := Sprite2D.new()
	torso2.texture = load("res://assets/sprites/trash.png")
	torso2.scale = Vector2(2.9, 2.3)
	torso2.position = Vector2(0, -62)
	torso2.self_modulate = Color(1.12, 1.12, 1.12)
	corpo.add_child(torso2)

	var cabeca := Sprite2D.new()
	cabeca.texture = load("res://assets/sprites/trash.png")
	cabeca.scale = Vector2(1.8, 1.5)
	cabeca.position = Vector2(0, -84)
	corpo.add_child(cabeca)

	cone = Polygon2D.new()
	cone.polygon = PackedVector2Array([Vector2(-9, 0), Vector2(9, 0), Vector2(0, -15)])
	cone.color = Color("ff7b39")
	cone.position = Vector2(2, -92)
	cone.rotation = 0.22
	corpo.add_child(cone)

	olho_l = Sprite2D.new()
	olho_l.texture = game._soft_circle(14, 0.6)
	olho_l.modulate = Color(1.0, 0.76, 0.3)
	olho_l.position = Vector2(-8, -84)
	corpo.add_child(olho_l)
	olho_r = olho_l.duplicate()
	olho_r.position = Vector2(8, -84)
	corpo.add_child(olho_r)

	braco_l = _fazer_braco(-1)
	braco_r = _fazer_braco(1)

	partes = [pelvis, torso1, torso2, cabeca, cone, olho_l, olho_r, braco_l, braco_r]

	var idle := corpo.create_tween().set_loops()
	idle.tween_property(corpo, "scale", Vector2(1.03, 0.97), 1.2).set_trans(Tween.TRANS_SINE)
	idle.tween_property(corpo, "scale", Vector2(0.97, 1.03), 1.2).set_trans(Tween.TRANS_SINE)

	var hurt := Area2D.new()
	var shape := CollisionShape2D.new()
	var caps := RectangleShape2D.new()
	caps.size = Vector2(64, 88)
	shape.shape = caps
	shape.position = Vector2(0, -44)
	hurt.add_child(shape)
	add_child(hurt)
	hurt.body_entered.connect(_contato)

	alerta = game._make_label("!", 26, Color(0.32, 0.9, 0.91), 5, "display")
	alerta.position = Vector2(-8, -132)
	alerta.visible = false
	add_child(alerta)
	var atw := create_tween().set_loops()
	atw.tween_property(alerta, "position:y", -138.0, 0.25).set_trans(Tween.TRANS_SINE)
	atw.tween_property(alerta, "position:y", -128.0, 0.25).set_trans(Tween.TRANS_SINE)

func _fazer_braco(lado: int) -> Node2D:
	var pivo := Node2D.new()
	pivo.position = Vector2(lado * 28, -60)
	var ombro := Sprite2D.new()
	ombro.texture = load("res://assets/sprites/crate.png")
	ombro.position = Vector2(lado * 10, 8)
	ombro.scale = Vector2(0.9, 0.9)
	pivo.add_child(ombro)
	var punho := Sprite2D.new()
	punho.texture = load("res://assets/sprites/crate.png")
	punho.position = Vector2(lado * 22, 22)
	punho.scale = Vector2(1.15, 1.15)
	punho.self_modulate = Color(0.85, 0.8, 0.7)
	pivo.add_child(punho)
	corpo.add_child(pivo)
	return pivo

func iniciar() -> void:
	_rotina()

func _physics_process(delta: float) -> void:
	hit_cd = maxf(hit_cd - delta, 0.0)
	if estado != "morto" and estado != "intro" and jogador != null:
		var alvo := -1 if jogador.global_position.x < global_position.x else 1
		if alvo != facing and estado == "idle":
			facing = alvo
	for i in range(sacos.size() - 1, -1, -1):
		var s: Dictionary = sacos[i]
		if not is_instance_valid(s["node"]):
			sacos.remove_at(i)
			continue
		s["vel"] = s["vel"] + Vector2(0, 700.0 * delta)
		s["node"].global_position += s["vel"] * delta
		s["node"].rotation += 4.0 * delta
		if s["node"].global_position.y >= chao_y - 8.0:
			_saco_pousa(s["node"])
			sacos.remove_at(i)

func _rotina() -> void:
	await _intro()
	var padrao_i := 0
	while hp > 0 and estado != "morto":
		estado = "idle"
		exposto = false
		await get_tree().create_timer([1.0, 0.7, 0.5][fase - 1]).timeout
		if estado == "morto":
			break
		var padrao: Array = [["toss", "slam"], ["toss", "slam", "hop"], ["tantrum", "toss"]][fase - 1]
		var move: String = padrao[padrao_i % padrao.size()]
		padrao_i += 1
		match move:
			"toss":
				await _toss()
			"slam":
				await _slam()
			"hop":
				await _hop()
			"tantrum":
				await _tantrum()

func _intro() -> void:
	estado = "intro"
	corpo.scale = Vector2(0.1, 0.1)
	var tw := create_tween()
	tw.tween_property(corpo, "scale", Vector2(1, 1), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	game.play_sfx("land")
	game.spawn_dust(global_position)
	await tw.finished
	_flash_olhos(2)
	game.show_boss_card("O MONSTRO DE LIXO")
	game.boss_hp_show(hp)
	await get_tree().create_timer(1.4).timeout

func _flash_olhos(vezes: int) -> void:
	var tw := create_tween()
	for k in vezes:
		tw.tween_callback(func():
			olho_l.modulate = Color.WHITE
			olho_r.modulate = Color.WHITE)
		tw.tween_interval(0.08)
		tw.tween_callback(func():
			var c := Color(1.0, 0.76, 0.3) if fase < 2 else Color(1.0, 0.62, 0.24)
			olho_l.modulate = c
			olho_r.modulate = c)
		tw.tween_interval(0.08)

func _expor(dur: float) -> void:
	exposto = true
	alerta.visible = true
	game.toast("boss_nucleo", "AGORA! Dá DASH no coração ciano dele!")
	core.modulate = Color(0.32, 0.9, 0.91, 1.0)
	core.scale = Vector2(1.5, 1.5)
	var tw := create_tween()
	tw.tween_property(core, "scale", Vector2(1.15, 1.15), dur)
	await get_tree().create_timer(dur).timeout
	exposto = false
	alerta.visible = false

func _toss() -> void:
	estado = "toss"
	var lean := create_tween()
	lean.tween_property(corpo, "rotation", -0.14 * facing, 0.2)
	lean.parallel().tween_property(braco_r, "rotation", -2.1, 0.25)
	_flash_olhos(2)
	await get_tree().create_timer(0.5).timeout
	if estado == "morto":
		return
	var n := 3 + (1 if fase >= 2 else 0)
	for k in n:
		_jogar_saco()
		await get_tree().create_timer(0.2).timeout
		if estado == "morto":
			return
	var volta := create_tween()
	volta.tween_property(corpo, "rotation", 0.1 * facing, 0.15)
	volta.parallel().tween_property(braco_r, "rotation", 0.0, 0.2)
	volta.tween_property(corpo, "rotation", 0.0, 0.2)
	await _expor(0.8)

func _jogar_saco() -> void:
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/trash.png")
	s.global_position = global_position + Vector2(facing * 20, -70)
	game.level_root.add_child(s)
	var vx := randf_range(60.0, 220.0) * facing
	if jogador != null and randf() < 0.4:
		vx = clampf((jogador.global_position.x - global_position.x) * 1.1, -260.0, 260.0)
	sacos.append({ "node": s, "vel": Vector2(vx, randf_range(-340.0, -280.0)) })
	game.play_sfx("dash")

func _saco_pousa(node: Node2D) -> void:
	var pos: Vector2 = Vector2(node.global_position.x, chao_y - 9.0)
	node.queue_free()
	game.spawn_dust(pos)
	game.call_deferred("_make_trash", pos)

func _slam() -> void:
	estado = "slam"
	var up := create_tween()
	up.tween_property(braco_l, "rotation", -2.6, 0.4).set_trans(Tween.TRANS_QUAD)
	up.parallel().tween_property(braco_r, "rotation", 2.6, 0.4).set_trans(Tween.TRANS_QUAD)
	up.parallel().tween_property(corpo, "scale:y", 1.1, 0.4)
	await get_tree().create_timer(0.55).timeout
	if estado == "morto":
		return
	_flash_olhos(1)
	await get_tree().create_timer(0.15).timeout
	if estado == "morto":
		return
	var bate := create_tween()
	bate.tween_property(braco_l, "rotation", 0.0, 0.1).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	bate.parallel().tween_property(braco_r, "rotation", 0.0, 0.1).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	bate.parallel().tween_property(corpo, "scale:y", 0.85, 0.1)
	bate.tween_property(corpo, "scale:y", 1.0, 0.2)
	await get_tree().create_timer(0.12).timeout
	game.spawn_dust(global_position)
	game.play_sfx("land")
	if jogador != null:
		jogador.shake_time = 0.2
	_onda(1)
	_onda(-1)
	await _expor(1.2)

func _onda(dir: int) -> void:
	var area := Area2D.new()
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([Vector2(-11, 0), Vector2(11, 0), Vector2(7, -14), Vector2(-7, -14)])
	poly.color = Color("c8b36a")
	area.add_child(poly)
	var rim := Polygon2D.new()
	rim.polygon = PackedVector2Array([Vector2(-11, 0), Vector2(11, 0), Vector2(11, -3), Vector2(-11, -3)])
	rim.color = Color("ff7b39")
	area.add_child(rim)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(20, 14)
	shape.shape = rect
	shape.position = Vector2(0, -7)
	area.add_child(shape)
	area.global_position = Vector2(global_position.x + dir * 40, chao_y)
	area.body_entered.connect(func(b: Node2D):
		if b == jogador:
			game.toast("boss_onda", "pule por cima da onda de choque!")
			game.damage_player(dir))
	game.level_root.add_child(area)
	var tw := area.create_tween()
	tw.tween_property(area, "global_position:x", area.global_position.x + dir * 500.0, 500.0 / 260.0)
	tw.tween_callback(area.queue_free)

func _hop() -> void:
	estado = "hop"
	for k in 3:
		var dir := signf(jogador.global_position.x - global_position.x) if jogador != null else float(facing)
		var alvo_x := clampf(global_position.x + dir * 90.0, 100.0, arena_w - 100.0)
		var sq := create_tween()
		sq.tween_property(corpo, "scale:y", 0.8, 0.12)
		await sq.finished
		var pulo := create_tween().set_parallel()
		pulo.tween_property(self, "global_position:x", alvo_x, 0.35)
		var meio := create_tween()
		meio.tween_property(self, "global_position:y", global_position.y - 60.0, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		meio.tween_property(self, "global_position:y", chao_y, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		meio.parallel().tween_property(corpo, "scale:y", 1.0, 0.2)
		await meio.finished
		game.spawn_dust(global_position)
		if estado == "morto":
			return
	var crouch := create_tween()
	crouch.tween_property(corpo, "scale:y", 0.7, 0.3)
	_flash_olhos(3)
	await get_tree().create_timer(0.5).timeout
	if estado == "morto":
		return
	var sombra := Sprite2D.new()
	sombra.texture = game._soft_circle(40, 0.5)
	sombra.modulate = Color(0, 0, 0, 0.4)
	sombra.scale = Vector2(0.4, 0.2)
	sombra.global_position = Vector2(global_position.x, chao_y + 4)
	game.level_root.add_child(sombra)
	var sobe := create_tween()
	sobe.tween_property(self, "global_position:y", global_position.y - 450.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	sobe.parallel().tween_property(corpo, "scale:y", 1.1, 0.3)
	var alvo := global_position.x
	for k in 11:
		await get_tree().create_timer(0.05).timeout
		if jogador != null:
			alvo = lerpf(alvo, jogador.global_position.x, 0.4)
		sombra.global_position.x = alvo
		sombra.scale = sombra.scale.lerp(Vector2(1.6, 0.7), 0.15)
	sombra.modulate = Color(1, 1, 1, 0.6)
	await get_tree().create_timer(0.35).timeout
	if estado == "morto":
		sombra.queue_free()
		return
	global_position.x = clampf(alvo, 100.0, arena_w - 100.0)
	var desce := create_tween()
	desce.tween_property(self, "global_position:y", chao_y, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await desce.finished
	sombra.queue_free()
	game.spawn_dust(global_position)
	game.play_sfx("land")
	if jogador != null:
		jogador.shake_time = 0.3
	_onda(1)
	_onda(-1)
	await _expor(1.5)

func _tantrum() -> void:
	estado = "tantrum"
	_flash_olhos(4)
	await get_tree().create_timer(0.6).timeout
	if estado == "morto":
		return
	var giro := corpo.create_tween().set_loops()
	giro.tween_property(corpo, "rotation", 0.35, 0.1)
	giro.tween_property(corpo, "rotation", -0.35, 0.1)
	var t := 0.0
	var joga := 0.0
	while t < 2.5 and estado != "morto":
		await get_tree().create_timer(0.05).timeout
		t += 0.05
		joga += 0.05
		if jogador != null:
			var dir := signf(jogador.global_position.x - global_position.x)
			global_position.x = clampf(global_position.x + dir * 120.0 * 0.05, 100.0, arena_w - 100.0)
		if joga >= 0.5:
			joga = 0.0
			_jogar_saco()
	giro.kill()
	var wobble := corpo.create_tween()
	wobble.tween_property(corpo, "rotation", 0.17, 0.15)
	wobble.tween_property(corpo, "rotation", -0.12, 0.15)
	wobble.tween_property(corpo, "rotation", 0.0, 0.2)
	await _expor(1.4)

func _contato(b: Node2D) -> void:
	if b != jogador or estado == "morto" or estado == "intro":
		return
	var speed := jogador.velocity.length()
	var dir := signf(jogador.global_position.x - global_position.x)
	if dir == 0:
		dir = -facing
	if speed >= 380.0:
		_dano(2, dir)
	elif exposto and speed >= 240.0:
		_dano(1, dir)
	else:
		game.toast("boss_armadura", "a armadura reflete! espere o coração CIANO aparecer!")
		game.damage_player(dir)

func _dano(qtd: int, dir: float) -> void:
	if hit_cd > 0.0:
		return
	hit_cd = 0.35
	hp -= qtd
	game.boss_hp_update(hp)
	game.do_hitstop(0.4 if hp <= 0 else 0.08)
	for p in partes:
		if p is CanvasItem:
			p.self_modulate = Color(3, 3, 3)
			var tw: Tween = p.create_tween()
			tw.tween_property(p, "self_modulate", Color.WHITE, 0.25)
	var rec := create_tween()
	rec.tween_property(corpo, "position:x", -dir * 10.0, 0.08)
	rec.tween_property(corpo, "position:x", 0.0, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	game.spawn_burst(global_position + Vector2(0, -50))
	game._shockwave(global_position + Vector2(0, -50))
	if jogador != null:
		jogador.knockback(Vector2(dir, 0), 260.0)
	game.play_sfx("finish")
	if hp == 5 and fase == 1:
		fase = 2
		game.do_hitstop(0.15)
		var roar := create_tween()
		roar.tween_property(corpo, "scale", Vector2(1.08, 1.08), 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if jogador != null:
			jogador.shake_time = 0.4
	elif hp == 2 and fase == 2:
		fase = 3
		game.do_hitstop(0.2)
		var pop := cone.create_tween()
		pop.tween_property(cone, "position:y", cone.position.y - 60.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		pop.parallel().tween_property(cone, "rotation", 9.4, 0.6)
		pop.tween_property(cone, "position:y", -6.0, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if hp <= 0:
		_morrer()

func _morrer() -> void:
	estado = "morto"
	exposto = false
	game._flash_transition(Color(1, 1, 1), 0.85, 0.5)
	var wob := create_tween()
	wob.tween_property(corpo, "rotation", 0.24, 0.2)
	wob.tween_property(corpo, "rotation", -0.2, 0.2)
	wob.tween_property(corpo, "rotation", 0.12, 0.2)
	wob.tween_property(corpo, "rotation", 0.0, 0.2)
	await get_tree().create_timer(1.0).timeout
	for p in partes:
		if not (p is Node2D):
			continue
		var atraso := randf_range(0.0, 0.5)
		var queda: Tween = create_tween()
		queda.tween_interval(atraso)
		queda.tween_property(p, "global_position:y", chao_y - 8.0, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		queda.tween_callback(func(): game.spawn_dust(p.global_position))
	await get_tree().create_timer(1.6).timeout
	var sobe := core.create_tween()
	core.reparent(game.level_root)
	sobe.tween_property(core, "global_position:y", core.global_position.y - 40.0, 1.0)
	sobe.parallel().tween_property(core, "scale", Vector2(2.2, 2.2), 1.0)
	await sobe.finished
	for k in 8:
		var ang := TAU * k / 8.0
		game._make_trash(core.global_position + Vector2(cos(ang), sin(ang)) * 40.0)
	game.spawn_burst(core.global_position)
	game._shockwave(core.global_position)
	if jogador != null:
		jogador.shake_time = 0.4
	core.queue_free()
	game.play_sfx("finish")
	game.boss_hp_hide()
	game._open_gates()
