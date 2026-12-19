@tool
extends HBoxContainer
class_name DefaultArgumentItem


signal updated()


var method := ""
var arg := ""
var is_string := false


func init(method_name:String, arg_name:String):
	method = method_name
	arg = arg_name
	find_child("ArgNameLabel").text = arg_name
	var types = Pages.get_custom_method_typesd(method_name)
	var type = types.get(arg_name)
	
	is_string = type == TYPE_STRING
	
	_emit_updated()


func _emit_updated():
	updated.emit()


func get_arg_name() -> String:
	return find_child("ArgNameLabel").text


func show_antenna(value:bool):
	find_child("HSeparator").visible = value
