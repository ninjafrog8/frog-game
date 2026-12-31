extends KinematicBody2D

signal playerDiveKillSpeed
const up = Vector2(0,-1)
const maxFallSpeed = 200
const jumpStrength = 60
const acceleration = 5
const maxSpeed = 400
const minSpeed = 40
const buffer = 0.2
const defaultGravity = 20


var motion = Vector2()
var flipped = false
var gravity = 20
var grounded = false
var walled = false
var value = 0
var climbDisabled = false
var justWalled = false
var colliding = false
var lastJustPressedJump = 1

var skipJump = false

onready var testTraj = get_node("FrogCenter/Trajectory/TestTrajectory")
onready var testTrajCol = get_node("FrogCenter/Trajectory/TestTrajectory/TestCollision")
var maxTrajectoryPoints = 40
var trajSpritePoint = preload("res://Frog/TrajectoryPoint.tscn")

func relativeMouseX():
	#return 200
	return get_viewport().get_mouse_position()[0] - get_global_transform_with_canvas()[2][0]
func relativeMouseY():
	#return -300
	return get_viewport().get_mouse_position()[1] - get_global_transform_with_canvas()[2][1] * 1.5
func localPosition(globalSelfPos, globalObjPos):
	return globalObjPos - globalSelfPos
func drawTrajectoryPoint(spritePointPositions):
	var trajPointInstance = trajSpritePoint.instance()
	get_node("FrogCenter/Trajectory/PointInstances").add_child(trajPointInstance)
	trajPointInstance.position = spritePointPositions
func lastJustPressedJump(seconds,delta):
	if Input.is_action_just_pressed("jump"):
		lastJustPressedJump = 0
	else:
		lastJustPressedJump += delta
	if lastJustPressedJump <= seconds:
		return true
	else:
		return false
func updateTrajectory(delta):
	testTrajCol.disabled = false
	var trajectoryLinePointPos = Vector2(0,0)
	var trajectoryCalculationMotion = Vector2(0,0)
	var breakOuterLoop = false
	drawTrajectoryPoint(trajectoryLinePointPos)
	trajectoryCalculationMotion += Vector2(relativeMouseX() * delta * jumpStrength, relativeMouseY() * delta * jumpStrength)		
	if grounded:
		trajectoryCalculationMotion.y += 50
	trajectoryLinePointPos = trajectoryCalculationMotion
	for i in range(maxTrajectoryPoints - 1):
		trajectoryCalculationMotion.y += defaultGravity * (delta * 60)
		testTraj.move_and_slide(trajectoryCalculationMotion, up)
		trajectoryLinePointPos = testTraj.position
		if (i + 1) % 4 == 0:
			drawTrajectoryPoint(trajectoryLinePointPos)
		for p in testTraj.get_slide_count():
			if testTraj.get_slide_collision(p).collider.get_collision_layer() == 2:
				breakOuterLoop = true
				break
		if breakOuterLoop:
			break
	testTraj.position = Vector2(0,0)
	testTrajCol.disabled = true
func _ready():
	motion.y = 100
