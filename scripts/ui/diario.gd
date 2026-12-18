class_name Diario
extends Control
## O Diário da Jornada: o que já se conquistou na estrada. Na esquerda, os recordes (maior Luz, Covis,
## vitórias, Bosques, as Constelações descobertas); na direita, os desbloqueios da demo, cada um com o que
## pede e quanto falta; embaixo, a jornada salva (o guia, a Etapa, as Lanternas e o Ouro).

signal voltar


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Painel.titulo("DIÁRIO DA JORNADA", Estilo.F_GRANDE)
	t.position = Vector2(0, 56)
	t.size = Vector2(1920, 70)
	add_child(t)
	var caixa := Painel.caixa(40)
	caixa.position = Vector2(250, 150)
	caixa.custom_minimum_size = Vector2(1420, 0)
	add_child(caixa)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	caixa.add_child(v)
	var colunas := HBoxContainer.new()
	colunas.add_theme_constant_override("separation", 60)
	v.add_child(colunas)
	colunas.add_child(_recordes())
	colunas.add_child(_desbloqueios())
	v.add_child(Painel.filete())
	v.add_child(_jornada_salva())
	var vol := Estilo.botao("VOLTAR", Estilo.F_NORMAL)
	vol.position = Vector2((1920 - 220) * 0.5, 840)
	vol.custom_minimum_size = Vector2(220, 0)
	vol.pressed.connect(func() -> void: voltar.emit())
	add_child(vol)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		voltar.emit()
		get_viewport().set_input_as_handled()


func _recordes() -> Control:
	var p: Dictionary = Jogo.progresso
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(600, 0)
	v.add_theme_constant_override("separation", 14)
	v.add_child(Painel.titulo("Recordes", Estilo.F_MEDIA, false))
	v.add_child(Painel.linha("luz", "Maior Luz numa volta", Cartas.numero(int(p["recorde_luz"]))))
	v.add_child(Painel.linha("golpe", "Covis vencidos", str(int(p["covis"]))))
	v.add_child(Painel.linha("coroa", "Vitórias", str(int(p["vitorias"]))))
	v.add_child(Painel.linha("t_floresta", "Bosques Antigos", str(int(p["bosques"]))))
	var vistas: Dictionary = p["constelacoes"]
	v.add_child(Painel.linha("constelacao", "Constelações descobertas", "%d de %d" % [vistas.size(), Cartas.CONSTELACOES.size()]))
	var nomes := []
	for chave in Cartas.CONSTELACOES:
		if vistas.has(chave):
			nomes.append(String(Cartas.CONSTELACOES[chave]["nome"]))
	v.add_child(Painel.texto(", ".join(nomes) if not nomes.is_empty() else "Nenhuma ainda: cartas iguais lado a lado formam Constelações.",
		Estilo.F_PEQUENA, Painel.TEXTO_SUAVE))
	return v


func _desbloqueios() -> Control:
	var p: Dictionary = Jogo.progresso
	var vistas: Dictionary = p["constelacoes"]
	var itens := [
		["Corvin, o Mercador", "Vencer a Etapa 1 com a Mira", bool(p["corvin"]), -1, 0],
		["Arena, Templo e Moinho", "Vencer a Etapa 3", bool(p["arena_templo_moinho"]), -1, 0],
		["O Covil do Dragão", "Vencer 15 Covis", bool(p["dragao"]), int(p["covis"]), 15],
		["Pó de Estrela e Pacto", "Completar 3 Constelações diferentes", bool(p["po_pacto"]), vistas.size(), 3],
		["A Árvore-Mundo", "Completar o Bosque Antigo 3 vezes", bool(p["arvore"]), int(p["bosques"]), 3],
		["A Estrada Sem Fim", "Vencer o Espantalho Faminto", bool(p["estrada_sem_fim"]), -1, 0],
	]
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	v.add_child(Painel.titulo("Desbloqueios", Estilo.F_MEDIA, false))
	for it in itens:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		var ic := Estilo.icone("vence" if it[2] else "lanterna_apagada", 48)
		h.add_child(ic)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var n := Painel.texto(String(it[0]), Estilo.F_PEQUENA, Painel.OURO if it[2] else Painel.TEXTO)
		n.add_theme_font_override("font", Estilo.negrito())
		col.add_child(n)
		col.add_child(Painel.texto(String(it[1]), Estilo.F_PEQUENA, Painel.TEXTO_SUAVE))
		if int(it[4]) > 0 and not it[2]:
			col.add_child(_barra(int(it[3]), int(it[4])))
		h.add_child(col)
		v.add_child(h)
	return v


func _barra(atual: int, meta: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 24)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var w := minf(c.size.x, 420.0)
		c.draw_rect(Rect2(0, 6, w, 12), Estilo.UI_CONTORNO)
		c.draw_rect(Rect2(3, 9, w - 6, 6), Color("#2a2630"))
		c.draw_rect(Rect2(3, 9, (w - 6) * clampf(float(atual) / float(meta), 0.0, 1.0), 6), Color("#c49a45"))
		c.draw_string(Estilo.fonte(), Vector2(w + 12, 21), "%d / %d" % [mini(atual, meta), meta], HORIZONTAL_ALIGNMENT_LEFT, -1,
			20, Painel.TEXTO_SUAVE))
	return c


## A jornada salva, lida direto do arquivo (sem abrir a partida).
func _jornada_salva() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	var d: Dictionary = {}
	if Jogo.tem_jornada():
		var f := FileAccess.open(Jogo.ARQUIVO_JORNADA, FileAccess.READ)
		if f:
			var x: Variant = f.get_var()
			if x is Dictionary:
				d = x
	if d.is_empty():
		h.add_child(Estilo.icone("hud_lanterna_apagada", 64))
		var nada := Painel.texto("Nenhuma jornada em andamento. JOGAR começa uma nova.", Estilo.F_NORMAL, Painel.TEXTO_SUAVE)
		nada.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nada.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(nada)
		return h
	var guia := String(Run.GUIAS_ANTIGAS.get(String(d.get("guia", "mira")), String(d.get("guia", "mira"))))
	var retrato := SpriteUI.criar("retrato_" + guia, "parado", 2)
	h.add_child(retrato)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(Painel.titulo("Jornada em andamento", Estilo.F_NORMAL, false))
	col.add_child(Painel.texto("%s · Etapa %d de 5 · %d Lanternas · %d de Ouro · CONTINUAR volta para o começo da Etapa" % [
		String(Cartas.GUIAS.get(guia, {}).get("nome", guia)), int(d.get("etapa", 1)), int(d.get("lanternas", 0)),
		int(d.get("ouro", 0))], Estilo.F_PEQUENA))
	h.add_child(col)
	return h
