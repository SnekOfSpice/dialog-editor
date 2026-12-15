@icon("res://addons/diisis/parser/style/icon_line_reader.svg")
@tool
extends Node
class_name LineReader
## The moist endoskeleton-wrapping articulations of runtime-side DIISIS <3
##
## Add it to your scene and hook up your own UI nodes to it. 
## Then handle input to call [method request_advance] and method [method request_rollback] to navigate
## through the dialog written in DIISIS!

## Text speed at which text will be shown instantly instead of gradually revealed.
const MAX_TEXT_SPEED := 201
const _UI_PROPERTIES := ["choice_container", "choice_list", "body_label", "text_container", "name_container", "name_label", "prompt_finished", "prompt_unfinished"]

## Determines how the name of the currently speaking actor is displayed. All options
## respect [member name_map] and [member color_map].
enum NameStyle {
	## The actor's name will be displayed in [member name_label].
	NAME_LABEL,
	## The actor's name will be inserted in front of the text with a sequence of optional spaces and characters (See [member inline_name_space_prefix] [member prefix_space] [member inline_name_space_suffix]). [member name_label] will be hidden.
	PREPEND,
	## Actor name will not be shown. [member name_label] will be hidden.
	NONE,
}


enum TextFlow{
	## The text will smoothly grow across [member body_label].
	SMOOTH,
	## Each line will be read one word at a time instead of character by character.
	## [br]Spaces will be preserved and trigger a pause. The length of the pause will be [constant MAX_TEXT_SPEED] / [member text_speed] seconds.
	FULL_WORDS,
	## The text will be broken up along spaces.
	## [br]Each word will smoothly grow across [member body_label].
	## [br][b]Note:[/b] Incompatible with rubies.
	SMOOTH_SINGLE,
	## Each word will be displayed individually and instantly, broken along spaces.
	## This is equivalent to using [enum TextFlow.SMOOTH_SINGLE] with [member text_speed] set to [constant MAX_TEXT_SPEED].
	## [br][b]Note:[/b] Incompatible with rubies.
	FULL_WORDS_SINGLE,
}


## Find an extensive tutorial on how to set up your [LineReader] on GitHub!
## @tutorial(Quick Start Guide): https://snekofspice.github.io/diisis-docs/Getting-Started/LineReader--and--Parser
## @tutorial(Visual Novel Guide): https://snekofspice.github.io/diisis-docs/VN-Template-Guide/

@export_group("Text")
@export_subgroup("Cadence")
## Speed at which characters are shown, in characters/second. Set to [constant MAX_TEXT_SPEED] for instant text instead.[br]
@export_range(1.0, MAX_TEXT_SPEED, 1.0) var text_speed := 60.0
## Complete override of other text speed settings, including [member text_speed] and [code]<ts_*>[/code] tags.[br][br]
## Set to [code]-1[/code] (default) to disable.
@export_range(-1.0, MAX_TEXT_SPEED, 1.0) var custom_text_speed_override := -1.0
## Determines the text flow of characters when [member text_speed] isn't [constant MAX_TEXT_SPEED].
@export var text_flow : TextFlow = TextFlow.SMOOTH
var _full_words := false:
	get():
		return text_flow in [TextFlow.FULL_WORDS,TextFlow.FULL_WORDS_SINGLE]
var _single_words := false:
	get():
		return text_flow in [TextFlow.SMOOTH_SINGLE,TextFlow.FULL_WORDS_SINGLE]
## The delay that <ap> tags imply, in seconds.
@export_range(0, 1, 0.01, "or_greater","hide_slider") var auto_pause_duration := 0.2
## Disables user-based calls of [method request_advance].
## Instead, when hitting the end of a line or <mp> tag, LineReader
## will wait [param auto_continue_delay] seconds until continuing automatically.
@export var auto_continue := false:
	set(value):
		auto_continue = value
		notify_property_list_changed()
## If [member auto_continue] is [code]true[/code], this is the time before the line reader automatically continues, in seconds.
@export_range(0, 1, 0.01, "or_greater","hide_slider") var auto_continue_delay := 0.2:
	set(value):
		auto_continue_delay = value
		_auto_continue_duration = value
var _auto_continue_duration:= auto_continue_delay
## If [code]true[/code], shows [param text_container] when choices are presented.
@export_subgroup("Show Text During", "show_text_during")
## If [code]true[/code], shows [param text_container] when choices are being displayed.
@export var show_text_during_choices := true
var _text_container_smart_visibility := true:
	set(value):
		if value != _text_container_smart_visibility:
			_text_container_smart_visibility = value
		if text_container:
			text_container.visible = _can_text_container_be_visible()
enum InstructionTextMode {
	## [param text_container] will always be visible while instructions are being executed.
	SHOW,
	## [param text_container] will always be hidden while instructions are being executed.
	HIDE,
	## Shows [param text_container] when called functions return [code]false[/code].
	## Hides [param text_container] when called functions return [code]true[/code].
	## i.e. if the Parser is waiting on some execution, the [param text_container] will be hidden.
	## otherwise, it'll be shown.
	SMART,
}
## Determines if [param text_container] is displayed while instructions are
## being excecuted.
@export var instruction_text_mode := InstructionTextMode.SMART
## If [code]true[/code], shows [param text_container] when instructions are being executed.
#@export var show_text_during_instructions := false
## As opposed to [member show_text_during_choices] or [member show_text_during_instructions], this property [i]guarantees[/i] that the [member text_container] will be visible when text is being read.
@export var show_text_during_text := true
## If disabled, [method advance] can only be called if the line reader is at the end of the current chunk
@export var allow_mid_line_advance := true

@export_group("Name Display")
## Maps display styles to a [LineReaderActorConfig], keyed by the values set in the Speaker Stringset in DIISIS.
@export var actor_config : Dictionary[String, LineReaderActorConfig]
## If the newly speaking actor name is in this array, the name label will be hidden altogether.
@export var blank_names : Array[String] = []
## Style in which names get displayed. See [enum LineReader.NameStyle].
@export var name_style : NameStyle = NameStyle.NAME_LABEL
var _prepend_length := 0

@export_group("Text Nodes")
## A [Label] or [RichTextLabel] that displays a currently speaking character's name.
@export
var name_label: Control:
	get:
		return name_label
	set(value):
		name_label = value
		if Engine.is_editor_hint():
			update_configuration_warnings()
## The [RichTextLabel] used to display text as it gets read out. [member RichTextLabel.bbcode_enabled] will be set to [param true] by the [LineReader].
@export var body_label: RichTextLabel:
	get:
		return body_label
	set(value):
		body_label = value
		if Engine.is_editor_hint():
			update_configuration_warnings()
## The Control used for enumerating options when they are presented. Should be [HBoxContainer], [VBoxContainer], or [GridContainer].
## Any [Control] that is a parent of both nodes used for; [member name_label] and [member body_label].
@export var text_container: Control:
	get:
		return text_container
	set(value):
		text_container = value
		if Engine.is_editor_hint():
			update_configuration_warnings()
## The Control holding [member name_label]. This is the control that actually gets its visibility toggled by [member blank_names] and other settings. Can be the same Node as [member name_label].
@export
var name_container: Control:
	get:
		return name_container
	set(value):
		name_container = value
		if Engine.is_editor_hint():
			update_configuration_warnings()


@export_group("Choice Nodes", "choice_")
## [Label] used to display the choice title. Invisible if the choice title is empty. Not setting it will result in the choice title not being shown.
@export var choice_title_label: Label
## The Control holding [member choice_list].[br][br]
## I like setting using [code]mouse_filter[/code] [code]Stop[/code] and [b]FullRect Layout[/b].
@export var choice_container:Container:
	get:
		return choice_container
	set(value):
		choice_container = value
		if Engine.is_editor_hint():
			update_configuration_warnings()
## Container to which all choices get parented.
@export var choice_list:Container:
	get:
		return choice_list
	set(value):
		choice_list = value
		if Engine.is_editor_hint():
			update_configuration_warnings()

@export_group("Advanced Text Display")
@export_subgroup("Body Label", "body_label")
## @experimental
## If [code]0[/code], [param body_label] will be filled as far as possible.
## Breaks will be caused by <lc> tags, 
## a file with [param Pages.use_dialog_syntax] enabled, and a
## new [Line] of type [member DIISIS.LineType.TEXT] being read.[br]
## If set to more than [code]0[/code], the text will additionally be split to
## ensure it never runs more than that amount of lines. [br]
## [b]Note:[/b] Resizing the [param body_label] after a Line has started to be read will
## throw this alignment off.[br]
## [b]Incompatible with [member chatlog_enabled]![/b]
@export_range(0, 1, 1.0, "or_greater") var body_label_max_lines := 0
## A prefix to add to all strings that are displayed in [member body_label]. Respects bbcode such as [code][center][/code].
@export var body_label_prefix := ""
## A suffix to add to all strings that are displayed in [member body_label]. Respects bbcode such as [code][/center][/code].
@export var body_label_suffix := ""
## Wraps all case-sensitive matches of individual words in custom defined wrappers. (Adds prefix and suffix)
## The dictionary key is the word to wrap. The value is the prefix and suffix for that word, separated by a space.[br]
## For example; [code]"DIISIS" : "[b] [/b]"[/code].
@export var body_label_word_wrappers : Dictionary[String, String]
## Prefix before the name.
@export var name_prefix : String
## Suffix after the name.
@export var name_suffix : String
## if true, body_label_prefix (from actor configs and linereader) will
## be put after preüends, e.g. name style or skill check result.
## useful for quotation marks
## if false, they#ll be put before all of that. useful
## for global bbcode wrappers.
@export var put_prefixes_after_prepends := true
## List of functions that get called with [method callv_custom] with the text of the [member body_label] as argument whenever that text gets set. (So referencing autoloads is also valid)
## Each call will replace the text as it gets passed along the array.[br][br][b]Any function named here should return [String].[/b]
## [br][br]This can be used to mangle the text in arbitrary ways before adding it to [member body_label], such as adding or replacing contents with your own custom text.
## [br][br][b]For example:[/b] [code]h3h3[/code] in [member body_label_function_funnel] will call [code]h3h3(text)[/code]. Giving [LineReader] the function with the name [code]h3h3[/code] will transform the text in interesting ways!
## [codeblock]
## func h3h3(text: String) -> String:
##     text = text.to_upper()
##     text = text.replace("E", "3")
##     text = text.replace("I", "1")
##     text = text.replace("A", "4")
##     return text
## [/codeblock]
@export var body_label_function_funnel : Array[String]
## When [member chatlog_enabled] is [code]false[/code], this property colors the text of [member body_label] according to the respective actor color.
@export var body_label_tint_lines := false
@export_subgroup("Past Lines")
## If [code]true[/code], the LineReader will add a copy of its text to [member past_lines_container] whenever the text of [member body_label] is reset.[br]
## This property can be toggled on manually, although you will have to set some references for it to work. See [method enable_keep_past_lines] for a helper function that enforces all the arguments needed for a one-stop-shop solution to this.
@export var keep_past_lines := false:
	set(value):
		keep_past_lines = value
		notify_property_list_changed()
		update_configuration_warnings()
## [VBoxContainer] to which past text lines get added. See [member keep_past_lines].
@export var past_lines_container : VBoxContainer:
	get:
		return past_lines_container
	set(value):
		past_lines_container = value
		if Engine.is_editor_hint():
			update_configuration_warnings()
## If [member keep_past_lines] is true, limits the number of lines saved to [member past_lines_container][br]
## Default of -1 means no upper limit.
@export var max_past_lines := -1
## If true, the displayed actor names will also be prepended to the text
## saved with [member keep_past_lines].
@export var preserve_name_in_past_lines := true
## [b]Optional[/b] [RichTextLabel] scene that gets used to deposit past lines saved by [member keep_past_lines]. By default, the [LineReader] will create a [RichTextLabel] by itself.
@export var past_line_label:PackedScene
var _auto_advance := false
var _last_raw_name := ""
@export_subgroup("Rubies", "ruby_")
## If enalbed (default), generates rubies from [code]<ruby:>[/code] tags.
## Since rubies are commonly used by learners of a language and/or for uncommon words, disabling this setting
## can be used for a more challenging reading experience without removing the tags
## from the DIISIS script. [br]
## [b]Note: [signal ParserEvents.rubies_built] will not be called. The robues will not be hidden, will not exist altogether.
@export var ruby_enabled := true
enum RubySizeMode {
	## Centers the ruby above its base line.
	CENTER,
	## Centers the ruby above its base line if it contains no spaces. Otherwise, stretches it across the entire base line.
	SINGLE_WORD_CENTER,
	## Stretches the ruby across the entire base line, left-adjusted.
	STRETCH,
}
## Determines the growth and positioning behavior of generated rubies.
@export var ruby_size_mode : RubySizeMode = RubySizeMode.CENTER
## Font size factor for rubies, relative to the normal font size of [member body_label].
## This property also lightly affects the vertical positioning of rubies. Note that [member ruby_offset] also affects the vertical positioning of rubies.
@export_range(0.1, 1, 0.01) var ruby_scale := 0.8
## [Font] override for rubies. If empty, uses the normal font of [member body_label].
@export var ruby_font_override : Font
## Offset for all generated rubies. Note that [member ruby_scale] also affects the vertical positioning of rubies.
@export var ruby_offset := Vector2.ZERO:
	set(value):
		var diff := value - ruby_offset
		for ruby in _ruby_labels:
			ruby.position += diff
		ruby_offset = value
@export_subgroup("Chatlog", "chatlog")
## If true, and dialog syntax is used (default in DIISIS), the text inside a Text Line will instead
## be formatted like a chatlog, where all speaking parts are concatonated and speaking names are tinted in the colors set in [member chatlog_color_map].[br]
## [member text_speed] will still act as normal, though you probably want to use [constant LineReader.MAX_TEXT_SPEED]. [br]
## [b]Incompatible with [member body_label_max_lines]![/b]
@export var chatlog_enabled := false
## Ignores [code][]>[/code] syntax and fuses all dialog lines of a single Text Line to one big chunk of text.
@export var chatlog_fuse_lines := true
## If set, the entire line is tinted in the appropriate color set in [member chatlog_color_map]. If false, only the actor name is tinted.
@export var chatlog_tint_full_line := true
## If set, the actor's prefix from [member body_label_prefix_by_actor] will also be prefixed to the chatlog.
@export var chatlog_include_body_label_actor_prefix := false
## If set, the actor's suffix from [member body_label_suffix_by_actor] will also be suffixed to the chatlog.
@export var chatlog_include_body_label_actor_suffix := false
## Prefix string when [member chatlog_enabled] is true.
@export var chatlog_line_prefix := "[code]"
## Suffix string when [member chatlog_enabled] is true.
@export var chatlog_line_suffix := "[/code]"
@export_subgroup("Localization") 
## By default, DIISIS will call [code]tr()[/code] on all names it fetches.
## [br][br]If [member keep_names_as_keys] is true, DIISIS will return whatever it finds in
## [member actor_config] without calling [code]tr()[/code]. Useful if you use [Label]s for
## your name display and want to have those localize in sync with [TranslationServer]'s locale.
@export var keep_names_as_keys := false

@export_group("Advanced UX")
@export_subgroup("Choices")
## If [code]false[/code], the [LineReader] can still be advanced with [method LineReader.advance], even if
## Choice Buttons are currently presented to the player.
@export var block_advance_during_choices := true
## Focuses the first button when choices are built to allow keyboard navigation in the UI.
@export var choice_button_keyboard_focus := true
## Hides all built choice buttons during choices. Instead, the LineReader
## must be advanced by calling [method LineReader.choice_pressed_virtual]. Useful if you want
## a custom override for how choices are selected beyond buttons.[br][br]
## See also, [signal ParserEvents.choices_presented].
@export var virtual_choices := false
var _built_virtual_choices := []
## [b]Optional[/b] button scene that gets instantiated as children of [member choice_list].[br]
## If left unassigned, will use a default button.[br]
## If overridden, it must inherit from [ChoiceButton].
@export var button_scene:PackedScene
@export_subgroup("Skillchecks")
enum SkillRollResultStyle {
	## [code]<skillcheck:>[/code] tags are erased from the dialogue lines.
	HIDE,
	## [code]<skillcheck:>[/code] tags are prepended to the next dialogue line,
	## using [method _get_skill_roll_last_result_string] and
	## [method _get_skill_roll_prepend_separator_string].
	PREPEND,
	## [code]<skillcheck:>[/code] tags are converted a dialogue line using
	## [method _get_skill_roll_last_result_string].
	EXTRA_LINE,
}
## Determines how the results of calls to [method _skill_roll] are displayed.
@export var skill_roll_result_style := SkillRollResultStyle.PREPEND
## For DIISIS Choices: If the next natural Line* of the choice is a Text Line,
## and the first dialog line is a [code]<skillcheck:>[/code] tag, that skillcheck
## will be prepended to the choice button pointing there using
## [method _get_skillcheck_prepend_text].
##[br][br]
##* "Natural" meaning for jump choices: the target address. And for non-jump choices,
## the next line. (The latter cannot wrap around pages atm)
@export var prepend_upcoming_skillchecks := true
## Internal delay after a skillcheck is begun. Can be used to delay further dialogue parsing
## after hitting a [code]<skillcheck>[/code] tag.
## [b]Note:[/b] Should be accessed by writing your own [method _skill_roll] implementation.
var skillcheck_delay := 0.0

@export_subgroup("Input Prompt")
## If [code]true[/code], [LineReader] will fade in either [member prompt_unfinished] or [member prompt_finished] whenever the player can give input to advance.
## Both references have to be set, and [b]cannot be the same node[/b].
@export var show_input_prompt := false:
	set(value):
		show_input_prompt = value
		notify_property_list_changed()
		update_configuration_warnings()
