extends Control

#@export var skip := false


@onready var logo_tex : Sprite2D = $Parts/Logo
@onready var char_tex : Sprite2D = $Parts/Character
@onready var name_tex : RichTextLabel = $Parts/Name

var start_positions = {}

signal chapter_intro_finished()

func _ready() -> void:
	visible = false
	modulate.a = 0
	
	start_positions[logo_tex] = logo_tex.position
	start_positions[char_tex] = char_tex.position
	start_positions[name_tex] = name_tex.position
	
