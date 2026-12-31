extends KinematicBody2D

const up = Vector2 (0,-1)
const gravity = 20
const maxFallSpeed = 200
const maxSpeed = 150
const jumpForce = 350
const acceleration = 10

var motion = Vector2()
var facingRight = true
func _ready():
	pass # Replace with function body.
func _physics_process(delta):
	motion.y += gravity 
	if motion.y > maxFallSpeed:
		motion.y = maxFallSpeed
	if facingRight == true:
		$Sprite.scale.x = 1
	else:
		$Sprite.scale.x = -1
	motion.x = clamp(motion.x, -maxSpeed,maxSpeed)
	if is_on_floor():
		if Input.is_action_pressed("jump"):
			motion.y = -jumpForce
	if Input.is_action_pressed("left"):
		motion.x -= acceleration
		facingRight = false
		$AnimationPlayer.play("Run")
	elif Input.is_action_pressed("right"):
		motion.x += acceleration
		facingRight = true
		$AnimationPlayer.play("Run")
	else:
		motion.x = lerp(motion.x,0,0.2)
		$AnimationPlayer.play("Idle")
	if !is_on_floor():
		if motion.y < 0:
			$AnimationPlayer.play("jump")
		elif motion.y > 0:
			$AnimationPlayer.play("fall")
	motion = move_and_slide(motion, up)
