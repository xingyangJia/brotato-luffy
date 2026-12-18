extends "res://weapons/melee/melee_weapon.gd"

const STYLE = preload("res://mods-unpacked/StrawHat-Luffy/content/zoro/sword_style.gd")

export(int, "Swift", "Heavy") var sword_style: int = STYLE.Style.SWIFT

onready var _blade: Sprite = $Sprite

var _battle: Node
var _art: Sprite
var _offhand: Sprite
var _last_primary := -1


func _ready() -> void:
	if not STYLE.can_use(player_index):
		set_process(false)
		return
	_hitbox.connect("hit_something", self, "_on_sword_hit")
	_art = _new_blade()
	_blade.self_modulate.a = 0.0
	if sword_style == STYLE.Style.HEAVY:
		_offhand = _new_blade()
		_offhand.show_behind_parent = true


func _new_blade() -> Sprite:
	var art := Sprite.new()
	art.texture = _blade.texture
	art.centered = _blade.centered
	art.offset = _blade.offset
	_blade.add_child(art)
	return art


func _process(_delta: float) -> void:
	if not is_instance_valid(_battle):
		var scene := get_tree().current_scene
		_battle = scene.get_node_or_null(STYLE.NODE) if is_instance_valid(scene) else null
	var full: bool = is_instance_valid(_battle) and _battle.is_charged(sword_style)
	_art.flip_v = _blade.flip_v
	_art.flip_h = _blade.flip_h
	var charge_color := Color("ffe2ac") if sword_style == STYLE.Style.HEAVY else Color("d6ffef")
	_art.modulate = charge_color if full else Color.white
	if _offhand != null:
		_offhand.flip_v = _blade.flip_v
		_offhand.flip_h = _blade.flip_h
		_offhand.position = Vector2(-8.0, -9.0 if _blade.flip_v else 9.0)
		_offhand.modulate = Color("edc481") if full else Color("afaaac")


func _on_sword_hit(target: Node, damage_dealt: int) -> void:
	if not target is Enemy or damage_dealt <= 0 or not RunData.strawhat_combat_active():
		return
	var strike_id: int = _hitbox.player_attack_id
	if strike_id == _last_primary or not is_instance_valid(_battle):
		return
	_last_primary = strike_id
	_battle.on_primary(self, target, _hitbox.damage)
