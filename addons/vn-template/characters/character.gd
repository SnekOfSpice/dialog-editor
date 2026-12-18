@tool
extends Node2D
class_name Character

@export var character_name := "":
	set(value):
		if value != character_name:
			character_name = value
			if ResourceLoader.exists("res://game/characters/sprites/%s-neutral.png" % character_name):
				set_emotion("neutral")

## dictionary for overlay-style sprites. should be laid out like so:
## [codeblock]
## var extras := {
##     # needs to be called "default"
##     "default" : {
##        "extra1" : Object,
##        "extra2" : Object
##        },
##     # override for emotion with this name, sorted by extra
##     "emotion1" : { 
##        # extra1 will change when emotion1 is displayed
##        "extra1" : Object
##        }
## }
## [/codeblock]
## All [Object]s should be pngs you drag in there
@export var extras : Dictionary[String, Dictionary] = {
	"default" : {}
}
var fade_in := 0.4
var fade_out := 0.4
var fade_tween

var emotion := ""

var target_x := 0.0
var target_visibility := visible

#@onready var active_mat : Material = $Sprite.get_material()
@onready var outline : Material = $Sprite.get_material()

func _ready():
	if Engine.is_editor_hint():
		return
	for emotion_name in extras.keys():
		var group =  Node2D.new()
		group.name = emotion_name
		$Extras.add_child(group)
		
		var extras_in_emotion : Dictionary = extras.get(emotion_name)
		for extra_name in extras_in_emotion.keys():
			var tex = Sprite2D.new()
			tex.name = extra_name
			tex.texture = extras_in_emotion.get(extra_name)
			tex.visible = false
			group.add_child(tex)
			if tex.texture.get_size().x > $Sprite.texture.get_size().x:
				tex.position.x += 0.5 * (tex.texture.get_size().x - $Sprite.texture.get_size().x)
		
		group.visible = false
	
	add_to_group("character")
	set_emotion("invisible")
	ParserEvents.dialog_line_args_passed.connect(on_dialog_line_args_passed)
	ParserEvents.actor_name_changed.connect(on_actor_name_changed)
	ParserEvents.rollback_accepted.connect(on_rollback_accepted)
	target_x = position.x
	
	visibility_changed.connect(on_visibility_changed)

func set_x_position(idx:int, time := 0.0, advance_instruction_after_reposition := false):
	target_x = idx
	
	var t = create_tween()
	t.tween_property(self, "position:x", target_x, time)
	
	if advance_instruction_after_reposition and Parser.line_reader:
		t.finished.connect(Parser.function_acceded)


func on_actor_name_changed(
		actor_name: String,
		_is_name_visible: bool
	):
	if actor_name == character_name:
		outline.set_shader_parameter("thickness", 2.324)
		outline.set_shader_parameter("ring_count", 36)
		
		var outline_color : Color = Color.html("ebebeb")#Parser.line_reader._get_actor_color(character_name)
		outline_color.a = 0.031
		outline.set_shader_parameter("outline_color", outline_color)
		
	else:
		outline.set_shader_parameter("thickness", 0.0)
		outline.set_shader_parameter("ring_count", 0)


func serialize() -> Dictionary:
	var result := {}
	
	result["visible"] = target_visibility
	result["emotion"] = emotion
	result["target_x"] = target_x
	result["thickness"] = outline.get_shader_parameter("thickness")
	
	var extra_data := {}
	for group : Node2D in $Extras.get_children():
		var group_data := {}
		for item : Sprite2D in group.get_children():
			group_data[item.name] = item.visible
		extra_data[group.name] = group_data
	result["extras"] = extra_data
	
	return result



func _process(_delta: float) -> void:
	# the hacks we do for a pretty outline
	outline.set_shader_parameter("opaqueness", modulate.a if visible else 0.0)


func deserialize(data: Dictionary):
	set_emotion(data.get("emotion", "neutral"))
	position.x = data.get("target_x", position.x)
	target_x = data.get("target_x", position.x)
	visible = data.get("visible", false)
	target_visibility = data.get("visible", false)
	outline.set_shader_parameter("thickness", data.get("thickness", 0.0))
	
	var extra_data : Dictionary = data.get("extras", {})
	for group : Dictionary in extra_data.values():
		for item_name in group.keys():
			set_extra_visible(item_name, group.get(item_name))

func on_dialog_line_args_passed(actor_name: String, dialog_line_args: Dictionary):
	if emotion != "invisible" and actor_name == character_name:
		visible = true
	if dialog_line_args.has(str(character_name, "-emotion")):
		var new_emotion : String = dialog_line_args.get(str(character_name, "-emotion"))
		emotion = new_emotion.trim_suffix("-emotion")
		set_emotion(emotion)


func set_emotion(emotion_name:String):
	emotion = emotion_name
	if emotion_name == "invisible" or emotion_name.is_empty():
		target_visibility = false
		if fade_tween:
			fade_tween.kill()
		fade_tween = create_tween()
		fade_tween.finished.connect(self.set.bind("visible", false))
		fade_tween.tween_property(self, "modulate:a", 0, fade_out * modulate.a)
		return
	visible = true
	find_child("Sprite").texture = load(str("res://game/characters/sprites/", character_name, "-", emotion, ".png"))
	
	var special_extra := false
	for group : Node2D in $Extras.get_children():
		if group.name == emotion:
			group.visible = true
			special_extra = true
		else:
			group.visible = false
	
	if not special_extra and $Extras.find_child("default"):
		$Extras.get_node("default").visible = true

func set_extra_visible(extra_name : String, visibility : bool, hide_others:=false):
	for group : Node2D in $Extras.get_children():
		for item : Sprite2D in group.get_children():
			if item.name == extra_name:
				item.visible = visibility
			elif hide_others:
				item.visible = false

func on_visibility_changed():
	target_visibility = visible
	if visible and fade_in == 0:
		return
	if not visible:
		emotion = "invisible"
		return
	
	if fade_tween:
		fade_tween.kill()
	fade_tween = create_tween()
	
	if visible:
		modulate.a = 0
		fade_tween.tween_property(self, "modulate:a", 1, fade_in)
	
	fade_tween.finished.connect(fade_tween.kill)

## circumvents fade_out.
func set_invisible():
	visible = false


var emotions_by_subaddress := {}
func cache_emotion_at_subaddress(subaddress : String) -> void:
	emotions_by_subaddress[subaddress] = emotion


func on_rollback_accepted(page:int, line:int, dialine_about_to_read:int):
	var subaddress := str(
		page, ".",
		line, ".",
		dialine_about_to_read
	)
	
	if emotions_by_subaddress.has(subaddress):
		set_emotion(emotions_by_subaddress.get(subaddress))
