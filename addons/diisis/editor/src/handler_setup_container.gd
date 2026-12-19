@tool
extends Control

# if you get "  ERROR: scene/gui/control.cpp:3001 - Condition "!is_inside_tree()" is true."
# you can fix it by making tab 0 visible in the scene


func init():
	for child in $TabContainer.get_children():
		child.init()
	set_tab(0)


func set_tab(tab:int) -> void:
	$TabContainer.current_tab = tab
	_on_tab_container_tab_changed(tab)


func select_function(method:String):
	set_tab(1)
	%"Stringkit Restrictions".select_function(method)


func _on_tab_container_tab_changed(tab: int) -> void:
	find_child("TabContainer").get_child(tab).init()
	match tab:
		1: # arguments
			%"Stringkit Restrictions".find_child("MethodSearch").grab_focus()


func get_unsaved_change_tabs() -> Array:
	var unsaved_args : bool = "*" in %"Stringkit Restrictions".find_child("SaveButton").text
	var unsaved_handlers : bool = "*" in %Paths.find_child("SaveEvaluatorChangesButton").text
	
	var result := []
	if unsaved_args:
		result.append("Arguments")
	if unsaved_handlers:
		result.append("Paths")
	
	return result