## The delay until the target prompt ([member prompt_unfinished] or [member prompt_finished]) starts being faded in with [member input_prompt_lerp_weight].
@export_range(0.0, 10.0) var input_prompt_delay := 0.0
## The weight with which the [member modulate.a] of the target prompt ([member prompt_unfinished] or [member prompt_finished]) gets faded in. [code]1.0[/code] is instant.
@export_range(0.0, 1.0) var input_prompt_lerp_weight := 1.0
## The node that gets shown when the [LineReader] is awaiting input but is not at the end of the text yet. Usually because of [code]<mp>[/code] tags.
@export
var prompt_unfinished: Control:
	get:
		return prompt_unfinished
	set(value):
		prompt_unfinished = value
		if Engine.is_editor_hint():
			update_configuration_warnings()
## The node that gets shown when advancing the [LineReader] will clear [member body_label].
@export
var prompt_finished: Control:
	get:
		return prompt_finished
	set(value):
		prompt_finished = value
		if Engine.is_editor_hint():
			update_configuration_warnings()
var _remaining_prompt_delay := input_prompt_delay
@export_subgroup("Terminator", "terminator_")
var _terminator_node_complete : Control
var _terminator_node_incomplete : Control
## Terminator that is visible when all characters of [member body_label] are visible.
## [br][br]
## See [TerminatorData] for more information.
@export var terminator_data_complete : TerminatorData
## Terminator that is visible when [i]not[/i] all characters of [member body_label] are visible.
## [br][br]
## See [TerminatorData] for more information.
@export var terminator_data_incomplete : TerminatorData
## Offset for the terminators generated from [terminator_data_complete] and [terminator_data_incomplete].
@export var terminator_offset := Vector2.ZERO:
	set(value):
		var diff := value - terminator_offset
		if _terminator_node_incomplete:
			_terminator_node_incomplete.position += diff
		if _terminator_node_complete:
			_terminator_node_complete.position += diff
		terminator_offset = value

@export_group("Internal Config")
## [signal stop_accepting_advance] and [signal start_accepting_advance] will be fired synchronized with the
## internal state if true, since that blocks [method request_advance()].
## However, I needed it for UI once to emit this even when [param auto_continue] was true.
## So this is the option for that.
@export var include_auto_continue_in_accept_advance_signal := false
@export_subgroup("Inline Name Separator Sequence", "inline_name_")
## [enum NameStyle.PREPEND] and [param preserve_name_in_past_lines] use this.
@export var inline_name_separator := "-"
## Adds a space before [member inline_name_separator].
@export var inline_name_space_prefix := true
## Adds a space after [member inline_name_separator].
@export var inline_name_space_suffix := true
@export_subgroup("Parser Events")
## List of characters that will not be part of the [code]read_word[/code] Parser event and instead be treated as spaces.
@export var non_word_characters := [
	".",
	",",
	"/",
	";",
	":",
	"_",
	"-",
	"?",
	"!",
	"~",
]
@export_subgroup("Warn about nonadvance on", "warn_advance_on_")
## Emits a warning when the LineReader didn't advance after [method request_advance] was called because the Parser is paused.
@export var warn_advance_on_parser_paused := true
## Emits a warning when the LineReader didn't advance after [method request_advance] was called because [param is_executing] is true. Probably because of waiting for an instruction to be finished.
@export var warn_advance_on_executing := false
## Emits a warning when the LineReader didn't advance after [method request_advance] was called because the Parser is terminated.
@export var warn_advance_on_terminated := true
## Emits a warning when the LineReader didn't advance after [method request_advance] was called because [param auto_continue] is true.
@export var warn_advance_on_auto_continue := true
## Emits a warning when the LineReader didn't advance after [method request_advance] was called because [param _awaiting_inline_call] is true.
@export var warn_advance_on_awaiting_inline_call := true
## Emits a warning when the LineReader didn't advance after [method request_advance] was called because choices are being presented and [param block_advance_during_choices] is true.
@export var warn_advance_on_choices_presented := true
## Emits a warning when the LineReader didn't advance after [method request_advance] was called because [param custom_blockers] is greater than 0.
@export var warn_advance_on_custom_blockers := true
@export_subgroup("Misc")
## Serializes and deserializes the [member visibility] property of all UI nodes [LineReader] references.
@export var persist_ui_visibilities := true
@export_group("Assist")
@export var warn_on_non_bool_function_return := true
#@export_tool_button("Get Map Diffs", "Popup") var get_map_diffs_action = get_map_diffs

signal line_finished(line_index: int)
signal jump_to_page(page_index: int, target_line: int)
signal start_accepting_advance()
signal stop_accepting_advance()
@onready var _was_advance_blocked := _is_advance_blocked()

var _line_data := {}
## [enum DIISISGlobal.LineType] that's currently being read.
var line_type := 0
## Line index that's currently being read of the current page.
var line_index := 0
var _remaining_auto_pause_duration := 0.0

var _showing_text := false
var _text_delay := 0.0

var _lead_time := 0.0
var _next_pause_position_index := -1
var _pause_positions := []
var _pause_types := []
var _call_strings := {}
var _comments := {}
var _called_positions := []
var _handled_comments := []
var _next_pause_type := 0
enum _PauseTypes {
	MANUAL,
	AUTO,
	END_OF_LINE,
}
var _dialog_lines := []
#var _dialog_base_lines := [] # unchanged thing needed to rebuild on setting new config
var _full_prefix := ""
var _dialog_actors := []
var _dialog_line_index := 0
var _is_last_actor_name_different := true
var _raw_name_was_empty := true
var _text_speed_by_character_index := []

## Current actor key used in dialogue.
var current_raw_name := ""
## Currently displayed choice title.
var current_choice_title := ""
#
## State of the [LineReader]. If terminated, it's currently not active.
var terminated := false

var _started_word_buffer :=""
var _characters_visible_so_far := ""
var _full_word_timer := 0.0

var _last_visible_ratio := 0.0
var _last_visible_characters := 0
## @experimental
var visibilities_before_interrupt := {}

var _trimmable_strings := [" ", "\n", "<lc>", "<ap>", "<mp>", "\r"]

var _reverse_next_instruction := false
var _subaddresses_in_history := []

var _body_duplicate : RichTextLabel

signal line_reader_ready

func _validate_property(property: Dictionary):
	if not show_input_prompt:
		if property.name in ["input_prompt_delay", "input_prompt_lerp_weight", "prompt_finished", "prompt_unfinished"]:
			property.usage = PROPERTY_USAGE_NO_EDITOR
	

## Generates a [Dictionary] contained the full state of [LineReader].[br]
## Used by [Parser] to call [method deserialize].
func _serialize() -> Dictionary:
	var result := {}
	
	result["actors"] = actor_config.keys()
	result["awaiting_inline_call"] = awaiting_inline_call
	result["built_virtual_choices"] = _built_virtual_choices
	if body_label:
		result["body_label.text"] = body_label.text
	result["call_strings"] = _call_strings
	result["called_positions"] = _called_positions
	result["chatlog_enabled"] = chatlog_enabled
	result["chatlog_fuse_lines"] = chatlog_fuse_lines
	result["current_choice_title"] = current_choice_title
	result["current_raw_name"] = current_raw_name
	result["custom_text_speed_override"] = custom_text_speed_override
	result["dialog_actors"] = _dialog_actors 
	result["dialog_line_index"] = _dialog_line_index 
	result["dialog_lines"] = _dialog_lines 
	result["_full_prefix"] = _full_prefix 
	result["handled_comments"] = _handled_comments
	result["instruction_handler"] = _serialize_instruction_handler_data() 
	result["is_last_actor_name_different"] = _is_last_actor_name_different
	result["_text_container_smart_visibility"] = _text_container_smart_visibility
	result["_last_raw_name"] = _last_raw_name
	result["_last_skill"] = _last_skill
	result["_last_skill_success"] = _last_skill_success
	result["line_data"] = _line_data 
	result["line_index"] = line_index 
	result["line_type"] = line_type 
	result["max_past_lines"] = max_past_lines
	result["name_prefix"] = name_prefix
	result["name_suffix"] = name_suffix
	result["next_pause_position_index"] = _next_pause_position_index 
	result["next_pause_type"] = _next_pause_type 
	result["pause_positions"] = _pause_positions 
	result["pause_types"] = _pause_types
	result["preserve_name_in_past_lines"] = preserve_name_in_past_lines
	result["_raw_name_was_empty"] = _raw_name_was_empty
	result["remaining_auto_pause_duration"] = _remaining_auto_pause_duration 
	#var rubies := []
	#for label : RubyLabel in _ruby_labels:
		#rubies.append(label.serialize())
	#result["rubies"] = rubies
	result["_ruby_strings"] = _ruby_strings
	result["_ruby_indices"] = _ruby_indices
	result["showing_text"] = _showing_text 
	result["skill_roll_result_style"] = skill_roll_result_style 
	result["_subaddresses_in_history"] = _subaddresses_in_history 
	result["terminated"] = terminated
	result["_text_delay"] = _text_delay
	result["text_speed_by_character_index"] = _text_speed_by_character_index
	if persist_ui_visibilities:
		result["ui_visibilities"] = get_ui_visibilities()
	if body_label:
		result["visible_characters"] = body_label.visible_characters
	result["text_flow"] = text_flow
	result["_yield_instruction_to_advance"] = _yield_instruction_to_advance
	
	return result

## Restores the [LineReader] to whatever state was saved in [param data] using [method serialize].[br]
## Used by [Parser].
func _deserialize(data: Dictionary):
	if not data:
		return
	#for actor : String in data.get("actors", []):
		#actor_config[actor] = null
	awaiting_inline_call = data.get("awaiting_inline_call", "")
	_built_virtual_choices = data.get("built_virtual_choices", {})
	_call_strings = data.get("call_strings", {})
	_called_positions = data.get("called_positions", [])
	chatlog_enabled = data.get("chatlog_enabled", chatlog_enabled)
	chatlog_fuse_lines = data.get("chatlog_fuse_lines", chatlog_fuse_lines)
	current_choice_title = data.get("current_choice_title", "")
	current_raw_name = data.get("current_raw_name", "")
	custom_text_speed_override = data.get("custom_text_speed_override", "")
	_dialog_actors = data.get("dialog_actors")
	_dialog_line_index = int(data.get("dialog_line_index"))
	_dialog_lines = data.get("dialog_lines")
	_full_prefix = data.get("_full_prefix", _full_prefix)
	_handled_comments = data.get("handled_comments", [])
	_deserialize_instruction_handler_data(data.get("instruction_handler", {}))
	_is_last_actor_name_different = data.get("is_last_actor_name_different", true)
	_text_container_smart_visibility = data.get("_text_container_smart_visibility", _text_container_smart_visibility)
	_last_raw_name = data.get("_last_raw_name", "")
	_last_skill = data.get("_last_skill", _last_skill)
	_last_skill_success = data.get("_last_skill_success", _last_skill_success)
	_line_data = data.get("line_data", {})
	line_index = int(data.get("line_index", 0))
	line_type = int(data.get("line_type", DIISIS.LineType.TEXT))
	max_past_lines = data.get("max_past_lines", -1)
	_next_pause_position_index = int(data.get("next_pause_position_index"))
	_next_pause_type = int(data.get("next_pause_type"))
	name_prefix = data.get("name_prefix")
	name_suffix = data.get("name_suffix")
	_pause_positions = data.get("pause_positions")
	_pause_types = data.get("pause_types")
	preserve_name_in_past_lines = data.get("preserve_name_in_past_lines", preserve_name_in_past_lines)
	_raw_name_was_empty = data.get("_raw_name_was_empty", true)
	_remaining_auto_pause_duration = data.get("remaining_auto_pause_duration")
	_ruby_strings = data.get("_ruby_strings")
	_ruby_indices = _strarr_to_vec2iarr(data.get("_ruby_indices"))
	_showing_text = data.get("showing_text")
	skill_roll_result_style = data.get("skill_roll_result_style", skill_roll_result_style)
	_subaddresses_in_history = data.get("_subaddresses_in_history")
	terminated = data.get("terminated")
	_text_delay = data.get("_text_delay", _text_delay)
	_text_speed_by_character_index = data.get("text_speed_by_character_index", [])
	text_flow = data.get("text_flow", text_flow)
	_yield_instruction_to_advance = data.get("_yield_instruction_to_advance", false)
	
	_set_choice_title_or_warn(data.get("current_choice_title", ""))
	
	text_container.visible = _can_text_container_be_visible()
	_showing_text = line_type == DIISIS.LineType.TEXT
	if choice_container:
		choice_container.visible = line_type == DIISIS.LineType.CHOICE
	
	if persist_ui_visibilities:
		apply_ui_visibilities(data.get("ui_visibilities", {}))
	
	if line_type == DIISIS.LineType.CHOICE:
		var raw_content = _line_data.get("content")
		var content = _line_data.get("content").get("content")
		var choices = _line_data.get("content").get("choices")
		var auto_switch : bool = raw_content.get("auto_switch")
		_set_choice_title_or_warn(Parser.get_text(raw_content.get("title_id", ""), true))

		_build_choices(choices, auto_switch)
	
	update_name_label(data.get("current_raw_name", "" if blank_names.is_empty() else blank_names.front()))
	_set_body_label_text(data.get("body_label.text", ""), true)
	
	_build_rubies()
	
	if body_label:
		body_label.visible_characters = data.get("visible_characters")

## typed dictionaries don't survive saving to json so we need this
func _set_dict_to_str_str_dict(target_variable: StringName, map: Dictionary):
	var target = get(target_variable)
	target.clear()
	for key in map.keys():
		target[key] = map.get(key)

func _strarr_to_vec2iarr(strings:Array) -> Array:
	var result := []
	
	for vec : String in strings:
		vec = vec.trim_prefix("(").trim_suffix(")")
		var parts := vec.split(",")
		result.append(Vector2i(int(parts[0]), int(parts[1])))
	
	return result

func _get_configuration_warnings() -> PackedStringArray:
	var warnings = []
	
	if not (
			choice_list is HBoxContainer or 
			choice_list is VBoxContainer or 
			choice_list is GridContainer 
			) and choice_list != null:
			warnings.append("Choice Option Container is not HBoxContainer, VBoxContainer, or GridContainer")
	if not body_label:
		warnings.append("Body Label is null")
	if not text_container:
		warnings.append("Text Container is null")
	if not name_label and name_style == NameStyle.NAME_LABEL:
		warnings.append("Name Label is null")
	elif name_style == NameStyle.NAME_LABEL and not (
			name_label is Label or  
			name_label is RichTextLabel
			):
			warnings.append("Name Label is not Label, or RichTextLabel")
	if not name_container and name_style == NameStyle.NAME_LABEL:
		warnings.append("Name Container is null")
	if show_input_prompt and not prompt_unfinished:
		warnings.append("Prompt Unfinished is null")
	if show_input_prompt and not prompt_finished:
		warnings.append("Prompt Finished is null")
	if show_input_prompt and prompt_finished == prompt_unfinished and prompt_unfinished:
		warnings.append("Avoid using the same node for Prompt Finished and Prompt Unfinished.")
	if keep_past_lines and not past_lines_container:
		warnings.append("Past Text Container is null")
	
	return warnings



func _ready() -> void:
	if Engine.is_editor_hint():
		return
	
	Parser.line_started.connect(_read_line)
	Parser.page_terminated.connect(_close)
	ParserEvents.comment.connect(_on_comment)
	ParserEvents.rollback_accepted.connect(_on_rollback_accepted)
	
	ParserEvents.body_label_text_changed.connect(_on_body_label_text_changed)
	ParserEvents.display_name_changed.connect(_on_name_label_updated)
	
	Parser._open_connection(self)
	tree_exiting.connect(Parser._close_connection)
	
	_remaining_auto_pause_duration = auto_pause_duration
	
	_body_duplicate = RichTextLabel.new()
	_body_duplicate.visible = false
	_body_duplicate.bbcode_enabled = true
	_body_duplicate.focus_mode = Control.FOCUS_NONE
	_body_duplicate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body_duplicate.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	add_child(_body_duplicate, false, Node.INTERNAL_MODE_FRONT)
	
	if body_label:
		body_label.visible_ratio = 0
		body_label.text = ""
		body_label.bbcode_enabled = true
		set_body_label(body_label)
	if name_label:
		_set_name_label_text("")
	
	if not show_input_prompt and prompt_unfinished:
		prompt_unfinished.modulate.a = 0
	if not show_input_prompt and prompt_finished:
		prompt_finished.modulate.a = 0
	
	for config : LineReaderActorConfig in actor_config.values():
		if config:
			config.changed.connect(update_body_label)
	
	emit_signal("line_reader_ready")

func _on_rollback_accepted(_page_index:int, _line_index:int, _dialine:int):
	_reverse_next_instruction = true

## Gets the prefrences that are usually set by the user. Save this to disk and apply it again with [code]apply_preferences()[/code].
func get_preferences() -> Dictionary:
	var prefs = {}
	
	prefs["text_speed"] = text_speed
	prefs["auto_continue"] = auto_continue
	prefs["auto_continue_delay"] = auto_continue_delay
	
	return prefs

## Applies the preferences that are usually set by the user. Includes keys:\n[code]text_speed[/code] (float)\n[code]auto_continue[/code] (bool)\n[code]auto_continue_delay[/code] (float)
func apply_preferences(prefs:Dictionary):
	text_speed = prefs.get("text_speed", text_speed)
	auto_continue = prefs.get("auto_continue", auto_continue)
	auto_continue_delay = prefs.get("auto_continue_delay", auto_continue_delay)

## While [member custom_blockers] is [i]greater than[/i] 0, calls to [method request_advance] will fail. This property is intended to be used by parts of the game outside of the players control, such as forcing voicelines to play out.
## If an [code]<advance>[/code] tag was hit while [member custom_blockers] was more than 0, once the last blocker is removed, LineReader will advance on its own. [member auto_continue] will also be paused while there are more than 0 blockers.
## [br]See [method add_custom_blocker], [method clear_custom_blockers], and [method remove_custom_blocker].
var custom_blockers := 0
## Adds 1 to [member custom_blockers].
func add_custom_blocker():
	call_deferred("_set_custom_blockers", custom_blockers + 1)
