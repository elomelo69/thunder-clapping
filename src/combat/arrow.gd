class_name ArrowProjectile
extends Area2D
## A single arrow fired by the bow. Flies straight, hits the first hurtbox and
## fades out, so the ranged style reuses the same damage pipeline as melee.

const SPEED := 430.0
const LIFETIME := 1.1

var direction := Vector2.RIGHT
var damage := 10.0
var knockback := 60.0
var critically := false
var shooter: Node = null
var _life := LIFETIME
var _hit := false


func setup(from: Vector2, dir: Vector2, amount: float, force: float,
		crit: bool, owner_actor: Node) -> void:
	position = from
	direction = dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT
	damage = amount
	knockback = force
	critically = crit
	shooter = owner_actor


func _ready() -> void:
	z_index = 12
	collision_layer = 0
	collision_mask = 64
	monitoring = true
	monitorable = false
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 5.0
	shape.shape = circle
	add_child(shape)
	var art := Sprite2D.new()
	art.name = "Art"
	var path := "res://assets/art/fx/arrow.png"
	if ResourceLoader.exists(path):
		art.texture = load(path)
	art.rotation = direction.angle()
	add_child(art)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	position += direction * SPEED * delta
	_life -= delta
	if _life <= 0.0:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _hit or not area is Hurtbox:
		return
	var hb := area as Hurtbox
	var target := hb.actor
	if target == null or target == shooter or not target.has_method("receive_hit"):
		return
	_hit = true
	target.call("receive_hit", damage, global_position, knockback, false, shooter)
	CombatFX.effect(get_parent(), global_position, "spark")
	if critically:
		CombatFX.popup(get_parent(), global_position - Vector2(0, 18), "CRIT",
			UITheme.GOLD)
	queue_free()


func _on_body_entered(_body: Node) -> void:
	# Walls stop the arrow; the ray-free approach keeps it cheap.
	_hit = true
	CombatFX.effect(get_parent(), global_position, "dust")
	queue_free()
