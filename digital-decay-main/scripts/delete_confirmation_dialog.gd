extends Control

signal confirmed

@onready var yes_button: Button = %YesButton
@onready var no_button: Button = %NoButton

func _ready():
	hide()
	yes_button.pressed.connect(_on_yes_pressed)
	no_button.pressed.connect(_on_no_pressed)

func open_dialog():
	show()

func _on_yes_pressed():
	hide()
	confirmed.emit()

func _on_no_pressed():
	hide()