## Removes [b]all[/b] [member custom_blockers].
func clear_custom_blockers():
	call_deferred("_set_custom_blockers", 0)
## Subtracts 1 from [member custom_blockers].
func remove_custom_blocker():
	call_deferred("_set_custom_blockers", custom_blockers - 1)

func _set_custom_blockers(new_value:int):
	custom_blockers = new_value
	_was_advance_blocked = _is_advance_blocked(false, false)
	_update_input_prompt(0)


## Polls the internal state of this [LineReader].
## Call this function before calling [method request_advance] to know if the
## internal call of [method _advance] will succeed, for instance if you
## need to cache something beforehand.
func can_advance(include_warnings:=false, include_auto_continue:=true) -> bool:
	return not _is_advance_blocked(include_warnings, include_auto_continue)

var _yield_instruction_to_advance := false
func _is_advance_blocked(include_warnings:=false, include_auto_continue:=true) -> bool:
	if Engine.is_editor_hint():
		return false
	if skillcheck_delay > 0:
		if include_warnings:
			push_warning("Cannot advance because skillcheck_delay > 0.")
		return true
	if _lead_time > 0:
		if include_warnings:
			push_warning("Cannot advance because _lead_time > 0.")
		return true
	if Parser.paused:
		if warn_advance_on_parser_paused and include_warnings:
			push_warning("Cannot advance because Parser.paused is true.")
		return true
	if is_executing:
		if warn_advance_on_executing and include_warnings and not _yield_instruction_to_advance:
			push_warning("Cannot advance because is_executing is true.")
		return true
	if terminated:
		if warn_advance_on_terminated and include_warnings:
			push_warning("Cannot advance because terminated is true.")
		return true
	if auto_continue and include_auto_continue:
		if warn_advance_on_auto_continue and include_warnings:
			push_warning("Cannot advance because auto_continue is true.")
		return true
	if awaiting_inline_call:
		if warn_advance_on_awaiting_inline_call and include_warnings:
			push_warning("Cannot advance because _awaiting_inline_call is true.")
		return true
	if _is_choice_presented() and block_advance_during_choices:
		if warn_advance_on_choices_presented and include_warnings:
			push_warning("Cannot advance because choices are presented and block_advance_during_choices is true.")
		return true
	if custom_blockers > 0:
		if warn_advance_on_custom_blockers and include_warnings:
			push_warning("Cannot advance because custom_blockers > 0.")
		return true
	return false

## Advances the interpreting of lines from the input file if possible. Will push an appropriate warning if not possible.
func request_advance():
	if _is_advance_blocked(true):
		return
	
	_advance()

## Advances the reading of lines directly. Do not call this directly. Use [method request_advance] instead.
func _advance():
	_last_visible_characters = 0
	_last_visible_ratio = 0
	_text_delay = 0
	_yield_instruction_to_advance = false
	_reverse_next_instruction = false
	if auto_continue:
		_auto_continue_duration = auto_continue_delay
	if _showing_text:
		if body_label.visible_ratio >= 1.0:
			if _dialog_line_index >= _dialog_lines.size() - 1:
				_remaining_prompt_delay = input_prompt_delay
				emit_signal("line_finished", line_index)
			else:
				_remaining_prompt_delay = input_prompt_delay
				_set_dialog_line_index(_dialog_line_index + 1)
		else:
			if not allow_mid_line_advance:
				if body_label.visible_characters != _get_end_of_chunk_position():
					push_warning("Cannot advance because allow_mid_line_advance is false and you're not at the end of the chunk.")
					return false
			if _next_pause_position_index < _pause_positions.size():
				body_label.visible_characters = _get_end_of_chunk_position() 
				if _next_pause_type != _PauseTypes.END_OF_LINE:
					if _next_pause_position_index < _pause_positions.size() - 1:
						_next_pause_position_index += 1
					_find_next_pause()
				elif _auto_advance:
					_auto_advance = false
					_advance()
				_remaining_prompt_delay = input_prompt_delay
	else:
		emit_signal("line_finished", line_index)
	
	_lead_time = 0.0
	_full_word_timer = 0.0
	ParserEvents.advanced.emit()

## Go back up the dialogue tree, if possible. Pushes an appropriate warning if it fails.
func request_rollback() -> void:
	if Parser.paused:
		push_warning("Cannot go back because Parser.paused is true.")
		return
	if is_executing:
		push_warning("Cannot go back because is_executing is true.")
		return
	if terminated:
		push_warning("Cannot go back because terminated is true.")
		return
	Parser.rollback()

## Pauses the Parser and hides all controls uif [param hide_controls] is [code]true[/code] (default). Useful for reacting to game events outside the line reader. [br]
## [b]Call [method continue_after_interrupt] afterwards to cleanly resume.[/b]
## @experimental
func interrupt(hide_controls := true):
	ParserEvents.line_reader_interrupted.emit(self)
	Parser.set_paused(true)
	if hide_controls:
		for key in _UI_PROPERTIES:
			visibilities_before_interrupt[key] = get(key).visible
			get(key).visible = false

## Call this after calling [method interrupt] to cleanly resume the reading of lines.[br]
## Takes in optional arguments to be passed to [Parser] upon continuing. If [param read_page] is [code]-1[/code] (default), the Parser will read exactly where it left off.
## @experimental
func continue_after_interrupt(read_page := -1, read_line := 0):
	for key in _UI_PROPERTIES:
		if not visibilities_before_interrupt.has(key):
			push_warning("Visibilities after interrupt have not been set")
		else:
			get(key).visible = visibilities_before_interrupt[key]
	
	if read_page != -1:
		Parser.read_page(read_page, read_line)
	Parser.set_paused(false)
	ParserEvents.line_reader_resumed_after_interrupt.emit(self)

func get_ui_visibilities() -> Dictionary:
	var result := {}
	for property in _UI_PROPERTIES:
		if not get(property): continue
		result[property] = get(property).visible
	return result

func apply_ui_visibilities(data:Dictionary):
	for property in data.keys():
		var prop = get(property)
		if not prop: continue
		prop.set("visible", data.get(property))

func _on_instruction_wrapped_completed():
	if _yield_instruction_to_advance:
		return
	emit_signal("line_finished", line_index)

func _close(_terminating_page):
	terminated = true

var _last_text_line_id : String
func _read_line(new_line: Dictionary):
	_line_data = new_line
	var skip : bool = _line_data.get("skip", false)
	line_index = new_line.get("meta.line_index")
	line_type = int(_line_data.get("line_type"))
	terminated = false
	if not skip:
		ParserEvents.line_started.emit(line_index)
	
	var eval = _evaluate_conditionals(_line_data.get("conditionals"))
	var conditional_is_true : bool = eval[0]
	var behavior : Conditionals.Behavior = eval[1]
	
	var last_line_index:int
	if line_type == DIISIS.LineType.FOLDER:
		var range = _line_data.get("content", {}).get("range", 0)
		last_line_index = line_index + range
	else:
		last_line_index = line_index
	
	if skip:
		emit_signal("line_finished", last_line_index)
		ParserEvents.line_skipped.emit()
		return
	
	if behavior == Conditionals.Behavior.SHOW or behavior == Conditionals.Behavior.ENABLE:
		if not conditional_is_true:
			emit_signal("line_finished", last_line_index)
			return
	if behavior == Conditionals.Behavior.HIDE or behavior == Conditionals.Behavior.DISABLE:
		if conditional_is_true:
			emit_signal("line_finished", last_line_index)
			return
	
	var raw_content = _line_data.get("content")
	var content = _line_data.get("content").get("content")
	var content_address
	var choices
	if line_type == DIISIS.LineType.CHOICE:
		choices = _line_data.get("content").get("choices")
	if line_type == DIISIS.LineType.TEXT:
		_last_text_line_id = raw_content.get("text_id")
		content = Parser.get_text(_last_text_line_id)
		if content.begins_with("<fbrf:"):
			var tag : String = content.substr(0, content.find(">") + 1)
			if content.trim_prefix(tag).is_empty():
				var func_name : String = content.trim_prefix("<fbrf:").trim_suffix(">")
				var full_body_replacement : String = call_from_string(func_name, CallMode.FUNC)
				content = full_body_replacement
	var content_name = _line_data.get("content").get("name")
	
	text_container.visible = _can_text_container_be_visible()
	_showing_text = line_type == DIISIS.LineType.TEXT
	if choice_container:
		choice_container.visible = line_type == DIISIS.LineType.CHOICE
	
	# register facts
	var facts = _line_data.get("facts", {}).get("fact_data_by_name", {})
	
	for f in facts.values():
		Parser.change_fact(f)
	
	if not show_input_prompt and prompt_unfinished:
		prompt_unfinished.modulate.a = 0
	if not show_input_prompt and prompt_finished:
		prompt_finished.modulate.a = 0
	
	match line_type:
		DIISIS.LineType.TEXT:
			reparse_text()
		DIISIS.LineType.CHOICE:
			var auto_switch : bool = raw_content.get("auto_switch")
			_set_choice_title_or_warn(Parser.get_text(raw_content.get("title_id"), true))
			_build_choices(choices, auto_switch)
		DIISIS.LineType.INSTRUCTION:
			var text : String
			var delay_before: float
			var delay_after: float
			
			var instruction_content : Dictionary = _line_data.get("content")
			if _reverse_next_instruction and not instruction_content.get("meta.has_reverse"):
				_reverse_next_instruction = false
				_remaining_prompt_delay = input_prompt_delay
				return
			
			if not _reverse_next_instruction:
				text = instruction_content.get("meta.text")
				_has_received_execute_callback = new_line.get("content").get("advance_yield", false)
				_yield_instruction_to_advance = _has_received_execute_callback
			else:
				text = instruction_content.get("meta.reverse_text", "")
			
			if (not _reverse_next_instruction) or text.is_empty():
				delay_before = new_line.get("content").get("delay_before")
				delay_after = new_line.get("content").get("delay_after")
			else:
				delay_before = 0.0
				delay_after = 0.0
			
			if _reverse_next_instruction:
				_remaining_prompt_delay = input_prompt_delay
				
				return
			
			_wrapper_execute(text, delay_before, delay_after)
		DIISIS.LineType.FOLDER:
			if not _line_data.get("content", {}).get("meta.contents_visible", true):
				push_warning(str("Line ", line_index, " was an invisible folder. It will get read regardless."))
			emit_signal("line_finished", line_index)
	
	_remaining_prompt_delay = input_prompt_delay
	
	_reverse_next_instruction = false
	
	#text_container.visible = _can_text_container_be_visible()
	#_showing_text = line_type == DIISIS.LineType.TEXT
	#if choice_container:
		#choice_container.visible = line_type == DIISIS.LineType.CHOICE
	
	# only add addresses to the trail if we actually visit them from a player's perspective
	# if we skip them through conditionals, they shouldn't be added
	var new_address := str(Parser.page_index, ".", line_index)
	Parser.address_trail.append(new_address)
	if Parser.address_trail_index >= Parser.address_trail.size():
		Parser.address_trail_index = Parser.address_trail.size() - 1


## Returns the current dialog line index. See [method reparse_text].
func get_dialine() -> int:
	return _dialog_line_index


## @experimental
## Fetches the full text data for this Text Line. Can be used in conjunction with [method get_dialine] to make dynamic localization (l10n) work.
## [br][b]Note:[/b] Currently unsure if switching this while not currently being inside a Text Line breaks things. But seems to be stable?
func reparse_text(dialine := 0):
	#if line_type != DIISIS.LineType.TEXT:
		#push_warning("Can only reparse text while the current line type is Text. if you want to switch locales, consider (read: try out idk this shit) storing the new locale and then reparse on the next time the linetype switches to Text")
		#return
	
	var content : String = Parser.get_text(_last_text_line_id)
	
	if str(content).is_empty():
		emit_signal("line_finished", line_index)
		return
	
	
	content = DIISIS.remove_leading_tabs(content)
	
	if Parser.use_dialog_syntax:
		content = _replace_lc_tags(content)
	
	if Parser.use_dialog_syntax or chatlog_enabled:
		var lines = content.split("[]>")
		_dialog_actors.clear()
		_dialog_lines.clear()
		for l : String in lines:
			if l.is_empty():
				continue
			
			var actor_name = l.split(":")[0]
			_dialog_actors.append(actor_name)
			var line : String = l.trim_prefix(str(actor_name, ":"))
			line = _trim_trimmables(line)
			if chatlog_enabled:
				actor_name = _trim_syntax_and_emit_dialog_line_args(actor_name)
				
				var actor_prefix := ""
				if not actor_name in blank_names:
					actor_prefix = _get_actor_name(actor_name) + ": "
				
				var body_prefix : String = get_actor_config_property("body_label_prefix", actor_name, "")
				var body_suffix : String = get_actor_config_property("body_label_suffix", actor_name, "")
				if chatlog_enabled and not chatlog_include_body_label_actor_prefix:
					body_prefix = ""
				if chatlog_enabled and not chatlog_include_body_label_actor_suffix:
					body_suffix = ""
				
				var pair = _get_actor_color_prepend_tag_pair(actor_name)
				line = str(
					pair[0],
					actor_prefix,
					pair[1] if not chatlog_tint_full_line else "",
					body_prefix,
					line,
					body_suffix,
					pair[1] if chatlog_tint_full_line else "",
					)
				
				line = str(
					chatlog_line_prefix,
					line,
					chatlog_line_suffix,
				)
			_dialog_lines.append(line)
		
		
		if chatlog_enabled and chatlog_fuse_lines:
			var chat_text := "\n".join(PackedStringArray(_dialog_lines))
			_dialog_lines.clear()
			_dialog_lines = [chat_text]
			_dialog_actors.clear()
			_dialog_actors = [""]
	else:
		_dialog_lines = content.split("<lc>")
		_dialog_actors.clear()
		for i in _dialog_lines.size():
			_dialog_actors.append("")
	
	_dialog_lines = _replace_tags(_dialog_lines)
	_dialog_lines = _replace_control_sequences(_dialog_lines)
	_dialog_lines = _dialog_lines.duplicate(true)
	_set_dialog_line_index(dialine)


# returns index, string pair
func _find_next_speaking_line_index(text : String, from : int) -> Array:
	var next_break_index : int = -1
	var next_break_string : String = ""
	if _single_words:
		var scan_index := from
		while scan_index < text.length():
			if text[scan_index] == " ":
				next_break_index = scan_index
				next_break_string = " "
				break
			if text[scan_index] == "<":
				scan_index = text.find(">", scan_index)
				if scan_index == -1:
					break
			if text[scan_index] == "[":
				scan_index = text.find("]", scan_index)
				if text.length() >= scan_index + 3:
					if (
					text[scan_index + 1] == "i" and
					text[scan_index + 2] == "m" and
					text[scan_index + 3] == "g"):
						scan_index = text.find("[/img]", scan_index) + 4
					elif (
						text[scan_index + 1] == "u" and
						text[scan_index + 2] == "r" and
						text[scan_index + 3] == "l"):
							scan_index = text.find("[/url]", scan_index) + 4
				if scan_index == -1:
					break
			scan_index += 1
		#var space_pos := text.find(" ", from)
		#if space_pos > -1:
			#var tag_end := max(text.find(">"), text.find("]"))
			#if tag_end > space_pos:
				#space_pos = text.find(" ", tag_end)
			#if space_pos != -1:
				#next_break_index = space_pos
				#next_break_string = " "
	
	var lc_position := text.find("<lc>", from)
	if lc_position < next_break_index and lc_position != -1:
		next_break_index = lc_position
		next_break_string = "<lc>"
	if next_break_index == -1 and lc_position != -1:
		next_break_index = lc_position
		next_break_string = "<lc>"
	
	return [next_break_index, next_break_string]





## Goes to each <lc> tag and replaces it with []> syntax appropriate to the preceeding actor
func _replace_lc_tags(full_line_text:String) -> String:
	var r := _find_next_speaking_line_index(full_line_text, 0)
	var next_break_index : int = r[0]
	var next_break_string : String = r[1]
	
	while next_break_index != -1:
		var context_start := full_line_text.rfind("[]>", next_break_index)
		var actor : String
		if full_line_text.find("{", context_start) != -1:
			var context_end : int = min(
				full_line_text.find("{", context_start),
				full_line_text.find(":", context_start))
			actor = full_line_text.substr(context_start + 3, context_end - (context_start + 3))
		else:
			var context_end : int = full_line_text.find(":", context_start)
			actor = full_line_text.substr(context_start + 3, context_end - (context_start + 3))
		# handle single words
		full_line_text = full_line_text.erase(next_break_index, next_break_string.length())
		full_line_text = full_line_text.insert(next_break_index, "\n[]>%s:" % actor)
		
		# handle suingle words again
		r = _find_next_speaking_line_index(full_line_text, next_break_index)
		next_break_index = r[0]
		next_break_string = r[1]
	
	return full_line_text


func _get_prepend_separator_sequence() -> String:
	var sep : String
	if inline_name_separator == "\\n":
		sep = "\n"
	else:
		sep = inline_name_separator
	
	return str(" " if inline_name_space_prefix else "", sep, " " if inline_name_space_suffix else "")

func _get_end_of_chunk_position() -> int:
	if _pause_positions.size() == 0:
		return body_label.get_parsed_text().length()
	elif _pause_types[_next_pause_position_index] == _PauseTypes.END_OF_LINE:
		return body_label.get_parsed_text().length()
	else:
		return _pause_positions[_next_pause_position_index] - 4 * _next_pause_position_index# - prepend_offset

func _get_current_text_speed() -> float:
	if custom_text_speed_override > 0:
		return custom_text_speed_override
	
	var current_text_speed := text_speed
	if body_label.visible_characters < _text_speed_by_character_index.size() and body_label.visible_characters != -1:
		var value = _text_speed_by_character_index[body_label.visible_characters]
		current_text_speed = value if value != -1 else text_speed
	
	return current_text_speed

