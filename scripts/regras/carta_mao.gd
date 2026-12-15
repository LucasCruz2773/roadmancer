class_name CartaMao
extends RefCounted
## Uma carta do baralho de uma run (na mão, no baralho ou na estrada).
## `id` aponta para Cartas.CARTAS; a edição e a melhoria da Feira (+50% nos números) ficam aqui.

var uid := 0
var id := ""
var edicao := "" ## "", "dourada", "encantada", "estelar" ou "amaldicoada"
var melhorada := false


func _init(p_id := "", p_uid := 0) -> void:
	id = p_id
	uid = p_uid


func tipo() -> int:
	return Cartas.tipo(id)


func nome() -> String:
	return Cartas.nome(id)


func copia() -> CartaMao:
	var c := CartaMao.new(id, uid)
	c.edicao = edicao
	c.melhorada = melhorada
	return c


func para_dict() -> Dictionary:
	return {"uid": uid, "id": id, "edicao": edicao, "melhorada": melhorada}


static func de_dict(d: Dictionary) -> CartaMao:
	var c := CartaMao.new(String(d.get("id", "")), int(d.get("uid", 0)))
	c.edicao = String(d.get("edicao", ""))
	c.melhorada = bool(d.get("melhorada", false))
	return c


func _to_string() -> String:
	return "%s#%d%s%s" % [id, uid, ("+" if melhorada else ""), ("(" + edicao + ")" if edicao != "" else "")]