func _physics_process(delta):
	climbDisabled = false
	motion.y += gravity * (delta * 60)
	gravity = defaultGravity
	if is_on_floor():
		grounded = true
		motion.y = 50
	else:
		grounded = false
		if get_node("RayCasts_Center/Forward").is_colliding() and get_node("RayCasts_Center/Forward2").is_colliding(): #and flipped == false:
			walled = true
			gravity = 0
			motion.y = 0
			get_node("Position2D/AnimationPlayer").play("Idle") #CLIMB ANIMATION
		else:
			walled = false
			if get_node("RayCasts_Center/Forward2").is_colliding() and colliding:
				walled = true
				climbDisabled = true
				get_node("Position2D/AnimationPlayer").play("Idle") #CLIMB ANIMATION
				if get_node("RayCasts_Center/ForwardVault").is_colliding():# and flipped == false:#DETECT VAULT
					if (Input.is_action_pressed("right") or Input.is_action_pressed("left")) and Input.is_action_just_pressed("jump"):
						position += localPosition(get_global_position(),get_node("RayCasts_Center/ForwardVault").get_collision_point()) + Vector2(0,-16)
						skipJump = true
		if walled and justWalled == false:
			justWalled = true
		else:
			justWalled = false
		if justWalled:
			if flipped:
				move_and_slide(Vector2(-20,0),up)
			else: 
				move_and_slide(Vector2(20,0),up)
	if grounded == false and walled == false:
		get_node("Position2D/Position2D/Sprite").rotation_degrees = motion.y / 30
		#get_node("Position2D/Position2D").rotation_degrees = lerp(get_node("Position2D/Position2D").rotation_degrees,clamp(motion.y / min(abs(motion.x/50),5),-90,90), 0.05)
		get_node("Position2D/Contact/CollisionShape2D").rotation_degrees = motion.y / 30
	if lastJustPressedJump(buffer, delta) and (grounded or walled) and (not skipJump):
		if relativeMouseY() < -30: #MUST BE CHANGED TO AVOID JUMPING TOWARDS COLLISION SURFACE, NOT JUST GROUND SURFACE
			lastJustPressedJump = buffer
			if relativeMouseX() < 0:
				flipped = true
				$Position2D.scale.x = -1
			else:
				flipped = false
				$Position2D.scale.x = 1
			motion += Vector2(relativeMouseX() * delta * jumpStrength, relativeMouseY() * delta * jumpStrength)
			get_node("Position2D/AnimationPlayer").play("Jump")
	else:
		if Input.is_action_just_released("jump"):
			skipJump = false
			lastJustPressedJump = buffer
		if Input.is_action_pressed("right") and grounded:
			get_node("Position2D/AnimationPlayer").play("Run")
			flipped = false
			if get_node("Position2D/Position2D/Sprite").frame != 5 and get_node("Position2D/Position2D/Sprite").frame != 6 and get_node("Position2D/Position2D/Sprite").frame != 0 and get_node("Position2D/Position2D/Sprite").frame != 1:
				motion.x = clamp(motion.x + acceleration, minSpeed,maxSpeed) * (delta * 60)
			else:
				motion.x = 0
		elif Input.is_action_pressed("left") and grounded:
			flipped = true
			get_node("Position2D/AnimationPlayer").play("Run")
			if get_node("Position2D/Position2D/Sprite").frame != 5 and get_node("Position2D/Position2D/Sprite").frame != 6 and get_node("Position2D/Position2D/Sprite").frame != 0 and get_node("Position2D/Position2D/Sprite").frame != 1:
				motion.x = clamp(motion.x - acceleration, -maxSpeed, -minSpeed) * (delta * 60)
			else:
				motion.x = 0
		elif Input.is_action_pressed("right") and walled:
			if flipped:
				motion.y += minSpeed - acceleration * (delta * 60) #Check for double negatives
			elif climbDisabled == false:
				motion.y -= minSpeed + acceleration * (delta * 60)
			else:
				motion.y = 0
			motion.x = 0
		elif Input.is_action_pressed("left") and walled:
			if flipped:
				if climbDisabled == false:
					motion.y -= minSpeed - acceleration * (delta * 60)
				else:
					motion.y = 0
			else:
				motion.y += minSpeed + acceleration * (delta * 60)
			motion.x = 0
		elif grounded == true or walled == true:
			motion.x = 0
			get_node("Position2D/AnimationPlayer").play("Idle")
	if flipped == true:
		$Position2D.scale.x = -1
		$RayCasts_Center.scale.x = -1
	elif flipped == false:
		$Position2D.scale.x = 1
		$RayCasts_Center.scale.x = 1
	emit_signal("playerDiveKillSpeed", motion.x)
	for point in get_node("FrogCenter/Trajectory/PointInstances").get_children():
		point.queue_free()
	if relativeMouseY() < -30 and (grounded or walled):
		updateTrajectory(delta)
	motion = move_and_slide(motion, up)
	colliding = false
	for a in get_slide_count():
		if get_slide_collision(a).collider.get_collision_layer() == 2:
			colliding = true
func _on_Contact_body_entered(body):
	if body.collision_layer == 8:
		get_tree().reload_current_scene()