# we use physics process because there's a delta spike on startup and that can mess with _full_word_timer
# and afaik there's no other reason to use either process or physics process
func _physics_process(delta: float) -> void:#(delta: float) -> void:
	# this is a @tool script so this prevents the console from getting flooded
	if Engine.is_editor_hint():
		return
	
	if Parser.paused:
		return
	
	var new_block := _is_advance_blocked(false, include_auto_continue_in_accept_advance_signal)
	if _was_advance_blocked != new_block:
		if new_block:
			emit_signal("stop_accepting_advance")
		else:
			emit_signal("start_accepting_advance")
	_was_advance_blocked = new_block
	_update_input_prompt(delta)
	
	if is_executing:
		if _delay_before > 0:
			_delay_before -= delta
			return
		
		if not _has_executed:
			ParserEvents.instruction_started_after_delay.emit(execution_text, _delay_before)
			_has_executed = true
			_has_received_execute_callback = not _execute(execution_text)
		
		if not _has_received_execute_callback:
			return
		
		if _delay_after > 0:
			if _delay_after_max == _delay_after:
				ParserEvents.instruction_completed.emit(execution_text, _delay_after_max)
			_delay_after -= delta
			if _delay_after <= 0:
				ParserEvents.instruction_completed_after_delay.emit(execution_text, _delay_after_max)
				_emitted_complete = true
			return
		elif not _emitted_complete:
			ParserEvents.instruction_completed.emit(execution_text, _delay_after_max)
		
		_on_instruction_wrapped_completed()
		ParserEvents.instruction_completed_after_delay.emit(execution_text, _delay_after_max)
		
		is_executing = false
		return
	
	if _showing_text:
		if _text_delay > 0:
			_text_delay -= delta
			return
		if skillcheck_delay > 0:
			skillcheck_delay -= delta
			return
	
	
	var visible_characters_before_inline_call = body_label.visible_characters
	if awaiting_inline_call:
		return
	
	if _lead_time > 0:
		_lead_time -= delta
		return
	
	var current_text_speed := _get_current_text_speed()
	if _next_pause_position_index < _pause_positions.size() and _next_pause_position_index != -1:
		_find_next_pause()
	if body_label.visible_characters < _get_end_of_chunk_position():
		if current_text_speed == MAX_TEXT_SPEED:
			body_label.visible_characters = _get_end_of_chunk_position()
		else:
			var parsed_text := body_label.get_parsed_text()
			var old_text_length : int = body_label.visible_characters
			if _full_words:
				var next_space_position = parsed_text.find(" ", body_label.visible_characters + 1) + 1
				if next_space_position == 0:
					next_space_position = -1
				if body_label.visible_ratio != 1:
					_full_word_timer -= delta
				if _full_word_timer <= 0 or old_text_length == 0:
					body_label.visible_characters = min(next_space_position, _get_end_of_chunk_position())
					_full_word_timer = (MAX_TEXT_SPEED / current_text_speed) * delta * 5.0 # avg word length whatever
			else:
				body_label.visible_ratio += get_body_label_progress_step(float(current_text_speed), parsed_text, delta)
			# fast text speed can make it go over the end  of the chunk
			body_label.visible_characters = min(body_label.visible_characters, _get_end_of_chunk_position())
			if old_text_length != body_label.visible_characters:
				ParserEvents.visible_characters_changed.emit(old_text_length, body_label.visible_characters)
				
				var vis := body_label.visible_characters
				if vis == -1:
					vis = body_label.get_parsed_text().length()
				
				
				var can_get_input : bool = (_next_pause_type in [_PauseTypes.MANUAL, _PauseTypes.END_OF_LINE] and body_label.visible_characters == _get_end_of_chunk_position()) or body_label.visible_characters == -1
				if _terminator_node_incomplete:
					_terminator_node_incomplete.position = get_body_label_text_draw_pos(vis) + terminator_offset
					_terminator_node_incomplete.visible = not can_get_input
				if _terminator_node_complete:
					_terminator_node_complete.position = get_body_label_text_draw_pos(vis) + terminator_offset
					_terminator_node_complete.visible = can_get_input
	
	elif _remaining_auto_pause_duration > 0 and _next_pause_type == _PauseTypes.AUTO:
		var last_dur = _remaining_auto_pause_duration
		_remaining_auto_pause_duration -= delta
		if last_dur > 0 and _remaining_auto_pause_duration <= 0:
			_next_pause_position_index += 1
			_find_next_pause()
			_remaining_auto_pause_duration = auto_pause_duration
	
	for label : RubyLabel in _ruby_labels:
		label.handle_parent_visible_characters(body_label.visible_characters)
	
	var new_characters_visible_so_far = body_label.get_parsed_text().substr(0, body_label.visible_characters)
	var new_characters : String = new_characters_visible_so_far.trim_prefix(_characters_visible_so_far)
	if " " in new_characters:
		var split_new_characters : Array = new_characters.split(" ")
		for s in split_new_characters:
			s = _remove_symbols(s)
		_started_word_buffer += split_new_characters[0]
		_remove_spaces_and_send_word_read_event(_remove_symbols(_started_word_buffer))
		var i = 1
		while i < split_new_characters.size() - 1:
			_remove_spaces_and_send_word_read_event(_remove_symbols(split_new_characters[i]))
			i += 1
		_started_word_buffer = split_new_characters.back()
	else:
		_started_word_buffer += new_characters
		if body_label.text.ends_with(_started_word_buffer):
			if not _started_word_buffer.is_empty():
				_remove_spaces_and_send_word_read_event(_remove_symbols(_started_word_buffer))
				_started_word_buffer = ""
	_characters_visible_so_far = new_characters_visible_so_far
	if _characters_visible_so_far.length() == body_label.get_parsed_text().length() and not _started_word_buffer.is_empty():
		var split_rest : Array = _started_word_buffer.split(" ")
		for word : String in split_rest:
			_remove_spaces_and_send_word_read_event(_remove_symbols(word))
		_started_word_buffer = ""
			
	
	if current_text_speed < MAX_TEXT_SPEED:
		if _last_visible_ratio < 1.0 and body_label.visible_ratio >= 1.0:
			ParserEvents.body_label_filled.emit()
		if _last_visible_ratio != body_label.visible_ratio:
			ParserEvents.body_label_visible_ratio_changed.emit(body_label.visible_ratio)
		if _last_visible_characters != body_label.visible_characters:
			ParserEvents.body_label_visible_characters_changed.emit(body_label.visible_characters)
		
	for pos : int in _call_strings:
		if _can_handle_text_position(pos, "_called_positions"):
			_call_from_position(pos)
	if awaiting_inline_call:
		body_label.visible_characters = visible_characters_before_inline_call
	for pos : int in _comments:
		if _can_handle_text_position(pos, "_handled_comments"):
			_emit_comment(pos)
	
	_last_visible_ratio = body_label.visible_ratio
	_last_visible_characters = body_label.visible_characters
	if body_label.get_parsed_text().length() == body_label.visible_characters:
		_last_visible_characters = -1
		_last_visible_ratio = 0
	
	if _is_advance_blocked(false, false):
		return
	
	if _last_visible_characters == -1 and _auto_advance:
		_advance()
		_auto_advance = false
		return
	
	if auto_continue:
		if not line_type == DIISIS.LineType.TEXT:
			return
		if _pause_types.is_empty() or _next_pause_position_index < 0:
			return
		if _pause_types[_next_pause_position_index] == _PauseTypes.AUTO:
			return
		if body_label.visible_characters >= _pause_positions[_next_pause_position_index] - 4 * _next_pause_position_index or body_label.visible_characters == -1:
			_auto_continue_duration -= delta
			if _auto_continue_duration <= 0.0:
				_advance()


func _can_handle_text_position(pos: int, tracker_array:StringName) -> bool:
	return (
			((not get(tracker_array).has(pos)) and _last_visible_characters >= pos) or
			(pos >= _last_visible_characters and pos <= body_label.visible_characters) or
			body_label.visible_characters == -1
		)


func _remove_spaces_and_send_word_read_event(word: String):
	word = word.replace(" ", "")
	ParserEvents.word_read.emit(word)


func _remove_symbols(from: String, symbols:=non_word_characters) -> String:
	var s = from
	
	for c in symbols:
		s = s.replace(c, " ")
	
	return s


func _update_input_prompt(delta:float):
	if (not show_input_prompt) or _is_advance_blocked():
		if prompt_finished:
			prompt_finished.visible = false
		if prompt_unfinished:
			prompt_unfinished.visible = false
		return
	
	if show_input_prompt:
		if not prompt_unfinished:
			push_error("show_input_prompt is true but prompt_unfinished not set. Either disable show_input_prompt or set prompt_unfinished.")
			return
		if not prompt_finished:
			push_error("show_input_prompt is true but prompt_finished not set. Either disable show_input_prompt or set prompt_finished.")
			return
	
	var prompt_visible: bool

	if body_label.visible_ratio >= 1.0:
		prompt_visible = true
	elif _next_pause_position_index > _pause_positions.size() and _next_pause_position_index != -1:
		prompt_visible = true
	elif _pause_positions.size() > 0 and _next_pause_type == _PauseTypes.MANUAL:
		if body_label.visible_characters == _pause_positions[_next_pause_position_index] - 4 * _next_pause_position_index:
			prompt_visible = true
		else:
			prompt_visible = false
	else:
		prompt_visible = false
	
	if body_label.visible_characters < _get_end_of_chunk_position():
		prompt_visible = false
		if body_label.visible_characters == -1:
			prompt_visible = true
	
	if is_executing:
		prompt_visible = false
	if not prompt_visible:
		prompt_unfinished.modulate.a = 0
		prompt_finished.modulate.a = 0
		return
	else:
		if _remaining_prompt_delay > 0.0:
			_remaining_prompt_delay -= delta
			return
	
	# Order of operations is important. since both prompts may be the same node, we want to ensure something is visible if appropriate.
	var target_prompt:Control
	if body_label.visible_ratio >= 1.0:
		target_prompt = prompt_finished
		prompt_unfinished.visible = false
		prompt_finished.visible = true
	else:
		target_prompt = prompt_unfinished
		prompt_finished.visible = false
		prompt_unfinished.visible = true
	
	target_prompt.modulate.a = lerp(target_prompt.modulate.a, 1.0, input_prompt_lerp_weight)



class TagSequenceEndFinder:
	var tag_string : String
	var end_index : int

## Ok so: Having 2 or more tags at the same index (after parsing) deleted
## all tags beyond the first one if the function funnel was enabled.[br][br]
## e.g. [code]text, <comment:first comment><comment:second comment>more text[/code], would have the second
## comment deleted.[br][br]
## this finds the end of any chain of tags (assuming there's no spaces between them)
## I think this works but maybe there's some obscure case where it breaks idk[br]
## tldr: keep an eye out nyan
func _get_tag_sequence_end(text : String, from := 0) -> TagSequenceEndFinder:
	var scan_index := from
	var better_text := ""
	while scan_index != -1:
		var pairs := [
			["[", "]"],
			["<", ">"],
			["&", ";"],
		]
		var found_pair := false
		for pair in pairs:
			var s1 : String = pair[0]
			var s2 : String = pair[1]
			if scan_index >= text.length():
				break
			if text[scan_index] == s1 and text.find(s2, scan_index) != -1:
				var sub = text.substr(scan_index, text.find(s2, scan_index + 1) + 1 - scan_index)
				better_text += sub
				scan_index = text.find(s2, scan_index + 1) + 1
				found_pair = true
		
		if not found_pair:
			break
	var r := TagSequenceEndFinder.new()
	r.end_index = scan_index
	r.tag_string = better_text
	return r
	

func _replace_tags(lines:Array) -> Array:
	for call in body_label_function_funnel:
		var i := 0
		while i < lines.size():
			var text : String = lines[i]
			
			var a : TagSequenceEndFinder = _get_tag_sequence_end(text)
			var scan_index :int= a.end_index
			var better_text :String= a.tag_string
			var security := 999
			var last_tag : String
			
			while scan_index < text.length():
				security -= 1
				if security < 0:
					push_warning("FUCK")
					break
				var segment_start_index : int
				var ampersand := false
				if text[scan_index] == "[":
					segment_start_index = text.find("]", scan_index) + 1
				elif text[scan_index] == "<":
					segment_start_index = text.find(">", scan_index) + 1
				elif text[scan_index] == "&":
					ampersand = true
					segment_start_index = text.find(";", scan_index) + 1
				else:
					segment_start_index = scan_index
				var segment_end_index : int = text.length()
				if text.find("[", segment_start_index) != -1:
					segment_end_index = min(segment_end_index, text.find("[", segment_start_index))
				if text.find("<", segment_start_index) != -1:
					segment_end_index = min(segment_end_index, text.find("<", segment_start_index))
				if text.find("&", segment_start_index) != -1:
					ampersand = true
					segment_end_index = min(segment_end_index, text.find("&", segment_start_index))
				scan_index = segment_end_index + 1
				
				# NOTE before, there was some other horrible hack here
				# I *think* this fixes the dual-tag bug and makes the code shorter
				# idk blame this in git if you wanna know where we came from
				var b : TagSequenceEndFinder = _get_tag_sequence_end(text, scan_index)
				if b.end_index > 0:
					scan_index = b.end_index
				
				var nontag_text := text.substr(segment_start_index, segment_end_index - segment_start_index)
				last_tag = text.substr(segment_end_index, scan_index - segment_end_index)
				
				if not last_tag in ["[/img]", "[/url]"]:
					nontag_text = str(callv_custom(call, [nontag_text]))
				better_text += nontag_text
				better_text += last_tag
			
			lines[i] = better_text
			i += 1
	
	var i := 0
	var result := []
	while i < lines.size():
		var new_text:String = lines[i]
		var scan_index := 0
		var text_length := new_text.length()
		while scan_index < text_length:
			if new_text[scan_index] == "<":
				var name_tag = new_text.find("<name:", scan_index) == scan_index
				var clname_tag = new_text.find("<clname:", scan_index) == scan_index
				if new_text.find("<var:", scan_index) == scan_index:
					var local_scan_index := scan_index
					var control_to_replace := ""
					var var_name := ""
					var start_reading_var_name := false
					while new_text[local_scan_index] != ">":
						control_to_replace += new_text[local_scan_index]
						if start_reading_var_name:
							var_name += new_text[local_scan_index]
						if new_text[local_scan_index] == ":":
							start_reading_var_name = true
						local_scan_index += 1
					var_name = var_name.trim_suffix(">")
					control_to_replace += ">"
					new_text = new_text.replace(control_to_replace, str(_get_property_from_self_or_autoload(var_name)))
				elif new_text.find("<func:", scan_index) == scan_index:
					var local_scan_index := scan_index + 6
					var func_text := ""
					while new_text[local_scan_index] != ">":
						func_text += new_text[local_scan_index]
						local_scan_index += 1
					new_text = new_text.replace(str("<func:", func_text, ">"), call_from_string(func_text, CallMode.FUNC))
				elif name_tag or clname_tag:
					var local_scan_index := scan_index
					var control_to_replace := ""
					var name_key := ""
					var start_reading_name_key := false
					while new_text[local_scan_index] != ">":
						control_to_replace += new_text[local_scan_index]
						if start_reading_name_key:
							name_key += new_text[local_scan_index]
						if new_text[local_scan_index] == ":":
							start_reading_name_key = true
						local_scan_index += 1
					name_key = name_key.trim_suffix(">")
					control_to_replace += ">"
					if name_tag:
						new_text = new_text.replace(control_to_replace, _get_actor_name(name_key))
					elif clname_tag:
						new_text = new_text.replace(control_to_replace, _get_actor_name(name_key))
				elif new_text.find("<fact:", scan_index) == scan_index:
					var local_scan_index := scan_index
					var control_to_replace := ""
					var fact_name := ""
					var start_reading_var_name := false
					while new_text[local_scan_index] != ">":
						control_to_replace += new_text[local_scan_index]
						if start_reading_var_name:
							fact_name += new_text[local_scan_index]
						if new_text[local_scan_index] == ":":
							start_reading_var_name = true
						local_scan_index += 1
					fact_name = fact_name.trim_suffix(">")
					control_to_replace += ">"
					new_text = new_text.replace(control_to_replace, str(Parser.get_fact(fact_name)))
				
			text_length = new_text.length()
			scan_index += 1
		result.append(new_text)
		i += 1
	return result

func _replace_control_sequences(lines:Array) -> Array:
	var result := []
	var i := 0
	while i < lines.size():
		var new_text:String = lines[i]
		new_text = new_text.replace("\\n", "\n")
		new_text = new_text.replace("\\t", "\t")
		result.append(new_text)
		i += 1
	return result

# returns if it can go back
func _attempt_read_previous_dialine() -> bool:
	var dialog_line_failure := false
	if _dialog_line_index <= 0:
		dialog_line_failure = true
	else:
		_set_dialog_line_index(_dialog_line_index - 1, true)
		return true
	
	if dialog_line_failure:
		return false
	
	return true

# wrapper should be prefix or suffix
func _get_contextual_actor_body_wrapper(wrapper:String) -> String:
	if chatlog_enabled:
		if get(str("chatlog_include_body_label_actor_", wrapper)):
			return get_actor_config_property(str("body_label_", wrapper), current_raw_name, "")
	else:
		return get_actor_config_property(str("body_label_", wrapper), current_raw_name, "")
	return ""



