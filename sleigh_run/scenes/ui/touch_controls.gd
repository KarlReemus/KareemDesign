extends CanvasLayer

@onready var laser_button: Node2D = $Right/Laser

func _ready() -> void:
	visible = Game.running
	laser_button.visible = false
	Game.state_changed.connect(func(s): visible = s == Game.State.PLAYING)
	Game.laser_changed.connect(func(active): laser_button.visible = active)   # appears only while the power-up is active
