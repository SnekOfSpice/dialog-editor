@tool
extends PanelContainer


func init():
	find_child("FoundHandlersLabel").text = ""
	_on_reset_evaluator_changes_button_pressed()
	_update(Pages.evaluator_paths)


func _on_save_evaluator_changes_button_pressed() -> void:
	var label : LineEdit = %EvaluatorLabel
	Pages.evaluator_paths = [label.text]
	find_child("SaveEvaluatorChangesButton").text = "save changes"


func _on_reset_evaluator_changes_button_pressed() -> void:
	_update(Pages.evaluator_paths)


func _on_evaluator_label_text_changed(new_text : String) -> void:
	var same_evaluator : bool = Pages.evaluator_paths.front() == new_text
	find_child("SaveEvaluatorChangesButton").text = "save changes" if same_evaluator else "save changes (*)"


func _on_find_handlers_button_pressed() -> void:
	var found_handlers := Pages.editor.get_line_reader_scripts()
	_update(found_handlers)
	find_child("FoundHandlersLabel").text = str("Found ", found_handlers.size(), " LineReader", "s" if found_handlers.size() != 1 else "", "! :3")
	_on_evaluator_label_text_changed(%EvaluatorLabel.text)


func _update(line_reader_paths : Array) -> void:
	for button : Button in %PathOptionsContainer.get_children():
		button.queue_free()
	if line_reader_paths.size() > 1:
		for handler : String in line_reader_paths:
			var button := Button.new()
			button.text = handler
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.pressed.connect(func():
				%EvaluatorLabel.text = handler
				_on_evaluator_label_text_changed(handler)
				)
			%PathOptionsContainer.add_child(button)
	
	var label : LineEdit = %EvaluatorLabel
	if line_reader_paths.is_empty():
		label.text = ""
	else:
		label.text = line_reader_paths.front()