func _insert_strings_in_current_dialine():
	var new_text : String = _dialog_lines[_dialog_line_index]
	new_text = _trim_trimmables(new_text)
	var ends_with_advance := new_text.ends_with("<advance>")
	new_text = new_text.trim_suffix("<advance>")
	
	var amp_index := new_text.find("&")
	while amp_index != -1:
		var semicolon_index := new_text.find(";", amp_index)
		var has_semicolon := semicolon_index != -1
		if not has_semicolon:
			push_warning("Text contains a \"&\". Consider using an HTML entity (&amp;) instead.")
			break
		var sub := new_text.substr(amp_index, semicolon_index - amp_index + 1)
		if not sub in DIISIS.HTML_ENTITIES.keys():
			push_warning("Unrecognized HTML entity %s" % sub)
			break
		amp_index = new_text.find("&", amp_index + 1)
	
	for entity in DIISIS.HTML_ENTITIES.keys():
		new_text = new_text.replace(entity, DIISIS.HTML_ENTITIES.get(entity))
	
	var contextual_prefix := _get_contextual_actor_body_wrapper("prefix")
	var contextual_suffix := _get_contextual_actor_body_wrapper("suffix")
	
	var body_prefix_to_use := body_label_prefix
	var body_suffix_to_use := body_label_suffix
	
	_prepend_length = 0
	# prepend name
	if name_style == NameStyle.PREPEND and (not current_raw_name in blank_names) and (not chatlog_enabled) and (not _is_skillcheck_line(new_text)):
		new_text = new_text.trim_prefix(_full_prefix) # when calling set_actor_config_property mid line, the previous prefix is still here so we need to clean it up
		
		_full_prefix = _get_full_prefix(current_raw_name)
		
		if put_prefixes_after_prepends:
			new_text = str(
				_full_prefix,
				body_prefix_to_use,
				contextual_prefix,
				new_text
			)
			body_prefix_to_use = "" # prevent getting used a few lines down
			contextual_prefix = ""
		else:
			new_text = str(
				_full_prefix,
				new_text
				)
		
		var label := RichTextLabel.new()
		label.bbcode_enabled = true
		add_child(label, false, Node.INTERNAL_MODE_BACK)
		label.text = _full_prefix
		_prepend_length = label.get_parsed_text().length()
		label.queue_free()
	
	
	
	if _is_skillcheck_line(new_text) and put_prefixes_after_prepends:
		body_prefix_to_use = ""
		contextual_prefix = ""
	
	new_text = str(
		body_prefix_to_use,
		contextual_prefix,
		new_text,
		contextual_suffix,
		body_suffix_to_use,
		)
	
	for word in body_label_word_wrappers.keys():
		var wrapper : PackedStringArray = body_label_word_wrappers.get(word).split(" ")
		if wrapper.size() != 2:
			push_error(str("Word ", word, " has invalid wrapper!"))
			continue
		new_text = new_text.replace(word, str(wrapper[0], word, wrapper[1]))
	
	if ends_with_advance:
		new_text = str(new_text, "<advance>")
	
	_dialog_lines[_dialog_line_index] = new_text



func _is_skillcheck_line(line_text : String) -> bool:
	return (line_text.begins_with("<skillcheck") or
		line_text.begins_with("<fail") or
		line_text.begins_with("</skillcheck") or 
		line_text.begins_with(_get_skill_roll_last_result_string()))

## Returns true if successful and the success block is to be read. If this returns false,
## the <fail> fallback block is used. Note that you cannot implement additional
## skillchecks in fail blocks.
func _skill_roll(skill : String, threshold : int) -> bool:
	push_warning("function _skill_roll was called but not overwritten. Please implement your own in a LineReader-derived script, as the default implementation always returns true.")
	var success := true
	_last_skill = skill
	_last_skill_success = success
	skillcheck_delay = 1.0
	return success

var _last_skill : String
var _last_skill_success : bool

func _get_skill_roll_last_result_string() -> String:
	return str(_last_skill, " : ", "success" if _last_skill_success else "failed")


func _get_skill_roll_prepend_separator_string() -> String:
	return " - "


func _get_skillcheck_prepend_text(skillcheck_name, skillcheck_value) -> String:
	return "%s[%s] - " % [skillcheck_name, skillcheck_value]


var _ruby_strings := []
var _ruby_indices := []
var _ruby_labels := []
func _handle_tags_and_start_reading():
	_remaining_prompt_delay = input_prompt_delay
	if text_speed == MAX_TEXT_SPEED:
		body_label.visible_ratio = 1.0
	else:
		body_label.visible_ratio = 0
		body_label.visible_characters = _prepend_length
	
	_pause_positions.clear()
	_pause_types.clear()
	_call_strings.clear()
	_called_positions.clear()
	_handled_comments.clear()
	_ruby_strings.clear()
	_ruby_indices.clear()
	var text_speed_override := -1.0
	_text_speed_by_character_index.clear()
	
	var new_text : String = _dialog_lines[_dialog_line_index]
	
	
	
	var skillcheck_regex := RegEx.create_from_string("<skillcheck:\\s*\\w+,\\s*\\d+>")
	if skillcheck_regex.search(new_text) != null: # we have a skillcheck, time to recompile the dialines
		# body label prefixes can cause the text to not exactly *start*
		# with these tags so we have to do some extra steps
		var skill_start := new_text.find("<skillcheck:")
		var tag_length := "<skillcheck:".length()
		var raw_name_threshold_pair := new_text.substr(
			skill_start + tag_length,
			new_text.find(">") - (skill_start + tag_length)
		)#new_text.trim_prefix("<skillcheck:").trim_suffix(">")
		var split := raw_name_threshold_pair.split(",")
		var skill_name : String = split[0]
		var skill_threshold : int = int(split[1])
		
		var skillcheck_closing_regex := RegEx.create_from_string("</skillcheck>")
		var closing_searcher_index := _dialog_lines.size() - 1
		var found_closing := false
		while closing_searcher_index > _dialog_line_index:
			var subline_text : String = _dialog_lines[closing_searcher_index]
			if skillcheck_closing_regex.search(subline_text):
				found_closing = true
				break
			closing_searcher_index -= 1
		
		var fail_searcher_index := _dialog_lines.size() - 1
		var found_fail := false
		while fail_searcher_index > _dialog_line_index:
			if _dialog_lines[fail_searcher_index].contains("<fail>"):
				found_fail = true
				break
			fail_searcher_index -= 1
		
		printt("we are doing a skillcheck, ", found_closing, found_fail, closing_searcher_index, fail_searcher_index)
		
		if found_closing:
			_erase_dialog_line(closing_searcher_index)
			var skill_roll_successful := _skill_roll(skill_name, skill_threshold)
			if skill_roll_successful:
				if found_fail: # erase all at and after fail
					var i := fail_searcher_index
					while i < closing_searcher_index:
						_erase_dialog_line(fail_searcher_index)
						i += 1
			else:
				var erase_bound := mini(fail_searcher_index, closing_searcher_index)
				var i := _dialog_line_index + 1
				while i <= erase_bound:
					_erase_dialog_line(_dialog_line_index + 1)
					i += 1
			match skill_roll_result_style:
				SkillRollResultStyle.HIDE:
					_erase_dialog_line(_dialog_line_index)
				SkillRollResultStyle.PREPEND:
					_erase_dialog_line(_dialog_line_index)
					var next_text : String = _dialog_lines[_dialog_line_index]
					next_text = next_text.trim_prefix(body_label_prefix)
					var contextual_prefix := _get_contextual_actor_body_wrapper("prefix")
					next_text = next_text.trim_prefix(contextual_prefix)
					# holy shit
					var name_thing : String = ""
					if name_style == NameStyle.PREPEND and not current_raw_name in blank_names:
						name_thing = _get_full_prefix(current_raw_name, true)
					if put_prefixes_after_prepends:
						next_text = str(
							_get_skill_roll_last_result_string(),
							_get_skill_roll_prepend_separator_string(),
							name_thing,
							body_label_prefix,
							contextual_prefix,
							next_text
						)
					else:
						next_text = str(
							#body_label_prefix,
							#contextual_prefix,
							_get_skill_roll_last_result_string(),
							_get_skill_roll_prepend_separator_string(),
							name_thing,
							next_text
						)
					_dialog_lines[_dialog_line_index] = next_text
				SkillRollResultStyle.EXTRA_LINE:
					_dialog_lines[_dialog_line_index] = _get_skill_roll_last_result_string()
			_set_dialog_line_index(_dialog_line_index, true)
			return
		else:
			push_warning("Skillcheck doesn't have a closing counterpart.")
		
		
	new_text = _trim_trimmables(new_text)
	
	if new_text.contains("<advance>") and not new_text.ends_with("<advance>"):
		push_warning(str("Dialog line \"", new_text, "\" contains an <advance> tag that is not at the end of the line."))
	_auto_advance = new_text.ends_with("<advance>")
	new_text = new_text.trim_suffix("<advance>")
	
	var bbcode_removed_text := new_text
	var tag_start_position = bbcode_removed_text.find("[")
	var last_tag_start_position = tag_start_position
	var tag_end_position = bbcode_removed_text.find("]", tag_start_position)
	
	while tag_start_position != -1 and tag_end_position != -1:
		if bbcode_removed_text.length() >= tag_start_position + 3:
			if (
				bbcode_removed_text[tag_start_position + 1] == "i" and
				bbcode_removed_text[tag_start_position + 2] == "m" and
				bbcode_removed_text[tag_start_position + 3] == "g"):
					tag_end_position = bbcode_removed_text.find("[/img]") + 4
			elif (
				bbcode_removed_text[tag_start_position + 1] == "u" and
				bbcode_removed_text[tag_start_position + 2] == "r" and
				bbcode_removed_text[tag_start_position + 3] == "l"):
					tag_end_position = bbcode_removed_text.find("[/url]") + 4
		
		if tag_start_position > 0:
			if bbcode_removed_text[tag_start_position - 1] == "\\":
				bbcode_removed_text = bbcode_removed_text.erase(tag_start_position - 1)
				last_tag_start_position = tag_start_position + 1
				tag_start_position = bbcode_removed_text.find("[", tag_start_position + 1)
				tag_end_position = bbcode_removed_text.find("]", tag_start_position + 1)
				continue
		bbcode_removed_text = bbcode_removed_text.erase(tag_start_position, tag_end_position - tag_start_position + 1)
		last_tag_start_position = tag_start_position
		tag_start_position = bbcode_removed_text.find("[", last_tag_start_position)
		tag_end_position = bbcode_removed_text.find("]", tag_start_position)
	
	var scan_index := 0
	var notify_positions := []
	var text_speed_tags := []
	var tag_buffer := 0
	var target_length := bbcode_removed_text.length()
	while scan_index < target_length:
		var call_strings_at_index : Array = _call_strings.get(scan_index, [])
		var scan_index_calls := scan_index
		var comments_at_index : Array = _comments.get(scan_index, [])
		var previous_tag_buffer := tag_buffer
		var tag_buffer_gained := 0
		#var pause_buffer_gained := 0
		if bbcode_removed_text[scan_index] == "<":
			if bbcode_removed_text.find("<strpos>", scan_index) == scan_index:
				notify_positions.append(scan_index - tag_buffer)
				bbcode_removed_text = bbcode_removed_text.erase(scan_index, "<strpos>".length())
				scan_index = max(scan_index - "<strpos>".length(), -1) # -1 because at the end we add 1
				target_length -= "<strpos>".length()
				tag_buffer += "<strpos>".length()
			elif bbcode_removed_text.find("<comment:", scan_index) == scan_index:
				var tag_length := bbcode_removed_text.find(">", scan_index) - scan_index + 1
				var tag_string := bbcode_removed_text.substr(scan_index, tag_length)
				bbcode_removed_text = bbcode_removed_text.erase(scan_index, tag_length)
				comments_at_index.append(tag_string)
				scan_index = max(scan_index - tag_string.length(), -1) # -1 because at the end we add 1
				target_length -= tag_string.length()
				tag_buffer += tag_string.length()
			elif bbcode_removed_text.find("<mp>", scan_index) == scan_index:
				if not _pause_positions.has(scan_index + tag_buffer):
					_pause_positions.append(scan_index + tag_buffer)
					_pause_types.append(_PauseTypes.MANUAL)
				tag_buffer += 4
				bbcode_removed_text = bbcode_removed_text.erase(scan_index, 4)
				scan_index = max(scan_index - 4, -1)
				target_length -= 4
			elif bbcode_removed_text.find("<ap>", scan_index) == scan_index:
				if not _pause_positions.has(scan_index + tag_buffer):
					_pause_positions.append(scan_index + tag_buffer)
					_pause_types.append(_PauseTypes.AUTO)
				tag_buffer += 4
				bbcode_removed_text = bbcode_removed_text.erase(scan_index, 4)
				scan_index = max(scan_index - 4, -1)
				target_length -= 4
			elif bbcode_removed_text.find("<call:", scan_index) == scan_index:
				var tag_length := bbcode_removed_text.find(">", scan_index) - scan_index + 1
				var tag_string := bbcode_removed_text.substr(scan_index, tag_length)
				bbcode_removed_text = bbcode_removed_text.erase(scan_index, tag_length)
				call_strings_at_index.append(tag_string)
				scan_index = max(scan_index - tag_string.length(), -1) # -1 because at the end we add 1
				target_length -= tag_string.length()
				#tag_buffer += tag_string.length() # ngl this breaks offsets but I forgor why. so we just don't do it!
			elif bbcode_removed_text.find("<ts_", scan_index) == scan_index:
				var tag_length := bbcode_removed_text.find(">", scan_index) - scan_index + 1
				var tag_string := bbcode_removed_text.substr(scan_index, tag_length)
				if bbcode_removed_text.find("<ts_rel:", scan_index) == scan_index:
					var value := float(tag_string.trim_suffix(">").split(":")[1])
					text_speed_override = clamp(float(value) * text_speed, 1, MAX_TEXT_SPEED - 1)
				elif bbcode_removed_text.find("<ts_abs:", scan_index) == scan_index:
					var value := float(tag_string.trim_suffix(">").split(":")[1])
					text_speed_override = clamp(float(value), 1, MAX_TEXT_SPEED - 1)
				elif bbcode_removed_text.find("<ts_reset", scan_index) == scan_index:
					text_speed_override = -1
				bbcode_removed_text = bbcode_removed_text.erase(scan_index, tag_length)
				target_length -= tag_string.length()
				tag_buffer += tag_string.length()
				text_speed_tags.append(tag_string)
			elif bbcode_removed_text.find("<ruby:", scan_index) == scan_index:
				var tag_length := bbcode_removed_text.find(">", scan_index) - scan_index + 1
				var tag_string := bbcode_removed_text.substr(scan_index, tag_length)
				var tag_end := bbcode_removed_text.find("</ruby>", scan_index)
				var end_length := "</ruby>".length()
				tag_buffer_gained -= end_length
				if scan_index + tag_length == tag_end:
					push_warning("Ruby %s has no base text" % tag_string)
				elif tag_string.contains("<ruby:>"):
					push_warning("Empty ruby!")
				else:
					_ruby_strings.append(tag_string.trim_prefix("<ruby:").trim_suffix(">"))
					_ruby_indices.append(Vector2i(scan_index, tag_end)) # we dont compensate for tag length because we do that on a universal level later on each loop iteration further down
				bbcode_removed_text = bbcode_removed_text.erase(scan_index, tag_length)
				# for some reason this erasure doesn't register here already so we have to leftshift the end tag erasure manually by the tag length
				if tag_end != -1:
					bbcode_removed_text = bbcode_removed_text.erase(tag_end - tag_length, end_length)
				target_length -= tag_string.length() + end_length
				tag_buffer += tag_string.length() + end_length
			
			tag_buffer_gained += tag_buffer - previous_tag_buffer
			# shift all ruby tags above the scan index down
			var k := 0
			while k < _ruby_indices.size():
				var indices : Vector2i = _ruby_indices[k]
				if indices.y > scan_index and tag_buffer_gained > 0:
					_ruby_indices[k] = Vector2i(indices.x, indices.y - tag_buffer_gained)
				k += 1
		
		
		_text_speed_by_character_index.append(text_speed_override)
		_text_speed_by_character_index[scan_index_calls] = text_speed_override
		if not call_strings_at_index.is_empty():
			_call_strings[scan_index_calls] = call_strings_at_index.duplicate()
		if not comments_at_index.is_empty():
			_comments[scan_index_calls] = comments_at_index.duplicate()
		scan_index += 1
		call_strings_at_index.clear()
		comments_at_index.clear()
	_text_speed_by_character_index.resize(target_length)

	
	_pause_positions.append(bbcode_removed_text.length()-1)
	_pause_types.append(_PauseTypes.END_OF_LINE)
	
	_next_pause_position_index = 0
	_find_next_pause()
	
	var cleaned_text : String = new_text
	cleaned_text = cleaned_text.replace("<mp>", "")
	cleaned_text = cleaned_text.replace("<ap>", "")
	cleaned_text = cleaned_text.replace("<strpos>", "")
	cleaned_text = cleaned_text.replace("</ruby>", "")
	for ruby in _ruby_strings:
		cleaned_text = cleaned_text.replace("<ruby:%s>" % ruby, "")
	cleaned_text = cleaned_text.replace("\\[", "[")
	for call_array : Array in _call_strings.values():
		for call in call_array:
			cleaned_text = cleaned_text.replace(call, "")
	for comment_array : Array in _comments.values():
		for comment in comment_array:
			cleaned_text = cleaned_text.replace(comment, "")
	for tag : String in text_speed_tags:
		cleaned_text = cleaned_text.replace(tag, "")
	
	if _is_last_actor_name_different:
		_lead_time = Parser.text_lead_time_other_actor
	else:
		_lead_time = Parser.text_lead_time_same_actor
	if _raw_name_was_empty:
		_lead_time = Parser.text_lead_time_same_actor
	
	if name_container:
		if name_style == NameStyle.NONE:
			name_container.hide()
		elif name_style == NameStyle.PREPEND:
			name_container.hide()
		
	
	if body_label_tint_lines and not chatlog_enabled:
		cleaned_text = str("[color=", _get_actor_color(current_raw_name).to_html(), "]", cleaned_text, "[/color]")
	
	var old_text = body_label.text
	_set_body_label_text(cleaned_text)
	_build_rubies()
	ParserEvents.body_label_text_changed.emit(old_text, cleaned_text, _lead_time)
	ParserEvents.notify_string_positions.emit(notify_positions)

