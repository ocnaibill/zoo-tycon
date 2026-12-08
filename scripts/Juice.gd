class_name Juice
extends RefCounted
## Pequenos efeitos de "game feel" reutilizáveis: pop/punch de escala, tremor, ícones que
## flutuam ou voam, rajadas de partículas e chuva de pétalas. Os efeitos que passam por
## cima da interface são desenhados na [member camada] (definida pela cena da fase).
## Tudo respeita [method Preferencias.reduzir_movimento].

## Camada de efeitos em tela cheia, acima do mapa e dos painéis.
static var camada: Control


static func _reduzido() -> bool:
	return Preferencias.reduzir_movimento()


static func _camada_valida() -> bool:
	return camada != null and is_instance_valid(camada)


static func tex(nome: String) -> Texture2D:
	var caminho := "res://assets/art/fx/%s.png" % nome
	return load(caminho) as Texture2D if ResourceLoader.exists(caminho) else null


## Converte uma posição global (canvas) para a coordenada local da camada.
static func _local(global: Vector2) -> Vector2:
	if not _camada_valida():
		return global
	return camada.get_global_transform_with_canvas().affine_inverse() * global


## Centro de um Control em coordenadas globais de canvas.
static func centro(c: Control) -> Vector2:
	return c.get_global_transform_with_canvas() * (c.size / 2.0)


# ------------------------------------------------------------ escala

## "Punch": cresce rápido e volta com mola. Bom para números e botões.
static func punch(alvo: Control, forca := 0.18, duracao := 0.35) -> void:
	if alvo == null or not is_instance_valid(alvo):
		return
	alvo.pivot_offset = alvo.size / 2.0
	var f := forca * 0.4 if _reduzido() else forca
	var t := alvo.create_tween()
	t.tween_property(alvo, "scale", Vector2.ONE * (1.0 + f), duracao * 0.3) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(alvo, "scale", Vector2.ONE, duracao * 0.7) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Squash-and-stretch a partir da base (aparecer, plantar, pousar).
static func brotar(alvo: Control, duracao := 0.5) -> void:
	if alvo == null:
		return
	alvo.pivot_offset = Vector2(alvo.size.x / 2.0, alvo.size.y)
	alvo.scale = Vector2(0.8, 0.8) if _reduzido() else Vector2(1.35, 0.2)
	var t := alvo.create_tween()
	if not _reduzido():
		t.tween_property(alvo, "scale", Vector2(0.85, 1.2), duracao * 0.35) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(alvo, "scale", Vector2.ONE, duracao * 0.65) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Treme a posição e volta exatamente ao ponto de partida.
static func tremer(alvo: Control, intensidade := 4.0, duracao := 0.25) -> void:
	if alvo == null or _reduzido():
		return
	var origem := alvo.position
	var t := alvo.create_tween()
	var passos := 6
	for i in passos:
		var queda := 1.0 - float(i) / passos
		var desvio := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * intensidade * queda
		t.tween_property(alvo, "position", origem + desvio, duracao / passos)
	t.tween_property(alvo, "position", origem, duracao / passos)


# ------------------------------------------------------------ ícones

static func _novo_icone(textura: Texture2D, escala: float) -> TextureRect:
	var icone := TextureRect.new()
	icone.texture = textura
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.size = textura.get_size() * escala
	icone.pivot_offset = icone.size / 2.0
	return icone


