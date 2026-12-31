extends KinematicBody2D

const acceleration = 5
const walkSpeed = 30
const runSpeed = 70
const up = Vector2(0,-1)
const distanceForLunge = 100
const jumpStrength = 3
const defaultLungeCooldown = 1

var lungeCooldown = defaultLungeCooldown

var patrolEndWaitTime = 1
var motion = Vector2()
var gravity = 20
var state = "patrol"
var patrolDirection = 1
var facingRight = false
var lastPatrolPosition
var playerCanKill
var playerAwareness = 0
var frogKinematic


func localPosition(globalSelfPos, globalObjPos):
	return globalObjPos - globalSelfPos
func relativeFrogX():
	return localPosition(get_global_position().x, frogKinematic.get_global_position().x)
func relativeFrogY():
	return localPosition(get_global_position().y, frogKinematic.get_global_position().y)
func _ready():
	frogKinematic = self.get_parent().get_parent().get_parent().get_parent().get_node("Player/FrogKinematicBody")
	frogKinematic.connect("playerDiveKillSpeed",self,"_on_PlayerDiveKillSpeed")
	motion.y = 100
	lastPatrolPosition = null
func _physics_process(delta):
	motion.y += gravity * delta * 60
	for rayCast in get_node("Position2D/RayCasts").get_children():
			rayCast.force_raycast_update()
			if rayCast.is_colliding():
				if rayCast.get_collider().name == "FrogKinematicBody":
					playerAwareness = 100
	if is_on_floor():
		motion.y = 50
		if state == "patrol":
			lastPatrolPosition = self.position
	if state == "patrol":
		if self.position == lastPatrolPosition:
			if get_parent().get_parent().get_unit_offset() < 0 or get_parent().get_parent().get_unit_offset() == 0:
				patrolEndWaitTime -= delta
				if patrolEndWaitTime == 0 or patrolEndWaitTime < 0:
					patrolDirection = 1
					facingRight = false
			elif get_parent().get_parent().get_unit_offset() > 1 or get_parent().get_parent().get_unit_offset() == 1:
				patrolEndWaitTime -= delta
				if patrolEndWaitTime == 0 or patrolEndWaitTime < 0:
					patrolDirection = -1
					facingRight = true
			else:
				patrolEndWaitTime = 2
			get_parent().get_parent().set_offset(get_parent().get_parent().get_offset() + (walkSpeed * patrolDirection * delta))
	if state == "attack":
		if relativeFrogX() < 0:
			facingRight = false
		else:
			facingRight = true
		lungeCooldown -= delta
		if lungeCooldown < 0:
			lungeCooldown = 0
		if abs(relativeFrogX()) < distanceForLunge and abs(relativeFrogY()) < distanceForLunge / 3:
			if lungeCooldown == 0 and is_on_floor():
				lungeCooldown = defaultLungeCooldown
				motion += Vector2(relativeFrogX() * jumpStrength, min(-abs(relativeFrogX()) * (jumpStrength/2) -150,0))
		else:
			lungeCooldown = defaultLungeCooldown
			motion.x = lerp(motion.x,0,0.2)
	if facingRight == true:
		get_node("Position2D").scale.x = -1
		get_node("CollisionPolygon2D").scale.x = -1.5
	else:
		get_node("Position2D").scale.x = 1
		get_node("CollisionPolygon2D").scale.x = 1.5
	playerAwareness = max(playerAwareness - delta * 8,0)
	if playerAwareness >= 80:
		state = "attack"
	else:
		lungeCooldown = defaultLungeCooldown
	if playerAwareness <= 20:
		state = "patrol"
	move_and_slide(motion, up)
func _on_PlayerDiveKillSpeed(speed):
	playerCanKill = false
	if speed > 150 and facingRight:
		playerCanKill = true
	elif speed < -150 and facingRight == false:
		playerCanKill = true
	if playerCanKill == true:
		collision_layer = 500
	else:
		collision_layer = 8
func bodyEntered(body):
	if body.name == "FrogKinematicBody" and playerCanKill:
		queue_free()
		