func _ensure_ruby_container(on_label:=body_label):
	if not _ruby_containers_by_label.get(on_label):
		var ruby_root = ScrollContainer.new()
		ruby_root.clip_contents = false
		ruby_root.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		ruby_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ruby_root.focus_mode = Control.FOCUS_NONE
		ruby_root.custom_minimum_size = on_label.size
		_ruby_roots_by_label[on_label] = ruby_root
		#var vbox = VBoxContainer.new()
		#vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		#vbox.focus_mode = Control.FOCUS_NONE
		#vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var ruby_container = Control.new()
		ruby_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ruby_container.focus_mode = Control.FOCUS_NONE
		#ruby_container.clip_contents = on_label.scroll_active
		ruby_container.custom_minimum_size = on_label.size
		_ruby_containers_by_label[on_label] = ruby_container
		
		ruby_root.add_child(ruby_container, true, Node.INTERNAL_MODE_BACK)
		#vbox.add_child(ruby_container)
		#var spacer := vbox.add_spacer(false)
		#spacer.custom_minimum_size.y = 1000
		
		on_label.add_child(ruby_root, false, Node.INTERNAL_MODE_BACK)

func set_ruby_enabled(value:bool):
	ruby_enabled = value
	update_body_label()

func _update_ruby_root_scroll(value:float, root:ScrollContainer):
	root.set_v_scroll(value)

var _ruby_containers_by_label := {}
var _ruby_roots_by_label := {}
func _build_rubies(on_label:RichTextLabel=body_label, ruby_indices: Array = _ruby_indices, ruby_strings : Array = _ruby_strings) -> void:
	if not ruby_enabled:
		return
	if _single_words:
		if not ruby_indices.is_empty():
			push_warning("Selected text_flow (value %s) is not compatible with rubies." % text_flow)
		return
	on_label.clip_contents = false
	_ensure_ruby_container(on_label)
	_ruby_containers_by_label[on_label].name = "RubyContainer" # oh god this is bad
	if on_label == body_label:
		for label : RubyLabel in _ruby_labels:
			label.queue_free()
		_ruby_labels.clear()
	
	if not on_label.get_v_scroll_bar().value_changed.is_connected(_update_ruby_root_scroll):
		on_label.get_v_scroll_bar().value_changed.connect(_update_ruby_root_scroll.bind(_ruby_roots_by_label.get(on_label)))
	
	_body_duplicate.visible_characters = 1
	#_body_duplicate_line_height = _body_duplicate.get_content_height()
	
	var ruby_index := 0
	for ruby_range : Vector2i in ruby_indices:
		var start_draw_pos = get_body_label_text_draw_pos(ruby_range.x, on_label)
		var end_draw_pos = get_body_label_text_draw_pos(ruby_range.y, on_label)
		
		var ruby_segment_indices := [] # extra step needed for multiline
		var word_segments := []
		var ruby_string : String = ruby_strings[ruby_index]
		if start_draw_pos.y == end_draw_pos.y:
			ruby_segment_indices.append(ruby_range)
			word_segments.append(ruby_string)
		else: # split over lines
			# find where in the text of on_label the text starts splitting
			var segment_start_index := ruby_range.x
			var space_pos := segment_start_index
			var current_segment_draw_height : int = get_body_label_text_draw_pos(space_pos).y
			var previeous_space_pos := segment_start_index
			var parsed_text := on_label.get_parsed_text()
			while space_pos != -1 and space_pos < ruby_range.y:
				var new_height := get_body_label_text_draw_pos(space_pos).y
				if new_height > current_segment_draw_height:
					ruby_segment_indices.append(Vector2i(segment_start_index, previeous_space_pos))
					segment_start_index = space_pos
				current_segment_draw_height = new_height
				previeous_space_pos = space_pos
				space_pos = parsed_text.find(" ", space_pos + 1)
			
			if segment_start_index < ruby_range.y:
				ruby_segment_indices.append(Vector2i(segment_start_index, ruby_range.y + 1))
			
			# weigh the ruby across the segments
			var ruby_incices_span_length : int = (ruby_range.y - ruby_range.x)
			
			var segment_shares := []
			for i in ruby_segment_indices.size():
				var segment : Vector2i = ruby_segment_indices[i]
				# things are so broken atp but who cares
				if i > 0:
					segment.x = ruby_segment_indices[i - 1].y + 1
				var segment_length := (segment.y - segment.x)
				segment_shares.append(float(segment_length) / float(ruby_incices_span_length))
			
			var ruby_words := ruby_string.split(" ")
			ruby_words.resize(max(ruby_words.size(), segment_shares.size()))
			var word_segment : String =  ""
			var segment_share := 0.0
			var segment_index := 0
			var current_share = segment_shares[0]
			while not ruby_words.is_empty():
				var next_word : String = ruby_words[0]
				
				if float((next_word + word_segment).length()) / float(ruby_string.length()) >= current_share:
					if word_segment.is_empty():
						word_segments.append(next_word)
						word_segment = ""
					else:
						word_segments.append(word_segment)
						word_segment = next_word
					segment_index += 1
					if segment_index >= segment_shares.size():
						break
					current_share = segment_shares[segment_index]
				else:
					word_segment += ("" if word_segment.is_empty() else " ") + next_word
				ruby_words.remove_at(0)
				segment_share = float(word_segment.length()) / float(ruby_string.length())
			
			if not word_segment.is_empty():
				if word_segments.size() >= segment_shares.size():
					var last_segment : String = word_segments.back()
					last_segment += " " + word_segment
					word_segments[word_segments.size() - 1] = last_segment
				else:
					word_segments.append(word_segment)
		
		# actually draw
		var segment_index := 0
		_ruby_containers_by_label.get(on_label).global_position = on_label.global_position
		var last_index_end : = -1
		for i in ruby_segment_indices.size():
			var segment : Vector2i = ruby_segment_indices[i]
			if i == ruby_segment_indices.size() - 1:
				segment.y  -= 1
			ruby_segment_indices[i] = segment
		while segment_index < ruby_segment_indices.size():
			var indices : Vector2i = ruby_segment_indices[segment_index]
			var ruby = _build_ruby(on_label, indices, word_segments[segment_index])
			ruby.segment_index = segment_index
			segment_index += 1
			last_index_end = indices.y
		
		
		for label : RubyLabel in _ruby_labels:
			if not _is_ruby_stretch(label.get_text()):
				continue
			if label.segment_index != 0:
				var offset = label.position.x
				label.position.x = 0
				label.set_minimum_width(label.get_minimum_width() + offset)
		
		ruby_index += 1
	
	ParserEvents.rubies_built.emit(on_label, ruby_indices, ruby_strings)

func _is_ruby_stretch(ruby_text:String) -> bool:
	match ruby_size_mode:
		RubySizeMode.CENTER:
			return false
		RubySizeMode.SINGLE_WORD_CENTER:
			return " " in ruby_text
		RubySizeMode.STRETCH:
			return true
	return true

func _build_ruby(on_label := body_label, indices:=Vector2i.ZERO, text := "") -> RubyLabel:
	_ensure_ruby_container(on_label)
	var ruby_label = RubyLabel.make(indices.x, indices.y, text)
	if ruby_font_override:
		ruby_label.set_font(ruby_font_override)
	ruby_label.set_font_size(float(body_label.get_theme_font_size("normal_font_size", "RichTextLabel")) * ruby_scale)
	_ruby_containers_by_label.get(on_label).size = Vector2.ZERO
	_ruby_containers_by_label.get(on_label).add_child(ruby_label, false, INTERNAL_MODE_FRONT)
	if on_label == body_label:
		_ruby_labels.append(ruby_label)
	
	var draw_pos_x := get_body_label_text_draw_pos(indices.x, on_label)
	var draw_pos_y := get_body_label_text_draw_pos(indices.y, on_label)
	ruby_label.position = draw_pos_x
	
	ruby_label.set_height(draw_pos_x.y)
	ruby_label.set_stretch(_is_ruby_stretch(ruby_label.get_text()))
	if _is_ruby_stretch(ruby_label.get_text()):
		var draw_span : int = draw_pos_y.x - draw_pos_x.x
		#var text_width := ruby_label.get_size().x
		ruby_label.set_minimum_width(draw_span)
	else:
		var base_width : float = (draw_pos_y - draw_pos_x).x
		var ruby_label_width : float = ruby_label.get_size().x
		ruby_label.position.x += (base_width - ruby_label_width) * 0.5
	
	
	ruby_label.position.y -= body_label.get_line_height(0) * (1 + (0.4 * ruby_scale))
	ruby_label.position += ruby_offset
	
	if on_label != body_label:
		ruby_label.set_visible_ratio(1)
	
	return ruby_label

func _ensure_terminator_nodes(on_label:RichTextLabel=body_label):
	_ensure_terminator_node(true, on_label)
	_ensure_terminator_node(false, on_label)
	
func _ensure_terminator_node(for_complete : bool, on_label:RichTextLabel=body_label):
	var node_property := "_terminator_node_%scomplete" % ("" if for_complete else "in")
	var data_property := "terminator_data_%scomplete" % ("" if for_complete else "in")
	
	if get(node_property):
		get(node_property).queue_free()
	
	var terminator_data : TerminatorData = get(data_property)
	
	if not terminator_data:
		return
	
	var terminator_node : Node
	var terminator_style : TerminatorData.TerminatorStyle = get(data_property).get("terminator_style")
	
	
	if terminator_style == TerminatorData.TerminatorStyle.NONE:
		return
	
	match terminator_style:
		TerminatorData.TerminatorStyle.LABEL:
			terminator_node = Label.new()
			terminator_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
			terminator_node.focus_mode = Control.FOCUS_NONE
			terminator_node.text = terminator_data.terminator_text
		TerminatorData.TerminatorStyle.RICH_TEXT_LABEL:
			terminator_node = RichTextLabel.new()
			terminator_node.fit_content = true
			terminator_node.bbcode_enabled = true
			terminator_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
			terminator_node.focus_mode = Control.FOCUS_NONE
			terminator_node.text = terminator_data.terminator_text
			terminator_node.custom_minimum_size = body_label.size
		TerminatorData.TerminatorStyle.TEXTURE_RECT:
			terminator_node = TextureRect.new()
			terminator_node.texture = terminator_data.terminator_texture
			terminator_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
			terminator_node.focus_mode = Control.FOCUS_NONE
		TerminatorData.TerminatorStyle.SCENE:
			terminator_node = Control.new()
			terminator_node = terminator_data.terminator_scene.instantiate()
			terminator_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
			terminator_node.focus_mode = Control.FOCUS_NONE
	
	set(node_property, terminator_node)
	on_label.add_child(terminator_node, false, Node.INTERNAL_MODE_BACK)

func _trim_trimmables(text:String) -> String:
	var begins_trimmable := _begins_with_trimmable(text)
	while begins_trimmable:
		for t in _trimmable_strings:
			text = text.trim_prefix(t)
		begins_trimmable = _begins_with_trimmable(text)
	
	var ends_trimmable := _ends_with_trimmable(text)
	while ends_trimmable:
		for t in _trimmable_strings:
			text = text.trim_suffix(t)
		ends_trimmable = _ends_with_trimmable(text)
	return text

func _begins_with_trimmable(text:String) -> bool:
	for t in _trimmable_strings:
		if text.begins_with(t):
			return true
	return false

func _ends_with_trimmable(text:String) -> bool:
	for t in _trimmable_strings:
		if text.ends_with(t):
			return true
	return false

## Property to figure out if reading of lines is currently suspended because a function called by the [LineReader] returned [code]true[/code].
var awaiting_inline_call := ""

func _call_from_position(call_position: int):
	var strings : Array = _call_strings.get(call_position)
	_called_positions.append(call_position)
	var last_call := ""
	for text : String in strings:
		text = text.trim_prefix("<call:")
		text = text.trim_suffix(">")
		var result = call_from_string(text, CallMode.CALL, call_position)
		if result is bool:
			if result:
				last_call = text
				if _get_current_text_speed() == MAX_TEXT_SPEED and call_position != 0:
					push_warning(
						str("You are calling ", text, " while text speed is MAX_TEXT_SPEED. The function ", text, " makes the LineReader await execution, so this may lead to unintended behavior.")
					)
	_call_strings.erase(call_position)
	awaiting_inline_call = last_call

func _emit_comment(comment_position:int):
	if not _comments.has(comment_position):
		return
	var comments = _comments.get(comment_position)
	for text : String in comments:
		text = text.trim_prefix("<comment:")
		text = text.trim_suffix(">")
		while text.begins_with(" "):
			text = text.trim_prefix(" ")
		while text.ends_with(" "):
			text = text.trim_suffix(" ")
		
		ParserEvents.comment.emit(text, comment_position)
	_handled_comments.append(comment_position)
	_comments.erase(comment_position)

## [param for_label] is the body label you want the RichTextLabel for
static func get_past_line_rich_text_label(for_label : RichTextLabel, text := "", ) -> RichTextLabel:
	var past_line = RichTextLabel.new()
	past_line.custom_minimum_size.x = for_label.custom_minimum_size.x
	past_line.fit_content = true
	past_line.bbcode_enabled = true
	past_line.mouse_filter = Control.MOUSE_FILTER_PASS
	past_line.text = text
	return past_line


func _preserve_into_past_line_container():
	if not keep_past_lines:
		return
	if not past_lines_container:
		push_warning("Trying to preserve a line when past_lines_container is null")
		return
	
	if max_past_lines > -1:
		var child_count := past_lines_container.get_child_count()
		while child_count >= max_past_lines:
			past_lines_container.get_child(0).queue_free()
			child_count -= 1
	
	var past_line : RichTextLabel
	if past_line_label:
		var instance = past_line_label.instantiate()
		if instance is RichTextLabel:
			past_line = instance
		else:
			push_warning("past_line_label is not a RichTextLabel. Using default RichTextLabel.")

	if not past_line:
		past_line = get_past_line_rich_text_label(body_label)
	
	past_line.add_theme_font_size_override("normal_font_size", body_label.get_theme_font_size("normal_font_size"))
	past_line.add_theme_font_size_override("bold_font_size", body_label.get_theme_font_size("bold_font_size"))
	past_line.add_theme_font_size_override("bold_italics_font_size", body_label.get_theme_font_size("bold_italics_font_size"))
	past_line.add_theme_font_size_override("italics_font_size", body_label.get_theme_font_size("italics_font_size"))
	past_line.add_theme_font_size_override("mono_font_size", body_label.get_theme_font_size("mono_font_size"))
	past_line.set_theme_type_variation(body_label.get_theme_type_variation())
	
	var past_text := ""
	if not _last_raw_name in blank_names and not body_label.text.is_empty() and not chatlog_enabled and (name_style == NameStyle.NAME_LABEL and preserve_name_in_past_lines):
		var actor_prefix := _wrap_in_color_tags_if_present(_last_raw_name)
		past_text = str(actor_prefix, _get_prepend_separator_sequence())
	
	if not preserve_name_in_past_lines and name_style == NameStyle.PREPEND:
		push_warning("preserve_name_in_past_lines is false but name_style is set to Prepend. There will be a name in past lines.")
	
	var body_label_to_save = body_label.text
	
	
	past_text += body_label_to_save
	if past_text.is_empty():
		return
	past_line.text = past_text
	past_line.clip_contents = false
	past_line.clip_children = CanvasItem.CLIP_CHILDREN_DISABLED
	past_lines_container.add_child(past_line)
	
	var indices := _ruby_indices
	if name_style == NameStyle.NAME_LABEL and preserve_name_in_past_lines and not _last_raw_name in blank_names:
		var prefix = str(_get_actor_name(_last_raw_name), _get_prepend_separator_sequence())
		var length := prefix.length()
		var a := []
		for pair : Vector2i in indices:
			a.append(pair + Vector2i(length, length))
		indices = a
	
	_build_rubies(past_line, indices)
	_set_body_label_text("", true)

func _set_body_label_text(text: String, internal := false):
	if text.is_empty() and not internal:
		push_warning("Dialog at subaddress %s is an empty String" % get_subaddress())
		_advance()
		_advance()
		return
	if body_label:
		body_label.text = text
		body_label.visible_ratio = 0
		body_label.visible_characters = _prepend_length
		_body_duplicate.text = body_label.text
	_characters_visible_so_far = ""
	_started_word_buffer = ""
	
	_last_raw_name = current_raw_name

func get_body_label_text_draw_pos(index : int, on_label := body_label) -> Vector2:
	var parsed_text := on_label.get_parsed_text()
	var label_font : Font = body_label.get_theme_font("normal_font", "RichTextLabel")
	var fontsize : int = body_label.get_theme_font_size( "normal_font_size", "RichTextLabel",)
	
	var single_character_height := label_font.get_multiline_string_size(
		"a",
		HORIZONTAL_ALIGNMENT_CENTER,
		on_label.size.x,
		fontsize).y
	
	if index == 0:
		return Vector2(0, single_character_height)
	if index > parsed_text.length()+1:
		push_warning("Index %s for get_body_label_text_draw_rect is out of bounds (%s)" % [index, _body_duplicate.text.length()])
		return Vector2.ZERO
	
	# when ending a line with a </ruby> tag, the resulting index will be 1 over the text length
	# this can cause errors so we're protecting against that here
	var end_index : int = index
	if end_index >= parsed_text.length():
		end_index = parsed_text.length() - 1
	var line_range := on_label.get_line_range(on_label.get_character_line(end_index))
	
	var trailing_line = parsed_text.substr(line_range.x, line_range.y - line_range.x - (line_range.y - end_index))
	
	var width := label_font.get_multiline_string_size(
		trailing_line,
		HORIZONTAL_ALIGNMENT_CENTER,
		on_label.size.x,
		fontsize
	).x
	
	var height := label_font.get_multiline_string_size(
		parsed_text.substr(0, index),
		HORIZONTAL_ALIGNMENT_CENTER,
		on_label.size.x,
		fontsize
	).y
	
	return Vector2(width, height)
	

## If showing text. Resets on successful [method request_advance] call.
func add_text_display_delay(duration:float):
	_text_delay += duration
## If showing text. Resets on successful [method request_advance] call.
func set_text_display_delay(duration:float):
	_text_delay = duration