## Ícone que sobe e some (coração, moeda, gota...). Posição global.
static func flutuar(textura: Texture2D, pos_global: Vector2, escala := 3.0, subida := 34.0, duracao := 1.0) -> void:
	if not _camada_valida() or textura == null:
		return
	var icone := _novo_icone(textura, escala)
	camada.add_child(icone)
	icone.position = _local(pos_global) - icone.size / 2.0
	icone.scale = Vector2.ONE * 0.2
	var t := icone.create_tween().set_parallel()
	t.tween_property(icone, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(icone, "position:y", icone.position.y - subida, duracao).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_property(icone, "modulate:a", 0.0, duracao * 0.4).set_delay(duracao * 0.6)
	t.chain().tween_callback(icone.queue_free)


## Texto curto que sobe e some (ex.: "+$78"). Posição global.
static func texto_flutuante(texto: String, pos_global: Vector2, cor: Color, tamanho := 20) -> void:
	if not _camada_valida():
		return
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_color", cor)
	rotulo.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.05))
	rotulo.add_theme_constant_override("outline_size", 5)
	var negrito := load("res://assets/fonts/AtkinsonHyperlegible-Bold.ttf") as FontFile
	if negrito != null:
		rotulo.add_theme_font_override("font", negrito)
	camada.add_child(rotulo)
	rotulo.reset_size()
	rotulo.position = _local(pos_global) - rotulo.size / 2.0
	var t := rotulo.create_tween().set_parallel()
	t.tween_property(rotulo, "position:y", rotulo.position.y - 30.0, 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(rotulo, "modulate:a", 0.0, 0.4).set_delay(0.75)
	t.chain().tween_callback(rotulo.queue_free)


## Ícone que voa em arco de um ponto a outro (posições globais).
static func voar(textura: Texture2D, de_global: Vector2, para_global: Vector2, ao_chegar := Callable(),
		escala := 1.0, duracao := 0.55, atraso := 0.0) -> void:
	if not _camada_valida() or textura == null:
		if ao_chegar.is_valid():
			ao_chegar.call()
		return
	var icone := _novo_icone(textura, escala)
	camada.add_child(icone)
	var de := _local(de_global) - icone.size / 2.0
	var para := _local(para_global) - icone.size / 2.0
	var altura := minf(120.0, de.distance_to(para) * 0.35) + 20.0
	icone.position = de
	icone.visible = atraso <= 0.0
	var t := icone.create_tween()
	if atraso > 0.0:
		t.tween_interval(atraso)
		t.tween_callback(func() -> void: icone.visible = true)
	var mover := func(p: float) -> void:
		var pos := de.lerp(para, p)
		pos.y -= sin(p * PI) * altura
		icone.position = pos
		icone.scale = Vector2.ONE * (1.0 + sin(p * PI) * 0.35)
	var chegar := func() -> void:
		if ao_chegar.is_valid():
			ao_chegar.call()
		icone.queue_free()
	t.tween_method(mover, 0.0, 1.0, duracao).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(chegar)


# ------------------------------------------------------------ partículas

## Rajada única de partículas (poeira, folhas, moedas) num ponto global.
static func rajada(textura: String, pos_global: Vector2, quantidade := 12, velocidade := 120.0,
		gravidade := 260.0, escala := 2.0, vida := 0.8, quadros := 1) -> void:
	if not _camada_valida():
		return
	var t := tex(textura)
	if t == null:
		return
	var p := CPUParticles2D.new()
	p.texture = t
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = maxi(1, quantidade / 3 if _reduzido() else quantidade)
	p.lifetime = vida
	p.direction = Vector2.UP
	p.spread = 75.0
	p.initial_velocity_min = velocidade * 0.5
	p.initial_velocity_max = velocidade
	p.gravity = Vector2(0, gravidade)
	p.scale_amount_min = escala * 0.7
	p.scale_amount_max = escala * 1.1
	p.angular_velocity_min = -180.0
	p.angular_velocity_max = 180.0
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(0.7, 1))
	curva.add_point(Vector2(1, 0))
	p.scale_amount_curve = curva
	if quadros > 1:
		# folha de animação: cada partícula percorre os quadros (ex.: folha girando)
		var m := CanvasItemMaterial.new()
		m.particles_animation = true
		m.particles_anim_h_frames = quadros
		m.particles_anim_v_frames = 1
		m.particles_anim_loop = true
		p.material = m
		p.anim_speed_min = 1.5
		p.anim_speed_max = 3.0
		p.anim_offset_max = 1.0
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	camada.add_child(p)
	p.position = _local(pos_global)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Toca uma vez uma folha de animação horizontal (poeira, fumaça) num ponto global.
static func animacao_unica(textura: String, quadros: int, pos_global: Vector2, escala := 3.0, fps := 16.0) -> void:
	if not _camada_valida():
		return
	var t := tex(textura)
	if t == null or quadros < 1:
		return
	var tam := Vector2(t.get_width() / quadros, t.get_height())
	var atlas := AtlasTexture.new()
	atlas.atlas = t
	atlas.region = Rect2(Vector2.ZERO, tam)
	var sprite := _novo_icone(atlas, escala)
	camada.add_child(sprite)
	sprite.position = _local(pos_global) - sprite.size / 2.0
	var tw := sprite.create_tween()
	tw.tween_method(func(q: int) -> void: atlas.region = Rect2(q * tam.x, 0, tam.x, tam.y),
		0, quadros - 1, quadros / fps)
	tw.tween_callback(sprite.queue_free)


## Chuva de pétalas de ipê pela tela toda (vitória).
static func chuva_de_petalas(duracao := 3.5) -> void:
	if not _camada_valida():
		return
	var t := tex("petala")
	if t == null:
		return
	var largura := camada.size.x
	var p := CPUParticles2D.new()
	p.texture = t
	p.amount = 20 if _reduzido() else 90
	p.lifetime = 4.5
	p.one_shot = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(largura / 2.0, 4.0)
	p.direction = Vector2.DOWN
	p.spread = 25.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 110.0
	p.gravity = Vector2(18.0, 40.0)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 3.5
	p.angular_velocity_min = -200.0
	p.angular_velocity_max = 200.0
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.position = Vector2(largura / 2.0, -12.0)
	camada.add_child(p)
	var tw := p.create_tween()
	tw.tween_interval(duracao)
	tw.tween_callback(func() -> void: p.emitting = false)
	tw.tween_interval(5.0)
	tw.tween_callback(p.queue_free)
