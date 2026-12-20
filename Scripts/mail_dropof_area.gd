extends Area3D

var package: PackedScene = load("res://Scenes/mail_package.tscn")
@export var horizontal_impulse := 8.0
@export var upward_impulse := 4.0
var _on_cooldown := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_exclude.call_deferred()

func _exclude() -> void:
	var interactor := GameManager.camera.mouse_interactor if GameManager.camera else null
	if interactor and get_rid() not in interactor.exclude_list:
		interactor.exclude_list.append(get_rid())

func _on_body_entered(body: PhysicsBody3D) -> void:
	var obj := GameManager.objective_manager.current_objective
	if _on_cooldown or not body.is_in_group("player") or not obj or obj.description != "deliver_mail":
		return

	if $"/root/GameManager/OfficeCombined/Swoosh".is_inside_tree():
		$"/root/GameManager/OfficeCombined/Swoosh".play()

	_on_cooldown = true
	get_tree().create_timer(10.0).timeout.connect(func(): _on_cooldown = false)

	var p: RigidBody3D = package.instantiate()
	add_child(p)
	p.global_position = $Package_spawnPoint.global_position

	var dir := body.global_position - p.global_position
	dir.y = 0.0
	p.apply_impulse(dir.normalized() * horizontal_impulse + Vector3.UP * upward_impulse)