func _wrap_in_color_tags_if_present(actor_name:String) -> String:
	var color : Color = _get_actor_color(_last_raw_name)
	if color != Color.TRANSPARENT:
		var code = color.to_html(false)
		return str("[color=", code, "]", _get_actor_name(_last_raw_name), "[/color]")
	else:
		return _get_actor_name(actor_name)

#var _body_duplicate_line_height : int
## Sets [param body_label]. If [param keep_text] is [code]true[/code], the text from the previous [param body_label] will be transferred to the passed argument.
func set_body_label(new_body_label:RichTextLabel, keep_text := true, clear_previous := false):
	_ensure_terminator_nodes()
	
	if new_body_label == body_label:
		return
	var switch_text:bool = body_label != new_body_label
	var old_text : String
	var old_label := body_label
	if switch_text and keep_text and body_label:
		old_text = body_label.text
	body_label = new_body_label
	body_label.bbcode_enabled = true
	if switch_text and keep_text:
		body_label.text = old_text
	if clear_previous:
		old_label.text = ""


## Helper function for setting [member name_container] and [member name_label].
func set_name_controls(label, container:=name_container, keep_text:=true):
	name_container = container
	var old_text : String
	if name_label:
		old_text = _get_name_label_text()
	else:
		old_text = ""
	name_label = label
	if keep_text:
		_set_name_label_text(old_text)


## Helper function that you can use to switch [param keep_past_lines] to true and transfer all data to the [param new_label].
## [br]You can override set a new [param body_label] by passing in the [param new_label] parameter.
## [br]See also [method set_body_label].
func enable_keep_past_lines(container: VBoxContainer, keep_text := false, new_label := body_label, new_name_style := name_style):
	keep_past_lines = true
	self.past_lines_container = container
	name_style = new_name_style
	set_body_label(new_label, keep_text)


func clear_past_lines(clear_body_label:=false) -> void:
	if past_lines_container:
		for c in past_lines_container.get_children():
			c.queue_free()
	if clear_body_label:
		body_label.text = ""


func _find_next_pause():
	if _pause_types.size() > 0 and _next_pause_position_index < _pause_types.size():
		_next_pause_type = _pause_types[_next_pause_position_index]


func _get_actor_name(actor_key:String) -> String:
	if not actor_config.keys().has(actor_key):
		return actor_key
	var display_name : String = get_actor_config_property(str("chatlog_" if chatlog_enabled else "", "name_display"), actor_key)
	if display_name.is_empty():
		display_name = get_actor_config_property("name_display", actor_key, actor_key)
	if keep_names_as_keys:
		return display_name
	return tr(display_name)


func _get_actor_color(actor:String) -> Color:
	return _get_actor_config_color_setting("color", actor)
func _get_actor_outline_color(actor:String) -> Color:
	return _get_actor_config_color_setting("outline_color", actor)
func _get_actor_outline_size(actor:String) -> int:
	var setting := get_label_settings(actor)
	if setting:
		return setting.outline_size
	return 0

## Sensitive to chatlog_enabled. If blank, returns label or richtextlabel default color depending on name style
## base_property is either color or outline_color
func _get_actor_config_color_setting(property:String, actor:String) -> Color:
	if actor_config.has(actor):
		var settings := get_label_settings(actor)
		if settings:
			if property == "color":
				return settings.font_color
			elif property == "outline_color":
				return settings.outline_color
		
	if name_style == NameStyle.PREPEND or chatlog_enabled: # prepend goes in body_label
		return body_label.get_theme_color("default_color", "RichTextLabel")
	else:
		if name_style == NameStyle.NONE and not name_label:
			return body_label.get_theme_color("default_color", "RichTextLabel")
		
		if name_label:
			return name_label.get_theme_color("font_%s" % property, "Label")
		return Color.WHITE
	

## returns array of size 2: prefix and suffix
func _get_actor_color_prepend_tag_pair(actor: String) -> Array:
	var color : Color = _get_actor_config_color_setting("color", actor)
	var outline_color : Color = _get_actor_config_color_setting("outline_color", actor)
	var outline_size : int = _get_actor_outline_size(actor)
	
	var prefix := str("[color=", color.to_html(), "]")
	if outline_size > 0:
		prefix += str("[outline_color=", outline_color.to_html(), "]")
	
	var suffix := ""
	if outline_size > 0:
		suffix += "[/outline_color]"
	suffix += "[/color]"
	
	# there's a bug where outline size 0 will throw an error that doesn't do anything
	if outline_size > 0:
		prefix += str("[outline_size=", outline_size, "]")
		suffix = str("[/outline_size]", suffix)
	
	return [prefix, suffix]


enum LabelSettingsAccessMode {
	INHERIT,
	BOTH,
	DEFAULT,
	CHATLOG,
}



func _get_accessed_label_settings(actor : String, access_mode : LabelSettingsAccessMode) -> Array[LabelSettings]:
	var settings : Array[LabelSettings] = []
	
	var default_settings := get_label_settings(actor, LabelSettingsAccessMode.DEFAULT)
	var chatlog_settings := get_label_settings(actor, LabelSettingsAccessMode.CHATLOG)
	
	if access_mode == LabelSettingsAccessMode.BOTH:
		settings.append(default_settings)
		settings.append(chatlog_settings)
	
	if (not chatlog_enabled and access_mode == LabelSettingsAccessMode.INHERIT) or \
		access_mode == LabelSettingsAccessMode.DEFAULT:
		settings.append(default_settings)
	
	if (chatlog_enabled and access_mode == LabelSettingsAccessMode.INHERIT) or \
		access_mode == LabelSettingsAccessMode.CHATLOG:
		settings.append(chatlog_settings)
	
	var handled_resources := [] # small efficiency
	var result : Array[LabelSettings] = []
	for setting : LabelSettings in settings:
		if not setting:
			continue
		if setting in handled_resources:
			continue
		result.append(setting)
		handled_resources.append(setting)
	return result


func set_actor_color(
	actor : String,
	color : Color,
	access_mode := LabelSettingsAccessMode.BOTH
):
	var settings : Array[LabelSettings] = _get_accessed_label_settings(actor, access_mode)
	for setting : LabelSettings in settings:
		setting.font_color = color


func set_actor_name(
	actor : String,
	display_name : String,
	access_mode := LabelSettingsAccessMode.INHERIT,
):
	var config : LineReaderActorConfig = get_actor_config(actor)
	if access_mode == LabelSettingsAccessMode.INHERIT:
		if chatlog_enabled:
			config.chatlog_name_display = display_name
		else:
			config.name_display = display_name
	
	if access_mode == LabelSettingsAccessMode.BOTH:
		config.chatlog_name_display = display_name
		config.name_display = display_name
	
	if access_mode == LabelSettingsAccessMode.DEFAULT:
		config.name_display = display_name
	
	if access_mode == LabelSettingsAccessMode.CHATLOG:
		config.chatlog_name_display = display_name
	


func get_actor_config(actor : String) -> LineReaderActorConfig:
	return actor_config.get(actor)


func set_name_prefix(prefix : String, update := true):
	var old_prefix = name_prefix
	name_prefix = prefix
	if name_prefix != old_prefix and update:
		update_body_label()

func set_name_suffix(suffix : String, update := true):
	var old_suffix = name_suffix
	name_suffix = suffix
	if name_suffix != old_suffix and update:
		update_body_label()

# this is some esoteric shit and im drunk
# im glad this exists
func update_body_label():
	var visible_characters = body_label.visible_characters
	_set_dialog_line_index(_dialog_line_index)
	body_label.visible_characters = visible_characters

func get_actor_config_property(config_property:String, actor_key:String, default : Variant = null) -> Variant:
	if not actor_config.keys().has(actor_key):
		return default
	return (actor_config.get(actor_key) as LineReaderActorConfig).get(config_property)

@export var preserve_past_line_on_choice_presented := true
func _build_choices(choices, auto_switch:bool):
	if not auto_switch:
		if not choice_container:
			push_error("Tried to build choices when choice_container is null")
			return
		if not choice_list:
			push_error("Tried to build choices when choice_list is null")
			return
	
	if preserve_past_line_on_choice_presented:
		_preserve_into_past_line_container()
	
	if choice_list:
		for c in choice_list.get_children():
			c.queue_free()
	
	var built_choices : Array = []
	for option in choices:
		var conditional_eval = _evaluate_conditionals(option.get("conditionals"), option.get("choice_text.enabled_as_default"))
		var cond_true : bool = conditional_eval[0]
		var cond_behavior : Conditionals.Behavior = conditional_eval[1]
		var facts = option.get("facts").get("fact_data_by_name", {})
		
		if cond_true and auto_switch:
			for f in facts.values():
				Parser.change_fact(f)
			_choice_pressed(true, option.get("target_page"), option.get("target_line"))
			break
		
		var enable_option := true
		var option_text := ""
		var option_address : String = option.get("address", "")
		
		if (
			(cond_true and cond_behavior == Conditionals.Behavior.HIDE) or
			(not cond_true and cond_behavior == Conditionals.Behavior.SHOW)
		):
			if Parser.selected_choices.has(option_address):
				if option.get("behavior_after_first_selection") == DIISIS.ChoiceBehaviorAfterSelection.DEFAULT:
					continue
			else:
				continue
		
		if (
			(cond_true and cond_behavior == Conditionals.Behavior.SHOW) or
			(not cond_true and cond_behavior == Conditionals.Behavior.HIDE)
		):
			enable_option = option.get("choice_text.enabled_as_default")
		
		if (
			(cond_true and cond_behavior == Conditionals.Behavior.ENABLE) or
			(not cond_true and cond_behavior == Conditionals.Behavior.DISABLE)
		):
			enable_option = true
			
		if (
			(cond_true and cond_behavior == Conditionals.Behavior.DISABLE) or
			(not cond_true and cond_behavior == Conditionals.Behavior.ENABLE)
		):
			enable_option = false
		
		if (
			option.get("behavior_after_first_selection") != DIISIS.ChoiceBehaviorAfterSelection.DEFAULT and
			Parser.selected_choices.has(option_address)
			):
			match int(option.get("behavior_after_first_selection")):
				DIISIS.ChoiceBehaviorAfterSelection.ENABLED:
					enable_option = true
				DIISIS.ChoiceBehaviorAfterSelection.DISABLED:
					enable_option = false
				DIISIS.ChoiceBehaviorAfterSelection.HIDDEN:
					continue
		
		if not Parser.presented_choices.has(option_address):
			Parser.presented_choices.append(option_address)
			
		
		if enable_option:
			option_text = Parser.get_text(option.get("text_id_enabled"), not virtual_choices)
		else:
			option_text = Parser.get_text(option.get("text_id_disabled"), not virtual_choices)
		
		
		# give to option to signal
		var do_jump_page = option.get("do_jump_page", false)
		var target_page = option.get("target_page", 0)
		var target_line = option.get("target_line", 0)
		var loopback = option.get("loopback", false)
		var loopback_target_page = option.get("loopback_target_page", -1)
		var loopback_target_line = option.get("loopback_target_line", -1)
		
		var new_option:ChoiceButton
		if button_scene:
			var instance = button_scene.instantiate()
			if instance is ChoiceButton:
				new_option = instance
			else:
				push_warning("button_scene is not a ChoiceButton. Falling back to default.")
		if not new_option:
			new_option = preload("res://addons/diisis/parser/src/choice_option.tscn").instantiate()
		
		if prepend_upcoming_skillchecks:
			var next_line : int
			var next_page : int
			if do_jump_page:
				next_line = target_line
				next_page = target_page
			else:
				var next_address : String = _get_next_natural_line()
				next_page = int(next_address.split(".")[0])
				next_line = int(next_address.split(".")[1])
				
			var line_data : Dictionary = Parser.get_line_data("%s.%s" % [next_page, next_line])
			
				
			var raw_content = line_data.get("content")
			#var content = _line_data.get("content").get("content")
			var content_address
			if int(float(line_data.get("line_type"))) as DIISIS.LineType == DIISIS.LineType.TEXT:
				var text_id = raw_content.get("text_id")
				var content : String = Parser.get_text(text_id)
				
				if Parser.use_dialog_syntax:
					content = content.split(":", false, 1)[1]
				
				content = content.trim_prefix(" ")
				if content.begins_with("<skillcheck:"):
					content = content.split(">", false, 1)[0]
					content = content.trim_prefix("<skillcheck:")
					var skillcheck_name := content.split(",")[0]
					var skillcheck_value := int(content.split(",")[1])
					
					option_text = "%s%s" % [_get_skillcheck_prepend_text(skillcheck_name, skillcheck_value), option_text]
					ParserEvents.option_button_was_prepended_skillcheck.emit(new_option, skillcheck_name, skillcheck_value)
			
		
		
		new_option.disabled = not enable_option
		new_option.text = option_text
		
		new_option.facts = facts
		new_option.do_jump_page = do_jump_page
		new_option.target_page = target_page
		new_option.target_line = target_line
		new_option.loopback = loopback
		new_option.loopback_target_page = loopback_target_page
		new_option.loopback_target_line = loopback_target_line
		new_option.address = option.get("address", "")
		
		new_option.connect("choice_pressed", _choice_pressed)
		
		if choice_list:
			choice_list.add_child(new_option)
		built_choices.append({
			"button": new_option,
			"disabled": not enable_option,
			"option_text": option_text,
			"facts": facts,
			"do_jump_page": do_jump_page,
			"target_page": target_page,
			"target_line": target_line,
			"loopback" : loopback,
			"loopback_target_page" : loopback_target_page,
			"loopback_target_line" : loopback_target_line,
		})
		
		if choice_button_keyboard_focus:
			new_option.focus_mode = Control.FOCUS_ALL
	
	if choice_list:
		if choice_list.get_child_count() > 0 and choice_button_keyboard_focus:
			choice_list.get_child(0).call_deferred("grab_focus")
	
	ParserEvents.choices_presented.emit(built_choices)
	
	if virtual_choices:
		_built_virtual_choices = built_choices
		if choice_list:
			for c in choice_list.get_children():
				c.visible = false
	
	if built_choices.is_empty() and not auto_switch:
		emit_signal("line_finished", line_index)

func _set_choice_title_or_warn(title: String):
	current_choice_title = title
	if choice_title_label:
		choice_title_label.visible = not title.is_empty()
		choice_title_label.text = title
	elif not title.is_empty():
		push_warning(str("Choice Title Label not set. Choice Title \"", title,"\" will be not be displayed."))


func _is_choice_presented() -> bool:
	if (not choice_container) or (not choice_list):
		return false
	if virtual_choices:
		return not _built_virtual_choices.is_empty()
	return (not choice_list.get_children().is_empty()) and choice_container.visible

## [param index] is the index of the choice emitted in [signal ParserEvents.choices_presented].
func choice_pressed_virtual(index:int):
	var choice_data : Dictionary = _built_virtual_choices[index]
	var button : ChoiceButton = choice_data.get("button")
	button.on_pressed()

func _choice_pressed(do_jump_page: bool, target_page : int, target_line : int):
	_built_virtual_choices.clear()
	if choice_list:
		for c in choice_list.get_children():
			c.queue_free()
	if do_jump_page:
		emit_signal("jump_to_page", target_page, target_line)
		return
	emit_signal("line_finished", line_index)
	

## returns an array of size 2. index 0 is if the conditionals are satisfied.
## index 1 is the behavior if it's true, typed as Conditionals.Behavior
func _evaluate_conditionals(conditionals, enabled_as_default := true) -> Array:
	var conditional_is_true := true
	var behavior := conditionals.get("behavior") as Conditionals.Behavior
	var args : Array = conditionals.get("operand_args")
	var facts_to_check : Dictionary = conditionals.get("facts", {}).get("fact_data_by_name", {})
	if facts_to_check.is_empty():
		var default_key = Conditionals.Behavior.ENABLE if enabled_as_default else Conditionals.Behavior.DISABLE
		return [true, default_key]
	
	var operand = conditionals.get("operand") as Conditionals.ConditionalOperand
	var true_facts := []
	for fact in facts_to_check.values():
		var fact_name : String = fact.get("fact_name")
		var current_fact_value = Parser.facts.get(fact_name)
		if int(fact.get("data_type", 0)) == 0: # bool
			var fact_value = bool(fact.get("fact_value", true))
			if fact_value == current_fact_value:
				true_facts.append(fact_name)
		elif int(fact.get("data_type", 0)) == 1: # int
			var new_fact_value = int(fact.get("fact_value", 0))
			var comparator := int(fact.get("int_comparator", 0)) 
			match comparator:
				0: # eq
					if new_fact_value == current_fact_value:
						true_facts.append(fact_name)
				1: # uneq
					if new_fact_value != current_fact_value:
						true_facts.append(fact_name)
				2: # lt
					if new_fact_value > current_fact_value:
						true_facts.append(fact_name)
				3: # lte
					if new_fact_value >= current_fact_value:
						true_facts.append(fact_name)
				4: # gt
					if new_fact_value < current_fact_value:
						true_facts.append(fact_name)
				5: # gte
					if new_fact_value <= current_fact_value:
						true_facts.append(fact_name)
	
	match operand:
		Conditionals.ConditionalOperand.AND:
			conditional_is_true = true_facts.size() == facts_to_check.size()
		Conditionals.ConditionalOperand.OR:
			conditional_is_true = true_facts.size() > 0
		Conditionals.ConditionalOperand.N_OR_MORE:
			conditional_is_true = true_facts.size() >= args[0]
		Conditionals.ConditionalOperand.N_OR_LESS:
			conditional_is_true = true_facts.size() <= args[0]
		Conditionals.ConditionalOperand.BETWEEN_INCL:
			if args[0] > args[1]:
				args.reverse()
			conditional_is_true = true_facts.size() >= args[0] and true_facts.size() <= args[1]
	
	return [conditional_is_true, behavior]


