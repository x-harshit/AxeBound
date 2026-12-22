extends Enemy
class_name Warden

## Shield-bearing elite mob.
##
## The Warden keeps a ward raised towards its target. Axe hits that land on the
## front half are absorbed by the ward; two absorbed hits break it and stagger
## the Warden for a few seconds, during which it takes normal damage from any
## side. When the stagger ends the ward comes back. Flank it, or break the ward
## and punish the opening.

signal guard_blocked(at: Vector2)
signal guard_broken(at: Vector2)

const GUARD_HITS := 2
const STAGGER_TIME := 2.4
const GUARD_RESTORE_TIME := 3.0
## Half-angle of the drawn ward arc in radians.
const GUARD_ARC := 1.25
## How squarely a hit has to land on the front to be blocked (dot product).
## A frontal blow travels against face_dir, so it scores below -FRONT_TOLERANCE.
const FRONT_TOLERANCE := 0.25

var guard_up := true
var guard_hits_left := GUARD_HITS
var guard_timer := 0.0


func _ready() -> void:
	super._ready()
	elite = false
	hit_radius = 10.0


func _physics_process(delta: float) -> void:
	if guard_timer > 0.0:
		guard_timer = maxf(0.0, guard_timer - delta)
		if guard_timer == 0.0 and is_alive():
			raise_guard()
	super._physics_process(delta)


func take_axe_hit(origin: Vector2, damage := 1) -> void:
	if not is_alive():
		return
	if guard_up and blocks(origin):
		guard_hits_left -= 1
		flash_time = 0.16
		if guard_hits_left <= 0:
			break_guard()
		else:
			guard_blocked.emit(global_position + face_dir * 10.0)
		return
	super.take_axe_hit(origin, damage)


## True when a hit coming from [param origin] lands on the warded front side.
## [param origin] is where the axe struck, so the blow travels from origin
## towards the Warden; a frontal blow travels against face_dir.
func blocks(origin: Vector2) -> bool:
	var incoming := origin.direction_to(global_position)
	if incoming == Vector2.ZERO:
		# No direction (for example a burn tick): never absorbed by the ward.
		return false
	return incoming.dot(face_dir) < -FRONT_TOLERANCE


func break_guard() -> void:
	guard_up = false
	guard_hits_left = 0
	guard_timer = GUARD_RESTORE_TIME
	stun(STAGGER_TIME)
	guard_broken.emit(global_position + face_dir * 10.0)


func raise_guard() -> void:
	guard_up = true
	guard_hits_left = GUARD_HITS
	guard_timer = 0.0


func _draw() -> void:
	super._draw()
	if not is_alive():
		return
	if guard_up:
		var center_angle := face_dir.angle()
		var tint := Color(1.0, 0.86, 0.5, 0.9) if guard_hits_left > 1 else Color(1.0, 0.55, 0.35, 0.95)
		draw_arc(face_dir * 4.0, 13.0, center_angle - GUARD_ARC, center_angle + GUARD_ARC, 18, tint, 2.4, true)
		draw_arc(face_dir * 4.0, 10.0, center_angle - GUARD_ARC * 0.8, center_angle + GUARD_ARC * 0.8, 14, Color(tint, 0.45), 1.2, true)
	else:
		var progress := 1.0 - clampf(guard_timer / GUARD_RESTORE_TIME, 0.0, 1.0)
		draw_arc(Vector2.ZERO, 11.0, -PI * 0.5, -PI * 0.5 + TAU * progress, 20, Color(0.85, 0.88, 0.95, 0.8), 1.2, true)
