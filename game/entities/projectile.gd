class_name Projectile
extends Node2D
## A technique's travelling body: a sword-Qi bolt, a palm wind, a hurled needle.
##
## It owns only motion and the list of bodies it has already touched. Damage,
## poise and knockback are resolved exactly like a melee blow, so a projectile
## is a delivery — not a second combat system. One projectile touches each body
## at most once, stops after `pierce + 1` bodies, and dies at its range.

var direction := Vector2.RIGHT
var speed := 560.0
var radius := 9.0
var amount := 0.0
var lightning := 0.0
var power := 1.0
var poise_damage := 0.0
var knock_force := 0.0
var penetration := 0.0
var lifesteal := 0.0
var max_hits := 1
var color := Color("#7fd3e0")
## Which side fired this body. The player's arts scan enemies; an enemy's Qi
## bolt scans the player. A bolt is still one delivery on one damage path.
var faction := "player"
## Where it was fired from, so the player's guard can face the blow.
var origin := Vector2.ZERO
## The resolved strike's flags, carried so a bolt reports and sounds like the
## blow it is: a critical shows a critical number, a status tints it.
var critical := false
var heavy := false
var status: Dictionary = {}

var _life := 0.0
var _hits := 0
var _touched: Dictionary = {}


func setup(dir: Vector2, spec: Dictionary, strike: Dictionary, tint: Color) -> void:
	direction = dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	speed = maxf(1.0, float(spec.get("speed", 560.0)))
	radius = maxf(1.0, float(spec.get("radius", 9.0)))
	var travel := maxf(0.0, float(spec.get("range", 440.0)))
	_life = travel / speed
	amount = float(strike.get("amount", 0.0))
	lightning = float(strike.get("lightning", 0.0))
	power = float(strike.get("power", 1.0))
	poise_damage = float(strike.get("poise", 0.0))
	knock_force = float(strike.get("knock", 0.0))
	penetration = float(strike.get("penetration", 0.0))
	lifesteal = float(strike.get("lifesteal", 0.0))
	critical = bool(strike.get("critical", false))
	heavy = bool(strike.get("heavy", false))
	var status_value: Variant = strike.get("status", {})
	status = status_value if typeof(status_value) == TYPE_DICTIONARY else {}
	max_hits = TechniqueCombat.max_hits(spec)
	color = tint
	z_index = 2
	add_to_group("projectile")
	queue_redraw()


func _physics_process(delta: float) -> void:
	if Game.hitstop.is_frozen():
		return
	if _life <= 0.0:
		queue_free()
		return
	var step := minf(_life, delta)
	_life -= delta
	global_position += direction * speed * step
	_scan()
	queue_redraw()


func _scan() -> void:
	var box := {"shape": "circle", "radius": radius, "angle": 360.0}
	# An enemy bolt meets the player and everyone travelling with them. A player's
	# art still meets only enemies.
	var groups: Array[String] = []
	if faction == "player":
		groups.append("enemy")
	else:
		groups.append("player")
		groups.append("party_member")
	var bodies: Array = []
	for group in groups:
		bodies.append_array(get_tree().get_nodes_in_group(group))
	for body in bodies:
		var target := body as Node2D
		if target == null or not is_instance_valid(target):
			continue
		var id := target.get_instance_id()
		if _touched.has(id):
			continue
		if not Combat.in_hitbox(global_position, direction, box, target.global_position, 14.0):
			continue
		_touched[id] = true
		_hits += 1
		_land(target)
		if _hits >= max_hits:
			queue_free()
			return


func _land(target: Node2D) -> void:
	var final := Damage.resolve(amount, 0.0, power)
	var dealt := 0.0
	if target.has_method("take_hit"):
		if faction == "enemy":
			# The player's `take_hit` takes the blow's source, not an impulse.
			dealt = float(target.take_hit(final, origin, true, poise_damage, knock_force, null, status))
		else:
			dealt = float(target.take_hit(final, direction * knock_force, poise_damage, penetration, status))
			if lightning > 0.0:
				dealt += float(target.take_hit(Damage.resolve(lightning, 0.0, power), Vector2.ZERO, 0.0, 0.9, {}))
	if dealt <= 0.0:
		return
	Bus.hit_landed.emit(target, dealt, critical, Status.id_of(status))
	# A bolt that fells its mark earns the killing freeze (W19); an
	# enemy's bolt never does — its kills are the player's death, which
	# clears the freeze on its own path.
	var killed: bool = faction != "enemy" and target.has_method("is_dead") and bool(target.is_dead())
	Game.hitstop.punch(dealt, critical, heavy, killed)
	if lifesteal > 0.0:
		var player := Game.player as Player
		if player != null and is_instance_valid(player):
			player.heal(dealt * lifesteal)


func _draw() -> void:
	# A narrow crescent along the flight path, with a soft halo.
	draw_circle(Vector2.ZERO, radius + 3.0, Color(color, 0.16))
	draw_arc(Vector2.ZERO, radius + 3.0, -0.7, 0.7, 12, color, 3.0)
	draw_line(-direction * (radius + 6.0), direction * radius, Color(color, 0.5), 2.0)