func _set_dialog_line_index(value: int, skip_preserving := false):
	# pahimc had a weird  bug of randomly skipping to the end of dialines, this might fix it?
	if value > _dialog_line_index:
		if value - 1 > _dialog_line_index:
			if OS.has_feature("debug"):
				assert(false, "check what happened")
			return
		
	_dialog_line_index = value
	
	if not skip_preserving:
		_preserve_into_past_line_container()
	
	if _dialog_actors.is_empty():
		return
	if Parser.use_dialog_syntax:
		var raw_name : String = _dialog_actors[_dialog_line_index]
		var actor_name: String = _trim_syntax_and_emit_dialog_line_args(raw_name)
		update_name_label(actor_name)
	
	_insert_strings_in_current_dialine()
	_handle_tags_and_start_reading()
	ParserEvents.start_new_dialine.emit(_dialog_line_index)

# returns actor name
func _trim_syntax_and_emit_dialog_line_args(raw_name:String) -> String:
	var dialog_line_arg_dict := {}
	var actor_name := raw_name
	if "{" in raw_name:
		actor_name = raw_name.split("{")[0]
		var dialog_line_args = raw_name.split("{")[1]
		dialog_line_args = dialog_line_args.trim_suffix("}")
		dialog_line_args = dialog_line_args.split(",")
		
		for arg in dialog_line_args:
			var arg_key : String = arg.split("|")[0]
			var arg_value : String = arg.split("|")[1]
			
			arg_key = DIISIS.trim_bilateral_spaces(arg_key)
			arg_value = DIISIS.trim_bilateral_spaces(arg_value)
			
			dialog_line_arg_dict[arg_key] = arg_value
		ParserEvents.dialog_line_args_passed.emit(actor_name, dialog_line_arg_dict)
	return actor_name


## Override this to set custom name label behavior beyond writing the text to [member name_label].
## [br][b]Note:[/b] If you override this, you should probably also consider overriding [method _get_name_label_text()].
func _set_name_label_text(display_name : String, prefix := "", suffix := ""):
	name_label.text = str(
		name_prefix,
		display_name,
		name_suffix
	)


func _get_name_label_text() -> String:
	return name_label.text


## Updates the [member name_label] for [param actor_name], including [member name_style],
## name color, name fetched from [member name_map], etc. Or hides it if [param actor_name]
## is part of [member blank_names]. [br]
## Uses the raw keys defined in DIISIS.
func update_name_label(actor_name: String):
	ParserEvents.actor_name_about_to_change.emit(actor_name)
	_is_last_actor_name_different = (actor_name != current_raw_name)
	_raw_name_was_empty = current_raw_name.is_empty()
	current_raw_name = actor_name
	
	var display_name : String = _get_actor_name(actor_name)
	var name_color : Color = _get_actor_color(actor_name)
	var name_outline_color : Color = _get_actor_outline_color(actor_name)
	var name_outline_size : int = _get_actor_outline_size(actor_name)
	
	if name_style == NameStyle.NAME_LABEL:
		_set_name_label_text(
			display_name,
			name_prefix,
			name_suffix
		)
		
		var label_settings : LabelSettings = get_label_settings(actor_name)
		if name_label is Label:
			name_label.label_settings = label_settings
		elif name_label is RichTextLabel:
			_apply_label_settings_to_rtl(label_settings, name_label)
		
		if actor_name in blank_names or chatlog_enabled:
			name_container.hide()
		else:
			name_container.show()
	
	var name_visible:bool
	if name_style == NameStyle.NAME_LABEL:
		name_visible = name_container.visible
	elif name_style == NameStyle.PREPEND:
		name_visible = not blank_names.has(current_raw_name)
	elif name_style == NameStyle.NONE:
		name_visible = false
	
	ParserEvents.display_name_changed.emit(display_name, name_visible)
	ParserEvents.actor_name_changed.emit(actor_name, name_visible)


func _apply_label_settings_to_rtl(settings : LabelSettings, label : RichTextLabel) -> void:
	if not settings:
		return
	var text := label.text
	
	text = str(
		"[color=%s]" % settings.font_color.to_html(),
		"[outline_color=%s]" % settings.outline_color.to_html(),
		"[outline_size=%s]" % settings.outline_size,
		"[font_size=%s]" % settings.font_size,
		text,
		"[/font_size]",
		"[/outline_size]",
		"[/outline_color]",
		"[/color]",
	)
	
	label.bbcode_enabled = true
	label.text = text


func get_label_settings(
	actor : String,
	access_mode := LabelSettingsAccessMode.INHERIT
) -> LabelSettings:
	var config : LineReaderActorConfig = actor_config.get(actor)
	if not config:
		return null
	
	if access_mode == LabelSettingsAccessMode.BOTH:
		push_warning("Function does not support BOTH access mode, defaulting to INHERIT")
		access_mode = LabelSettingsAccessMode.INHERIT
	
	if (access_mode == LabelSettingsAccessMode.INHERIT and not chatlog_enabled) or\
		(access_mode == LabelSettingsAccessMode.DEFAULT):
		return config.default_settings
	
	if (access_mode == LabelSettingsAccessMode.INHERIT and chatlog_enabled) or\
		(access_mode == LabelSettingsAccessMode.CHATLOG):
		if config.chatlog_settings:
			return config.chatlog_settings
	
		return config.default_settings
	
	return config.default_settings


func _can_text_container_be_visible() -> bool:
	if line_type == DIISIS.LineType.TEXT:
		return show_text_during_text or text_container.visible
	if line_type == DIISIS.LineType.CHOICE:
		return show_text_during_choices
	if line_type == DIISIS.LineType.INSTRUCTION:
		match instruction_text_mode:
			InstructionTextMode.SHOW:
				return true
			InstructionTextMode.HIDE:
				return false
			InstructionTextMode.SMART:
				return not _text_container_smart_visibility
	return false


func _go_to_end_of_dialog_line():
	_set_dialog_line_index(_dialog_lines.size() - 1)
func _go_to_start_of_dialog_line():
	_set_dialog_line_index(0)


func _erase_dialog_line(index : int) -> void:
	_dialog_actors.remove_at(index)
	_dialog_lines.remove_at(index)
	
	if _dialog_line_index > index:
		_dialog_line_index -= 1


var _currently_speaking_name := ""
var _currently_speaking_visible := true

func _on_name_label_updated(
	actor_name: String,
	is_name_container_visible: bool
):
	_currently_speaking_name = actor_name
	_currently_speaking_visible = is_name_container_visible and name_style == NameStyle.NAME_LABEL

func get_subaddress() -> String:
	return str(Parser.page_index, ".", line_index, ".", _dialog_line_index)

## returns length 3 if text or length 2 if not text
func get_subaddress_arr(fill_with_zero := true) -> Array:
	var result := [Parser.page_index, line_index]
	if line_type == DIISIS.LineType.TEXT and Pages.use_dialog_syntax:
		result.append(_dialog_line_index)
	elif fill_with_zero:
		result.append(0)
	return result

## Automation to append stuff to parser history
func _on_body_label_text_changed(old_text: String,
	new_text: String,
	lead_time: float):
	var sub_address := get_subaddress()
	if _subaddresses_in_history.has(sub_address):
		return
	_subaddresses_in_history.append(sub_address)
	var name_prefix : String
	if _currently_speaking_name in blank_names:
		name_prefix = "    "
	elif _currently_speaking_visible:
		name_prefix = str(_get_full_prefix(_currently_speaking_name, false), ": ")
	else:
		name_prefix == ""
	Parser.call_deferred("append_to_history", (str(name_prefix, new_text)))


func _get_full_prefix(actor_key : String, include_separator := true) -> String:
	if name_style == NameStyle.NONE:
		return ""
	elif name_style == NameStyle.NAME_LABEL and not _currently_speaking_visible:
		return ""
	var display_name: String = _get_actor_name(current_raw_name)
	var wrappers := _get_actor_color_prepend_tag_pair(current_raw_name)
	var full_prefix = str(
		name_prefix,
		get_actor_config_property("name_prefix", current_raw_name, ""),
		wrappers[0],
		display_name,
		wrappers[1],
		get_actor_config_property("name_suffix", current_raw_name, ""),
		name_suffix,
		_get_prepend_separator_sequence() if include_separator else "",
	)
	return full_prefix


func _on_comment(comment: String, pos : int):
	#Color("7a7a7ad9")
	print_rich(str("[color=7a7a7ad9]", Parser.get_address(), ":", pos, " "), comment, "[/color]")


#region InstructionHandler
enum CallMode {
	CALL,
	FUNC,
}

var _delay_before := 0.0
var _delay_after := 0.0:
	set(value):
		_delay_after = value
		_delay_after_max = _delay_after
var _delay_after_max : float
# NOTE: keep this public because at least loner dog needed that
## Currently running instruction. Check for [member is_executing] first.
var execution_text := ""
## This variable determines if [LineReader] is currently awaiting the callback of [method Parser.function_acceded].
## [br][b]Do not write to it.[/b]
var is_executing := false
var _has_executed := false
var _has_received_execute_callback := false
var _emitted_complete := false

func _serialize_instruction_handler_data() -> Dictionary:
	return {
		"delay_before" : _delay_before,
		"delay_after" : _delay_after,
		"execution_text" : execution_text,
		"is_executing" : is_executing,
		"_has_executed" : _has_executed,
		"_has_received_execute_callback" : _has_received_execute_callback,
		"_emitted_complete" : _emitted_complete,
	}

func _deserialize_instruction_handler_data(data: Dictionary):
	for key in data:
		set(key, data.get(key))

func finish_waiting_for_instruction():
	_has_received_execute_callback = true
	
	if not _emitted_complete and _delay_after <= 0:
		ParserEvents.instruction_completed.emit(execution_text, _delay_after)
		_on_instruction_wrapped_completed()
		ParserEvents.instruction_completed_after_delay.emit(execution_text, _delay_after)
		is_executing = false
		_emitted_complete = true

func _wrapper_execute(text : String, delay_before_seconds := 0.0, delay_after_seconds := 0.0):
	await get_tree().process_frame
	_delay_after = delay_after_seconds
	_delay_before = delay_before_seconds
	execution_text = text
	_has_executed = false
	is_executing = true
	_has_received_execute_callback = true
	ParserEvents.instruction_started.emit(execution_text, _delay_before)
	_emitted_complete = false

func _get_property_from_self_or_autoload(property:String):
	var autoload : String
	if "." in property:
		autoload = property.split(".")[0]
	
	var result
	if autoload:
		property = property.split(".")[1]
		result = get_tree().root.get_node(autoload).get(property)
	else:
		result = get(property)
	
	return result


## Calls a function in itself with the signalute of [param text].[br]
## If [param call_mode] is Call, [signal ParserEvents.function_called] will be emitted. A [param call_position] of -1 means it was called by an instruction line. Positive integers are the text indices for inline calls using the [code]<call:>[/code] tag.[br][br]
## CallMode Func returns the string representation of the return value. This is used internally for [code]<func:>[/code] tags.
func call_from_string(text:String, call_mode := CallMode.CALL, call_position := -1):
	var func_name = text.split("(")[0]
	var autoload : String
	if "." in func_name:
		autoload = func_name.split(".")[0]
	text = text.trim_prefix(str(func_name, "("))
	text = text.trim_suffix(")")
	var parts
	if text.is_empty():
		parts = []
	else:
		parts = text.split(",")
	
	var args := []
	var i := 0
	var arg_names : Array = Pages.get_custom_method_arg_names(func_name)
	var arg_types : Array = Pages.get_custom_method_types(func_name)
	for type in arg_types:
		if i >= parts.size():
			break
		var arg_string : String = parts[i]
		while arg_string.begins_with(" "):
			arg_string = arg_string.trim_prefix(" ")
		while arg_string.ends_with(" "):
			arg_string = arg_string.trim_suffix(" ")
		var default = Parser.get_custom_method_defaults(func_name).get(arg_names[i])
		if arg_string == "*" and default != null:
			arg_string = str(default)
		args.append(_str_to_typed(arg_string, type))
		
		i += 1
	
	var result
	if autoload:
		func_name = func_name.split(".")[1]
		result = get_tree().root.get_node(autoload).callv(func_name, args)
	else:
		result = callv(func_name, args)
	match call_mode:
		CallMode.FUNC:
			return str(result)
		CallMode.CALL:
			ParserEvents.function_called.emit(func_name, args, call_position, result)
			return result

func callv_custom(method_name:String, argv):
	var autoload : String
	if "." in method_name:
		autoload = method_name.split(".")[0]
	var result
	if autoload:
		method_name = method_name.split(".")[1]
		result = get_tree().root.get_node(autoload).callv(method_name, argv)
	else:
		result = callv(method_name, argv)
	return result

func _execute(instruction_text: String) -> bool:
	var instruction_name := instruction_text.split("(")[0]
	if (not has_method(instruction_name)) and (not "." in instruction_name):
		push_error(str("Function ", instruction_name, " not found in ", name,"."))
		return false
	var result = call_from_string(instruction_text)
	if result is bool:
		var r : bool = result
		if _delay_after_max > 0:
			r = true
		if _delay_before > 0:
			r = true
		_text_container_smart_visibility = r
	else:
		_text_container_smart_visibility = false
		
	if not result is bool:
		if warn_on_non_bool_function_return:
			push_warning(str("Function ", instruction_name, " in ", name, " should return true or false."))
		return false
	return result

#endregion

## Returns an array of all actors that speak in this line. If [param empty_if_not_text] is true (default), the array will be empty if the current line isn't of type [enum DIISIS.LineType.TEXT].
func get_actor_names_in_line(empty_if_not_text:=true) -> Array:
	if empty_if_not_text:
		if line_type != DIISIS.LineType.TEXT:
			return []
	var result := []
	for actor in _dialog_actors:
		if not actor in result:
			result.append(actor)
	return result

func set_chatlog_enabled(value:bool) -> void:
	chatlog_enabled = value

func set_custom_text_speed_override(value:int) -> void:
	custom_text_speed_override = value

#func _fit_to_max_line_count(lines: Array):
	#if body_label_max_lines <= 0 or chatlog_enabled:
		#return
	#
	#var new_chunks := []
	#var label : RichTextLabel = RichTextLabel.new()
	#add_child(label)
	#label.visible = false
	#label.bbcode_enabled = true
	#label.theme = body_label.get_theme()
	#label.size = body_label.size
	#
	#var i := 0
	#while i < lines.size():
		#var line_height:=0
		#var content_height := 0
		#
		#var name_prefix:String
		#var name_length:int
		#if name_style == NameStyle.PREPEND:
			#var actor_name = _dialog_actors[_dialog_line_index]
			#var display_name: String = name_map.get(_dialog_actors[_dialog_line_index], _dialog_actors[_dialog_line_index])
			#display_name = display_name.substr(0, display_name.find("{"))
			#name_prefix = str(_wrap_in_color_tags_if_present(actor_name), _get_prepend_separator_sequence())
			#name_length = display_name.length() + _get_prepend_separator_sequence().length()
		#elif name_style == NameStyle.NAME_LABEL:
			#name_prefix = ""
			#name_length = 0
		#
		#var line:String = lines[i]
		#label.text = line
		#label.visible_characters = 1
		#if line_height == 0:
			#line_height = label.get_content_height()
		#
		#label.text = str(name_prefix,line,)
		#
		#while content_height <= line_height * body_label_max_lines:
			#if label.text.is_empty():
				#break
			#label.visible_characters += 1
			#content_height = label.get_content_height()
			#if content_height > line_height * body_label_max_lines:
				#label.text = label.text.trim_prefix(name_prefix)
				#label.visible_characters -= 1
				#label.visible_characters -= name_length
				#while label.text[label.visible_characters] != " ":
					#label.visible_characters -= 1
				#label.bbcode_enabled = false
				#var bbcode_padding := 0
				#var scan_index := 0
				#while scan_index < label.visible_characters:
					#scan_index += 1
					#if label.text[scan_index] == "[":
						#if label.text[scan_index-1] == "\\[":
							#scan_index += 1
							#continue
						#var tag_end = label.text.find("]", scan_index)
						#if label.text.length() >= scan_index + 3:
							#if (
								#label.text[scan_index + 1] == "i" and
								#label.text[scan_index + 2] == "m" and
								#label.text[scan_index + 3] == "g"):
									#tag_end = label.text.find("[/img]") + 4
							#elif (
								#label.text[scan_index + 1] == "u" and
								#label.text[scan_index + 2] == "r" and
								#label.text[scan_index + 3] == "l"):
									#tag_end = label.text.find("[/url]") + 4
						#bbcode_padding += tag_end - scan_index + 2
						#scan_index = tag_end
				#
				#
				#var fitting_raw_text := label.text.substr(0, label.visible_characters + bbcode_padding)
				#line = line.trim_prefix(fitting_raw_text)
				#label.text = line
				#new_chunks.append(fitting_raw_text)
				#label.bbcode_enabled = true
				#content_height = 0
				#label.visible_characters = 0
				#continue
			#
			#if label.visible_ratio == 1.0:
				#new_chunks.append(line)
				#break
			#
		#i += 1
	##_line_chunks = new_chunks
	#label.queue_free()

func is_at_end_of_line(non_text_return_value:=true) -> bool:
	if line_type != DIISIS.LineType.TEXT:
		return non_text_return_value
	return body_label.visible_ratio == 1 and _dialog_line_index == _dialog_lines.size() - 1


## Gives the amount of progress to make with a body label for any given text.
## [br]Useful for text speed previews in options menus
static func get_body_label_progress_step(text_speed : float, parsed_text : String, delta) -> float:
	return (text_speed / parsed_text.length()) * delta


func _str_to_typed(value:String, type:int):
	match type:
		TYPE_FLOAT:
			return float(value)
		TYPE_INT:
			return int(value)
		TYPE_BOOL:
			var cast : bool = true if value == "true" else false
			return cast
	return String(value)


func _get_next_natural_line(for_type : DIISISGlobal.LineType = DIISISGlobal.LineType.TEXT):
	return Parser.get_next_natural_line_address(Parser.page_index, line_index, for_type)


func is_reading_blank_name() -> bool:
	return current_raw_name in blank_names
