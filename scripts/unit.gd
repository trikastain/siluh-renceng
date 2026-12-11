class_name Unit
extends RefCounted

## A single combatant. Used for both the hero and enemy monsters.

var display_name: String = "Siapa"
var is_player: bool = false
var is_enemy: bool = false

var max_hp: int = 100
var hp: int = 100
var max_qi: int = 50
var qi: int = 50
var atk: int = 10
var defense: int = 5
var speed: int = 10

var level: int = 1
var exp_reward: int = 0
var gold_reward: int = 0

var enemy_id: String = ""
var sprite: String = ""
var tint: Color = Color.WHITE
var boss: bool = false
var enraged: bool = false
var element: String = "fisik"

var statuses: Dictionary = {} # id -> {"turns": int, "dmg": int}
var alive: bool = true
var guarding: bool = false

var atk_buff := 0
var def_buff := 0
var spd_buff := 0
var guard_boost := 0.0
var dodge_chance := 0.0
var buff_turns := 0

var sprite_scale: float = 1.0
var facing: int = 1


func _init(
	p_name: String = "Siapa",
	p_hp: int = 100,
	p_atk: int = 10,
	p_def: int = 5,
	p_spd: int = 10,
	p_is_player: bool = false
) -> void:
	display_name = p_name
	max_hp = p_hp
	hp = p_hp
	atk = p_atk
	defense = p_def
	speed = p_spd
	is_player = p_is_player
	qi = max_qi


func heal(amount: int) -> int:
	var before := hp
	hp = clampi(hp + amount, 0, max_hp)
	return hp - before


func restore_full() -> void:
	hp = max_hp
	qi = max_qi

func apply_buff(p_atk: int, p_def: int, p_spd: int, p_guard: float, p_dodge: float, turns: int) -> void:
	atk_buff = p_atk
	def_buff = p_def
	spd_buff = p_spd
	guard_boost = p_guard
	dodge_chance = p_dodge
	buff_turns = turns

func tick_buff() -> void:
	if buff_turns > 0:
		buff_turns -= 1
	if buff_turns == 0:
		_clear_buff()

func _clear_buff() -> void:
	atk_buff = 0
	def_buff = 0
	spd_buff = 0
	guard_boost = 0.0
	dodge_chance = 0.0


func take_damage(amount: int) -> int:
	var dmg: int = maxi(1, amount)
	hp = maxi(0, hp - dmg)
	if hp <= 0:
		alive = false
	return dmg


func add_status(id: String, turns: int, damage: int = 0) -> void:
	if turns <= 0:
		return
	if statuses.has(id) and statuses[id] is Dictionary:
		statuses[id]["turns"] = maxi(int(statuses[id].get("turns", 0)), turns)
		if damage > 0:
			statuses[id]["dmg"] = maxi(int(statuses[id].get("dmg", 0)), damage)
	else:
		statuses[id] = {"turns": turns, "dmg": damage}


func has_status(id: String) -> bool:
	return status_turns(id) > 0


func status_turns(id: String) -> int:
	if not statuses.has(id):
		return 0
	var s = statuses[id]
	if s is Dictionary:
		return int(s.get("turns", 0))
	return int(s)


func status_damage(id: String) -> int:
	if statuses.has(id) and statuses[id] is Dictionary:
		return int(statuses[id].get("dmg", 0))
	return 0


func tick_statuses() -> int:
	## Applies poison damage and decrements all status timers.
	## Returns the poison damage dealt this tick (0 if none).
	var poison_dmg := 0
	var keys: Array = statuses.keys()
	for key in keys:
		var s = statuses[key]
		if s is Dictionary:
			if key == "poison" or key == "burn":
				poison_dmg = maxi(poison_dmg, int(s.get("dmg", 0)))
			s["turns"] = int(s.get("turns", 0)) - 1
			if int(s["turns"]) <= 0:
				statuses.erase(key)
	return poison_dmg


func hp_ratio() -> float:
	if max_hp <= 0:
		return 0.0
	return float(hp) / float(max_hp)


func qi_ratio() -> float:
	if max_qi <= 0:
		return 0.0
	return float(qi) / float(max_qi)