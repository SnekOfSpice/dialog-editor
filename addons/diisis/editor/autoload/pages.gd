@tool
extends Node


enum RegionDeliniation {
	PAGES,
	INSTRUCTIONS,
}

enum ElipseC12NMode {
	REMAIN,
	UPPER,
	LOWER,
}
var capitalization_rule_after_elipse : ElipseC12NMode = ElipseC12NMode.REMAIN


var auto_complete_context := ""

var stringkits := {"character": ["narrator", "amber"], "amber-emotion" : ["neutral", "happy"]}
var stringkit_titles := ["character", "amber-emotion"]
var stringkit_dialog_arguments := ["amber-emotion"]
var stringkit_title_for_dialog_syntax := "character"
var stringkit_title_for_skillchecks := "character"
var use_dialog_syntax := true
var text_lead_time_same_actor := 0.0
var text_lead_time_other_actor := 0.0
const NEGATIVE_INF := -int(INF)
var id_counter := NEGATIVE_INF

# needs to be duplicated to modify
const PUNCTUATION_MARKS := [
	".", "?", "~", "!", ":", ";", "]", ">", "*", "<", "\"", "-", "^"
]


const PREFERENCE_PROPS := [
	"append_periods",
	"collapse_conditional_controls_by_default",
	"confirm_linearize",
	"current_page_number_by_file_name",
	"default_address_mode_pages",
	"first_index_as_page_reference_only",
	"fix_apostrophes",
	"page_scroll_by_idx_by_file_name",
	"preferences_export",
	"preferences_import",
	"preferences_l10n",
	"region_baking_enabled",
	"region_delination",
	"region_delinator_instruction",
	"replacement_rules",
	"require_colons_on_actor_ingestion",
	"save_on_play",
	"shader",
	"theme",
	"show_facts_buttons",
	"show_updating_status",
	"silly",
	"validate_function_calls_on_focus",
	"warn_on_fact_deletion",
	"editor_page_view",
	"editor_text_size_id",
	"ingest_is_capitalize_checked",
	"ingest_is_whitespace_checked",
	"ingest_is_punctuation_checked",
	"capitalization_rule_after_elipse",
]

const ALLOWED_INSTRUCTION_NAME_CHARACTERS := [
	"a","b","c","d","e","f","g","h","i","j","k","l","m","n","o","p","q","r","s","t","u","v","w","x","y","z",
	"A","B","C","D","E","F","G","H","I","J","K","L","M","N","O","P","Q","R","S","T","U","V","W","X","Y","Z",
	"_",
	"1","2","3","4","5","6","7","8","9","0",
	"."
]
const LETTERS := ["a","b","c","d","e","f","g","h","i","j","k","l","m","n","o","p","q","r","s","t","u","v","w","x","y","z",]

var empty_strings_for_l10n := false
var locales_to_export := ["af_ZA", "sq_AL", "ar_SA", "hy_AM", "az_AZ", "eu_ES", "be_BY", "bn_IN", "bs_BA", "bg_BG", "ca_ES", "zh_CN", "zh_TW", "hr_HR", "cs_CZ", "da_DK", "nl_NL", "en_US", "et_EE", "fo_FO", "fi_FI", "fr_FR", "gl_ES", "ka_GE", "de_DE", "el_GR", "gu_IN", "he_IL", "hi_IN", "hu_HU", "is_IS", "id_ID", "it_IT", "ja_JP", "kn_IN", "kk_KZ", "kok_IN", "ko_KR", "lv_LV", "lt_LT", "mk_MK", "ms_MY", "ml_IN", "mt_MT", "mr_IN", "mn_MN", "se_NO", "nb_NO", "nn_NO", "fa_IR", "pl_PL", "pt_BR", "pa_IN", "ro_RO", "ru_RU", "sr_BA", "sk_SK", "es_ES", "sw_KE", "sv_SE", "syr_SY", "ta_IN", "te_IN", "th_TH", "tn_ZA", "tr_TR", "uk_UA", "uz_UZ", "vi_VN", "cy_GB", "xh_ZA", "zu_ZA"]
const DOMINANT_LOCALES := ["af_ZA", "sq_AL", "ar_SA", "hy_AM", "az_AZ", "eu_ES", "be_BY", "bn_IN", "bs_BA", "bg_BG", "ca_ES", "zh_CN", "zh_TW", "hr_HR", "cs_CZ", "da_DK", "nl_NL", "en_US", "et_EE", "fo_FO", "fi_FI", "fr_FR", "gl_ES", "ka_GE", "de_DE", "el_GR", "gu_IN", "he_IL", "hi_IN", "hu_HU", "is_IS", "id_ID", "it_IT", "ja_JP", "kn_IN", "kk_KZ", "kok_IN", "ko_KR", "lv_LV", "lt_LT", "mk_MK", "ms_MY", "ml_IN", "mt_MT", "mr_IN", "mn_MN", "se_NO", "nb_NO", "nn_NO", "fa_IR", "pl_PL", "pt_BR", "pa_IN", "ro_RO", "ru_RU", "sr_BA", "sk_SK", "es_ES", "sw_KE", "sv_SE", "syr_SY", "ta_IN", "te_IN", "th_TH", "tn_ZA", "tr_TR", "uk_UA", "uz_UZ", "vi_VN", "cy_GB", "xh_ZA", "zu_ZA"]
const LOCALES := ["af_ZA","sq_AL","ar_DZ","ar_BH","ar_EG","ar_IQ","ar_JO","ar_KW","ar_LB","ar_LY","ar_MA","ar_OM","ar_QA","ar_SA","ar_SY","ar_TN","ar_AE","ar_YE","hy_AM","az_AZ","eu_ES","be_BY","bn_IN","bs_BA","bg_BG","ca_ES","zh_CN","zh_HK","zh_MO","zh_SG","zh_TW","hr_HR","cs_CZ","da_DK","nl_BE","nl_NL","en_AU","en_BZ","en_CA","en_IE","en_JM","en_NZ","en_PH","en_ZA","en_TT","en_VI","en_GB","en_US","en_ZW","et_EE","fo_FO","fi_FI","fr_BE","fr_CA","fr_FR","fr_LU","fr_MC","fr_CH","gl_ES","ka_GE","de_AT","de_DE","de_LI","de_LU","de_CH","el_GR","gu_IN","he_IL","hi_IN","hu_HU","is_IS","id_ID","it_IT","it_CH","ja_JP","kn_IN","kk_KZ","kok_IN","ko_KR","lv_LV","lt_LT","mk_MK","ms_BN","ms_MY","ml_IN","mt_MT","mr_IN","mn_MN","se_NO","nb_NO","nn_NO","fa_IR","pl_PL","pt_BR","pt_PT","pa_IN","ro_RO","ru_RU","sr_BA","sr_CS","sk_SK","sl_SI","es_AR","es_BO","es_CL","es_CO","es_CR","es_DO","es_EC","es_SV","es_GT","es_HN","es_MX","es_NI","es_PA","es_PY","es_PE","es_PR","es_ES","es_UY","es_VE","sw_KE","sv_FI","sv_SE","syr_SY","ta_IN","te_IN","th_TH","tn_ZA","tr_TR","uk_UA","uz_UZ","vi_VN","cy_GB","xh_ZA","zu_ZA",]
var default_locale := "en_US"

var facts := {}
var local_line_insert_offset:int

var custom_method_defaults := {}
var custom_method_stringkit_limiters := {}
var callable_autoloads := []
var ingestion_actor_declaration := ""
var evaluator_modified_times := {}
# oh god have mercy on me
# im sorry diisis this is an actual sti I just gave you jfc
# i couldnt figure out why the choice labels would just refuse to get updated on import
var text_hacks_by_id := {}


var editor:DiisisEditor

var page_data := {}
var text_data := {}

## path to scripts to access funcs and vars from. they inherit from line_reader or are autoloads
var evaluator_paths := []

const TOOLTIP_CAPITALIZE := "Capitalizes words around sentence beginnings and punctuation."
const TOOLTIP_NEATEN_WHITESPACE := "Cleans up spaces around punctuation marks, tags, brackets. Successive spaces get collapsed into one."
const TOOLTIP_FIX_PUNCTUATION := "Add periods. (maybe do other stuff in the future)"
const TOOLTIP_FIX_SKILLCHECK_INDENTATION := "Indent skillchecks. Is only a visual aid to help with nested skillchecks.\nShortcut: Ctrl+Shift+T\nUndo: Ctrl+Shift+Alt+T"

#region toggle settings
const TOGGLE_SETTINGS := {
	"save_on_play" : "Saves the DIISIS script when you start playing in Godot (with F5 or otherwise)",
	"warn_on_fact_deletion" : "Prompts you to confirm the deletion of a page, line, or choice item if that object or any of its children contains facts. (not conditionals)",
	"show_facts_buttons" : "Shows toggle buttons to open and close facts & conditionals. (Hide if you write kinetic novels or whatever)",
	"collapse_conditional_controls_by_default" : "Determines if Conditionals have their combine mode and resulting behavior hidden by default.",
	"silly" : "Adds a bit of visual fluff to the editor :3",
	"show_updating_status" : "Shows an indicator when diisis is working (may appear unresponsive at times.)",
	"confirm_linearize" : "Adds a confirm dialogue to the \"Linearize\" option in the Pages window.",
	"first_index_as_page_reference_only" : "If enabled, Pages will only consider being referenced by choices when those choices target line index 0. If disabled, the page indexes all choices that point to any line on it.",
	"validate_function_calls_on_focus" : "Checks if all functions match the source scripts when refocusing the editor window. Might cause a few frames of stutters.",
	"require_colons_on_actor_ingestion" : "If enabled, requires ingested dialogue to start with key + \":\". If disabled, a trailing space is fine too but might lead to unintended syntax if you have a dialog line starting with \"a \" (article) or \"n \"(shortform of &)."
}


var loopback_references_by_page := {}
var jump_page_references_by_page := {}
#endregion

const STRING_SETTINGS := {
	"shader" : "Applies a shader to the editor. Restart to apply. Accepts res:// and uid:// paths :3",
	"theme" : "asf",
}



#region prefs
var append_periods := true
var collapse_conditional_controls_by_default := true
var confirm_linearize := true
var current_page_number_by_file_name := {}
var default_address_mode_pages : AddressModeButton.Mode = AddressModeButton.Mode.OBJECT
var first_index_as_page_reference_only := true
var fix_apostrophes := true
var page_scroll_by_idx_by_file_name := {}
var preferences_import := {}
var preferences_export := {}
var preferences_l10n := {}
var region_baking_enabled := false
var region_delination := RegionDeliniation.PAGES
var region_delinator_instruction := ""
var replacement_rules := []
var require_colons_on_actor_ingestion := true
var save_on_play := true
var shader := ""
var theme : String = DiisisEditor.DEFAULT_THEME
var show_facts_buttons := true
var show_updating_status := true
var silly := true
var validate_function_calls_on_focus := false
var warn_on_fact_deletion := true
var editor_page_view : DiisisEditor.PageView = DiisisEditor.PageView.FULL
var editor_text_size_id : int = 3
var ingest_is_capitalize_checked := false
var ingest_is_whitespace_checked := true
var ingest_is_punctuation_checked := false
#endregion

var import_modified_times_by_path := {}
const DEFAULT_REPLACEMENT_RULES := [
	{
		"enabled" : false,
		"name" : "ellipsis",
		"symbol" : "...",
		"replacement" : "…"
	},
	{
		"enabled" : false,
		"name" : "leading quote",
		"symbol" : " \"",
		"replacement" : " «"
	},
	{
		"enabled" : false,
		"name" : "trailing quote",
		"symbol" : "\" ",
		"replacement" : "» "
	},
	{
		"enabled" : false,
		"name" : "n dash",
		"symbol" : "--",
		"replacement" : "–"
	},
	{
		"enabled" : false,
		"name" : "m dash",
		"symbol" : "---",
		"replacement" : "—"
	},
	{
		"enabled" : false,
		"name" : "double space",
		"symbol" : " ",
		"replacement" : "  "
	},
]

signal pages_modified

func sync_line_references():
	loopback_references_by_page.clear()
	jump_page_references_by_page.clear()
	for page_index in page_data.keys():
		var page := get_page_data(page_index)
		var line_index := 0
		for line in page.get("lines", []):
			if line.get("line_type") != DIISISGlobal.LineType.CHOICE:
				line_index += 1
				continue
			
			for choice in line.get("content").get("choices"):
				var loopback_page : int = choice.get("loopback_target_page")
				var loopback_line : int = choice.get("loopback_target_line")
				var jump_page : int = choice.get("target_page")
				var jump_line : int = choice.get("target_line")
				
				var address : String = choice.get("address")
				
				if choice.get("loopback"):
					if loopback_references_by_page.has(loopback_page):
						if loopback_references_by_page.get(loopback_page).has(loopback_line):
							loopback_references_by_page.get(loopback_page).get(loopback_line).append(address)
						else:
							loopback_references_by_page[loopback_page][loopback_line] = [address]
					else:
						loopback_references_by_page[loopback_page] = {loopback_line : [address]}

				if choice.get("do_jump_page"):
					if jump_page_references_by_page.has(jump_page):
						if jump_page_references_by_page.get(jump_page).has(jump_line):
							jump_page_references_by_page.get(jump_page).get(jump_line).append(address)
						else:
							jump_page_references_by_page[jump_page][jump_line] = [address]
					else:
						jump_page_references_by_page[jump_page] = {jump_line : [address]}
		
			line_index += 1


func serialize() -> Dictionary:
	var counts := get_count_total()
	var data := {
		"callable_autoloads": callable_autoloads,
		"character_count" : counts.y,
		"custom_method_stringkit_limiters": custom_method_stringkit_limiters,
		"custom_method_defaults": custom_method_defaults,
		"default_locale" : default_locale,
		"stringkits": stringkits,
		"stringkit_titles": stringkit_titles,
		"stringkit_dialog_arguments": stringkit_dialog_arguments,
		"stringkit_title_for_dialog_syntax": stringkit_title_for_dialog_syntax,
		"stringkit_title_for_skillchecks": stringkit_title_for_skillchecks,
		"empty_strings_for_l10n": empty_strings_for_l10n,
		"evaluator_modified_times": evaluator_modified_times,
		"facts": facts,
		"file_config": get_file_config(),
		"full_custom_method_defaults": _get_custom_method_full_defaults(),
		"id_counter" : id_counter,
		"import_modified_times_by_path" : import_modified_times_by_path,
		"ingestion_actor_declaration": ingestion_actor_declaration,
		"locales_to_export" : locales_to_export,
		"page_data" : page_data,
		"text_data" : text_data,
		"text_lead_time_other_actor": text_lead_time_other_actor,
		"text_lead_time_same_actor": text_lead_time_same_actor,
		"use_dialog_syntax": use_dialog_syntax,
		"word_count" : counts.x,
	}
	
	if region_baking_enabled:
		data["regions"] = get_regions()
	#for setting in TOGGLE_SETTINGS.keys():
		#data[setting] = get(setting)
	#for setting in STRING_SETTINGS.keys():
		#data[setting] = get(setting)
	return data

func deserialize(data:Dictionary):
	# all keys are now strings instead of ints
	var int_data = {}
	var local_page_data = data.get("page_data", {})
	for i in local_page_data.size():
		var where = int(local_page_data.get(str(i)).get("number"))
		int_data[where] = local_page_data.get(str(i)).duplicate()
	
	page_data.clear()
	page_data = int_data.duplicate()
	custom_method_defaults = data.get("custom_method_defaults", {})
	custom_method_stringkit_limiters = data.get("custom_method_stringkit_limiters", {})
	callable_autoloads = data.get("callable_autoloads", [])
	ingestion_actor_declaration = data.get("ingestion_actor_declaration", "")
	evaluator_modified_times = data.get("evaluator_modified_times", {})
	for key in evaluator_modified_times.keys():
		evaluator_modified_times[key] = int(evaluator_modified_times.get(key))
	var fact_fix := {}
	var fact_data : Dictionary = data.get("facts", {})
	for fact_name in fact_data:
		if fact_data.get(fact_name) is bool:
			fact_fix[fact_name] = fact_data.get(fact_name)
		else:
			fact_fix[fact_name] = int(fact_data.get(fact_name))
	facts = fact_fix
	# backwards compatibility with files below 0.7 where stringkits where called dropdowns
	stringkits = data.get("stringkits", data.get("dropdowns", {}))
	stringkit_titles = data.get("stringkit_titles", data.get("dropdown_titles", []))
	stringkit_dialog_arguments = data.get("stringkit_dialog_arguments", data.get("dropdown_dialog_arguments", []))
	stringkit_title_for_dialog_syntax = data.get("stringkit_title_for_dialog_syntax", data.get("dropdown_title_for_dialog_syntax", ""))
	stringkit_title_for_skillchecks = data.get("stringkit_title_for_skillchecks", "")
	locales_to_export = data.get("locales_to_export", DOMINANT_LOCALES)
	default_locale = data.get("default_locale", "en_US")
	empty_strings_for_l10n = data.get("empty_strings_for_l10n", false)
	use_dialog_syntax = data.get("use_dialog_syntax", true)
	text_data = data.get("text_data", {})
	text_lead_time_other_actor = data.get("text_lead_time_other_actor", 0.0)
	text_lead_time_same_actor = data.get("text_lead_time_same_actor", 0.0)
	
		
	id_counter = data.get("id_counter", NEGATIVE_INF)
	import_modified_times_by_path = data.get("import_modified_times_by_path", {})
	
	apply_file_config(data.get("file_config", {}))
	
	# init limiters
	await get_tree().process_frame
	for method in get_all_instruction_names():
		if custom_method_stringkit_limiters.has(method):
			continue
		var arg_data := {}
		for arg in get_custom_method_arg_names(method):
			var type : int = get_custom_method_arg_type(method, arg)
			if type == TYPE_STRING:# or type == TYPE_NIL:
				arg_data.set(arg, [])
		if not arg_data.is_empty():
			custom_method_stringkit_limiters.set(method, arg_data)



func clear() -> void:
	deserialize({})


func get_page_count() -> int:
	return page_data.size()


func get_line_count(page : int) -> int:
	return get_page_data(page).get("lines", []).size()


func create_page_data(number : int, overwrite_existing := false, overwrite_data := {}):
	if page_data.keys().has(number) and not overwrite_existing:
		push_warning(str("page_data already has page with number ", number))
		return
	page_data[number] = {
		"number": number,
		"page_key": "",
		"lines": [],
		"next": number + 1
	}
	if overwrite_existing:
		page_data[number] = {
		"number": overwrite_data.get("number", number),
		"page_key": overwrite_data.get("page_key", ""),
		"lines": overwrite_data.get("lines", []),
		"next": overwrite_data.get("next", number + 1)
	}
	
	emit_signal("pages_modified")

func swap_pages(page_a: int, page_b: int):
	if not (page_data.keys().has(page_a) and page_data.keys().has(page_b)):
		return
	
	swap_page_references(page_a, page_b)
	
	# it's actually important that we don't use get_page_data here
	var data_a = page_data.get(page_a)
	var data_b = page_data.get(page_b)
	data_b["number"] = page_a
	data_a["number"] = page_b
	page_data[page_a] = data_b
	page_data[page_b] = data_a
	
func swap_line_references(on_page:int, from:int, to:int):
	var edited_current_page := false
	
	var current_page_number := editor.get_current_page_number()
	for page in page_data.values():
		for line in page.get("lines"):
			if line.get("line_type") == DIISIS.LineType.CHOICE:
				var content = line.get("content")
				for choice in content.get("choices"):
					var page_number : int = page.get("number")
					if choice.get("target_page") == on_page:
					
						if choice.get("target_line") == from and choice.get("jump_address_mode", AddressModeButton.Mode.OBJECT) == AddressModeButton.Mode.OBJECT:
							choice["target_line"] = to
							if page_number == current_page_number:
								edited_current_page = true
						elif choice.get("target_line") == to and choice.get("jump_address_mode", AddressModeButton.Mode.OBJECT) == AddressModeButton.Mode.OBJECT:
							choice["target_line"] = from
							if page_number == current_page_number:
								edited_current_page = true
					
					if choice.get("loopback_target_page") == on_page:
						if choice.get("loopback_target_line") == from and choice.get("loop_address_mode", AddressModeButton.Mode.OBJECT) == AddressModeButton.Mode.OBJECT:
							choice["loopback_target_line"] = to
							if page_number == current_page_number:
								edited_current_page = true
						elif choice.get("loopback_target_line") == to and choice.get("loop_address_mode", AddressModeButton.Mode.OBJECT) == AddressModeButton.Mode.OBJECT:
							choice["loopback_target_line"] = from
							if page_number == current_page_number:
								edited_current_page = true
	
	if edited_current_page:
		await get_tree().process_frame
		editor.refresh(false, true)


func get_lines(page_number: int):
	return get_page_data(page_number).get("lines")

func swap_page_references(from: int, to: int):
	for page in page_data.values():
		if page.get("meta.address_mode_next", default_address_mode_pages) == AddressModeButton.Mode.OBJECT:
			var next = page.get("next")
			if next == from:
				page["next"] = to
			elif next == to:
				page["next"] = from
		
		for line in page.get("lines"):
			if line.get("line_type") == DIISIS.LineType.CHOICE:
				var content = line.get("content")
				for choice in content.get("choices"):
					if choice.get("jump_address_mode", AddressModeButton.Mode.OBJECT) == AddressModeButton.Mode.OBJECT:
						if choice.get("target_page") == from:
							choice["target_page"] = to
						elif choice.get("target_page") == to:
							choice["target_page"] = from
					if choice.get("loop_address_mode", AddressModeButton.Mode.OBJECT) == AddressModeButton.Mode.OBJECT:
						if choice.get("loopback_target_page") == from:
							choice["loopback_target_page"] = to
						elif choice.get("loopback_target_page") == to:
							choice["loopback_target_page"] = from
	await get_tree().process_frame
	editor.refresh(false)

func change_line_references_directional(on_page:int, starting_index_of_change:int, end_index_of_change:int, operation:int):
	var edited_current_page := false
	var current_page_number := editor.get_current_page_number()
	for page in page_data.values():
		for line in page.get("lines"):
			if line.get("line_type") == DIISIS.LineType.CHOICE:
				var content = line.get("content")
				for choice : Dictionary in content.get("choices"):
					var page_number : int = page.get("number")
					if choice.get("target_page") == on_page and choice.get("jump_address_mode") == AddressModeButton.Mode.OBJECT:
						var target_line : int = choice.get("target_line")
						if target_line >= starting_index_of_change and target_line <= end_index_of_change:
							choice["target_line"] = target_line + operation
							if page_number == current_page_number:
								edited_current_page = true
					
					if choice.get("loopback_target_page") == on_page and choice.get("loop_address_mode") == AddressModeButton.Mode.OBJECT:
						var loopback_target_line : int = choice.get("loopback_target_line")
						if loopback_target_line >= starting_index_of_change and loopback_target_line <= end_index_of_change:
							choice["loopback_target_line"] = loopback_target_line + operation
							if page_number == current_page_number:
								edited_current_page = true
					
	local_line_insert_offset += operation
	if edited_current_page:
		await get_tree().process_frame
		editor.refresh(false, true)
	

func change_page_references_dir(changed_page: int, operation:int):
	if operation == 0:
		return
	for page in page_data.values():
		var next : int = page.get("next", page.get("number") + 1)
		if next >= changed_page and page.get("meta.address_mode_next", AddressModeButton.Mode.OBJECT) == AddressModeButton.Mode.OBJECT:
			page["next"] = next + operation
		
		
		for line in page.get("lines"):
			if line.get("line_type") == DIISIS.LineType.CHOICE:
				var content = line.get("content")
				var choices = content.get("choices")
				for choice : Dictionary in choices:
					if choice.get("target_page", 0) >= changed_page and choice.get("jump_address_mode", AddressModeButton.Mode.OBJECT) == AddressModeButton.Mode.OBJECT:
						choice["target_page"] = choice.get("target_page", 0) + operation
					if choice.get("loopback_target_page", 0) >= changed_page and choice.get("loop_address_mode", AddressModeButton.Mode.OBJECT) == AddressModeButton.Mode.OBJECT:
						choice["loopback_target_page"] = choice.get("loopback_target_page", 0) + operation
	
		write_to_user(page, "changed%s" % int(page.get("number")))
	
	await get_tree().process_frame
	editor.refresh(false)

func write_to_user(data:Dictionary, filename):
	var file = FileAccess.open("user://%s.json" % filename, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t"))
	file.close()

func consume_from_user(filename:String, suppress_warning := false) -> Dictionary:
	var file_path := "user://%s.json" % filename
	var data := {}
	if ResourceLoader.exists(file_path):
		var access = FileAccess.open(file_path, FileAccess.READ)
		data = JSON.parse_string(access.get_as_text())
		access.close()
		var d = DirAccess.remove_absolute(file_path)
	elif not suppress_warning:
		push_warning("File %s cannot be consumed because it doesn't exist." % filename)
	return data

func key_exists(key: String) -> bool:
	if key == "":
		return false
	
	for i in page_data.size():
		if page_data.get(i).get("page_key") == key:
			return true
	
	return false

func get_page_key(page_index:int) -> String:
	return str(page_data.get(page_index, {}).get("page_key", ""))

func get_page_number_by_key(key:String) -> int:
	for page in page_data.values():
		if page.get("page_key") == key:
			return page.get("number")
	return -1

## when deserializing, UI elements such as choices may try to reference things that are further down the page
## then this ensures it'll fall back onto the saved data
func get_lines_safe(page_index:int, min_line_index:int) -> Array:
	var page = get_page_data(page_index)
	var lines : Array = page.get("lines")
	if lines.size() > min_line_index:
		return lines
	else:
		return page_data.get(page_index).get("lines")
	
func get_line_type(page_index:int, line_index:int) -> int:
	var lines = get_lines_safe(page_index, line_index)
	return int(lines[line_index].get("line_type"))

func apply_file_config(data:Dictionary):
	evaluator_paths = data.get("evaluator_paths", [])

func get_file_config() -> Dictionary:
	return {
		"evaluator_paths":evaluator_paths
	}

func get_line_type_str(page_index:int, line_index:int) -> String:
	var line_type = get_line_type(page_index, line_index)
	match line_type:
		DIISIS.LineType.TEXT:
			return "Text"
		DIISIS.LineType.CHOICE:
			return "Choice"
		DIISIS.LineType.INSTRUCTION:
			return "Instruction"
		DIISIS.LineType.FOLDER:
			return "Folder"
	return "undefined"

func get_choice_text_adr(address:String, length:=-1):
	var parts : Array[int] = DiisisEditorUtil.get_split_address(address)
	return get_choice_text(parts[0], parts[1], parts[2], length)

func get_choice_text(page_index:int, line_index:int, choice_index:int, length := -1) -> String:
	var page = page_data.get(page_index, {})
	var lines : Array = page.get("lines", [])
	if line_index >= lines.size():
		return "FETCH ERROR (%s, %s)" % [lines.size(), line_index]
	var line = lines[line_index]
	var choice = line.get("content").get("choices")[choice_index]
	var choice_text:String
	if choice.get("choice_text.enabled_as_default", true):
		choice_text = Pages.get_text(choice.get("text_id_enabled", ""))
	else:
		choice_text = Pages.get_text(choice.get("text_id_disabled", ""))
	if length == -1:
		return choice_text
	return choice_text.left(length)

func get_page_references(page_index:int) -> Array:
	if not page_data.has(page_index):
		push_warning(str("cannot get page reference on non-existent page ", page_index))
		return []
	var references := []
	var page : Dictionary = page_data.get(page_index)
	
	for line in page.get("lines"):
		var line_type = line.get("line_type")
		if not line_type == DIISIS.LineType.CHOICE:
			continue
		var content = line.get("content")
		
		for choice in content.get("choices"):
			var jump_page :bool=choice.get("do_jump_page", false)
			if jump_page:
				references.append(choice.get("target_page", 0))
	
	if not page.get("terminate", false):
		references.append(page.get("next", 0))
	
	return references

func add_page_data(at: int, new_data := {}):
	# reindex all after at
	for i in range(get_page_count() - 1, at - 1, -1):
		var data = page_data.get(i)
		var new_number := int(i + 1)
		data["number"] = new_number
		page_data[new_number] = data
	# insert page
	create_page_data(at, true, new_data)

func delete_page_data(at: int):
	if not page_data.keys().has(at):
		push_warning(str("could not delete page ", at, " because it doesn't exist"))
		return
	if page_data.keys().size() <= 1:
		push_warning(str("cannot delete last page"))
		return
	
	var new_data := {}
	for i in get_page_count():
		var data = get_page_data(i).duplicate(true)
		if data.get("number") == at:
			continue
		if data.get("number") > at:
			var new_number : int = data.get("number") - 1
			data["number"] = new_number
			new_data[new_number] = data
		else:
			new_data[int(i)] = data
	page_data.clear()
	page_data = new_data
	
	await get_tree().process_frame
	
	change_page_references_dir(at, -1)

func get_data_from_address(address:String) -> Dictionary:
	var cpn = editor.get_current_page_number()
	var address_page = DiisisEditorUtil.get_split_address(address)[0]
	# if current page is address
	if cpn == address_page:
		var target = DiisisEditorUtil.get_node_at_address(address)
		return target.serialize()
	# get from internal data
	var depth = DiisisEditorUtil.get_address_depth(address)
	var parts = DiisisEditorUtil.get_split_address(address)
	
	if depth == DiisisEditorUtil.AddressDepth.PAGE:
		return page_data.get(address_page)
	elif depth == DiisisEditorUtil.AddressDepth.LINE:
		var lines : Array = page_data.get(address_page).get("lines")
		return lines[parts[1]]
	elif depth == DiisisEditorUtil.AddressDepth.CHOICE_ITEM:
		var lines : Array = page_data.get(address_page).get("lines")
		var line : Dictionary = lines[parts[1]]
		return line.get("content", {}).get("choices", [])[parts[2]]
	push_warning("This shouldn't happen.")
	return {}


# Godot sometimes starts throwing errors "member request_delete is not a function"
# this circumvents that
func _dumb_error_workaround(target):
	target.request_delete()

func delete_data_from_address(address:String):
	var cpn = editor.get_current_page_number()
	var address_page = DiisisEditorUtil.get_split_address(address)[0]
	var depth = DiisisEditorUtil.get_address_depth(address)
	var parts = DiisisEditorUtil.get_split_address(address)
	# if current page is address
	if cpn == address_page:
		var target = DiisisEditorUtil.get_node_at_address(address)
		if depth == DiisisEditorUtil.AddressDepth.LINE:
			_dumb_error_workaround(target)
			return
		elif depth == DiisisEditorUtil.AddressDepth.CHOICE_ITEM:
			_dumb_error_workaround(target)
			return
	
	# get from internal data
	if depth == DiisisEditorUtil.AddressDepth.PAGE:
		delete_page_data(parts[0])
	elif depth == DiisisEditorUtil.AddressDepth.LINE:
		var lines : Array = page_data.get(address_page).get("lines")
		lines.remove_at(parts[1])
		page_data[address_page]["lines"] = lines
	elif depth == DiisisEditorUtil.AddressDepth.CHOICE_ITEM:
		var lines : Array = page_data.get(address_page).get("lines")
		var line : Dictionary = lines[parts[1]]
		var choices : Array = line.get("content", {}).get("choices", [])
		choices.remove_at(parts[2])
		page_data[address_page]["lines"]["content"]["choices"] = choices

func get_custom_autoload_methods(autoload:String) -> Array:
	var methods := []
	var autoload_script := get_autoload_script(autoload)
	var script_methods = autoload_script.get_script_method_list()
	for method in script_methods:
		var method_name : String = method.get("name")
		if method_name.ends_with(".gd"):
			continue
		methods.append(method_name)
	
	var base = ClassDB.instantiate(autoload_script.get_class())
	var base_methods = base.get_script_method_list()
	for method in base_methods:
		methods.erase(method.get("name"))
	methods.sort()
	return methods
func get_custom_autoload_properties(autoload:String) -> Array:
	var methods := []
	var autoload_script := get_autoload_script(autoload)
	var script_methods = autoload_script.get_script_property_list()
	for method in script_methods:
		var method_name : String = method.get("name")
		if method_name.ends_with(".gd"):
			continue
		methods.append(method_name)
	
	var base = ClassDB.instantiate(autoload_script.get_class())
	var base_methods = base.get_script_property_list()
	for method in base_methods:
		methods.erase(method.get("name"))
	methods.sort()
	return methods

func get_all_custom_properties() -> Array:
	var result := get_custom_properties()
	var autoload_method_names := []
	for autoload_name in callable_autoloads:
		var methods := get_custom_autoload_methods(autoload_name)
		for method in methods:
			autoload_method_names.append(str(autoload_name, ".", method))
		
	result.append_array(autoload_method_names)
	return result

func get_all_instruction_names() -> Array:
	var result := get_instruction_handler_methods()
	var autoload_method_names := []
	for autoload_name in callable_autoloads:
		var methods := []
		var autoload_script := get_autoload_script(autoload_name)
		var script_methods = autoload_script.get_script_method_list()
		for method in script_methods:
			methods.append(method.get("name"))
		
		var base = ClassDB.instantiate(autoload_script.get_class())
		var base_methods = base.get_method_list()
		for method in base_methods:
			methods.erase(method.get("name"))
		methods.sort()
		
		for method in methods:
			autoload_method_names.append(str(autoload_name, ".", method))
		
	
	result.append_array(autoload_method_names)
	return result

func get_autoload_script(autoload:String) -> Script:
	var path : String = ProjectSettings.get_setting(str("autoload/", autoload)).trim_prefix("*")
	if path.begins_with("uid://"):
		path = ResourceUID.uid_to_path(path)
	var autoload_script : Script
	if path.ends_with(".gd"):
		autoload_script = load(path).instantiate()
		return autoload_script
	elif path.ends_with(".tscn"):
		var autoload_copy : Node = load(path).instantiate()
		autoload_script = autoload_copy.get_script()
		autoload_copy.queue_free()
		return autoload_script
	else:
		push_warning("Encountered fucked autoload at %s" % path)
		return null

func get_custom_method(instruction_name:String) -> Dictionary:
	if instruction_name.contains("."):
		var singleton_name := instruction_name.split(".")[0]
		var method_name := instruction_name.split(".")[1]
		for method in get_autoload_script(singleton_name).get_script_method_list():
			if method.get("name") == method_name:
				return method
	else:
		for script in get_list_of_evaluator_scripts():
			var script_methods = script.get_script_method_list()
			for method in script_methods:
				if method.get("name") == instruction_name:
					return method
	return {}

func get_custom_method_arg_type(method:String, arg:String) -> int:
	return get_custom_method_typesd(method).get(arg)

func get_instruction_arg_types(instruction_name: String) -> Array:
	var function : Dictionary = get_custom_method(instruction_name)
	var args := []
	for arg in function.get("args"):
		args.append(arg.get("type"))
	return args

func get_custom_method_args(instruction_name:String) -> Array:
	return get_custom_method(instruction_name).get("args", [])

func get_custom_method_arg_names(instruction_name) -> Array:
	var args := get_custom_method(instruction_name).get("args", {})
	var result := []
	for arg in args:
		result.append(arg.get("name"))
	return result

func get_custom_method_base_defaults(instruction_name: String) -> Array:
	return get_custom_method(instruction_name).get("default_args", [])

func get_custom_method_base_defaultsd(instruction_name: String) -> Dictionary:
	var defaults := get_custom_method_base_defaults(instruction_name)
	if defaults.is_empty():
		return {}
	var result := {}
	var args = get_custom_method_args(instruction_name)
	var i := (args.size() - defaults.size())
	while i < args.size():
		result[args[i].get("name")] = defaults[i - args.size()]
		i += 1
	return result

func _get_custom_method_full_defaults() -> Dictionary:
	var result := {}
	for method in get_all_instruction_names():
		result[method] = get_custom_method_defaults(method)
	return result

func set_custom_method_defaults(defaults:Dictionary):
	for method in defaults.keys():
		var args : Dictionary = defaults.get(method)
		custom_method_defaults.set(method, args.duplicate(true))

func get_custom_method_defaults(instruction_name: String) -> Dictionary:
	var base_defaults : Dictionary = get_custom_method_base_defaultsd(instruction_name)
	var defaults := {}
	var args : Array = get_custom_method_args(instruction_name)
	var i := 0
	for arg in base_defaults.keys():
		defaults[arg] = base_defaults.get(arg)
		i += 1
	var customs : Dictionary = custom_method_defaults.get(instruction_name, {})
	for arg in customs.keys():
		defaults[arg] = customs.get(arg)
	return defaults

func get_instruction_arg_count(instruction_name: String) -> int:
	return get_custom_method_arg_names(instruction_name).size()

func get_page_data(index:int, force_cached := false) -> Dictionary:
	if force_cached:
		return page_data.get(index)
	if editor.get_current_page_number() == index:
		return editor.get_current_page().serialize()
	if ResourceLoader.exists("user://changed%s.json" % index):
		page_data[index] = consume_from_user("changed%s" % index)
	return page_data.get(index)

func get_all_invalid_instructions() -> String:
	var warning := ""
	var page_index  := 0
	var malformed_instructions := []
	for page in page_data.values():
		var lines : Array = get_page_data(page.get("number")).get("lines", [])
		var line_index := 0
		for line in lines:
			if line.get("line_type") in [DIISIS.LineType.INSTRUCTION, DIISIS.LineType.TEXT]:
				var compliance : String = line.get("content").get("meta.validation_status")
				if compliance != "OK":
					malformed_instructions.append(str("[url=goto-",str(page_index, ".", line_index),"]", page_index, ".", line_index, "[/url]"))
			line_index += 1
		page_index += 1
	
	if not malformed_instructions.is_empty():
		warning += str("Error at: ", ", ".join(malformed_instructions))
	return warning


func get_all_invalid_address_pointers() -> String:
	var warning := ""
	var page_index  := 0
	var invalid_addresses := []
	for page in page_data.values():
		var next : String = str(int(page.get("next", -1)))
		if (not does_address_exist(next)) and (not page.get("terminate")):
			invalid_addresses.append(str("next ", next, " of page [url=goto-",str(page_index),"]", page_index, "[/url]"))
	
		var lines : Array = page.get("lines", [])
		if page.get("number") == editor.get_current_page_number():
			lines = editor.get_current_page().serialize().get("lines", [])
		var line_index := 0
		for line in lines:
			if line.get("line_type") != DIISIS.LineType.CHOICE:
				continue
			if not does_address_exist(str(page_index, ".", line_index)):
				continue
			var choices : Array = line.get("content").get("choices", [])
			var choice_index := 0
			for choice : Dictionary in choices:
				var choice_address := str(int(page_index), ".", int(line_index), ".", choice_index)
				if choice.get("do_jump_page", false):
					var address := str(int(choice.get("target_page")), ".", int(choice.get("target_line")))
					if not does_address_exist(address):
						invalid_addresses.append(str("jump ", address, " of choice [url=goto-",str(choice_address),"]", choice_address, "[/url]"))
				
				if choice.get("loopback", false):
					var address := str(int(choice.get("loopback_target_page")), ".", int(choice.get("loopback_target_line")))
					if not does_address_exist(address):
						invalid_addresses.append(str("loop ", address, " of choice [url=goto-",str(choice_address),"]", choice_address, "[/url]"))
				choice_index += 1
			line_index += 1
		page_index += 1
	
	if not invalid_addresses.is_empty():
		warning = str("Warning: invalid addresses at: ", ", ".join(invalid_addresses))
	return warning


func lines_referencing_fact(fact_name: String):
	var ref_pages := []
	var ref_pages_page_bound := []
	var ref_lines_declare := []
	var ref_lines_condition := []
	var ref_lines_choice_declare := []
	var ref_lines_choice_condition := []
	for page in page_data.values():
		
		
		var page_facts:Dictionary
		if page.get("facts", {}).has("fact_data_by_name"):
			page_facts = page.get("facts", {}).get("fact_data_by_name", {})
		else:
			page_facts = page.get("facts", {})
		
		
		for fact in page_facts.keys():
			if fact == fact_name:
				ref_pages.append(page.get("number"))
				ref_pages_page_bound.append(page.get("number"))
		
		for i in page.get("lines", []).size():
			var line = page.get("lines")[i]
			var line_facts:Dictionary = line.get("facts", {}).get("fact_data_by_name", {})
			
			
			for fact in line_facts.keys():
				if fact == fact_name:
					if not ref_pages.has(page.get("number")):
						ref_pages.append(page.get("number"))
					ref_lines_declare.append(str(page.get("number"), ".", i))
			
			var line_conditionals:Dictionary
			if line.get("conditionals", {}).get("facts", {}).has("fact_data_by_name"):
				line_conditionals = line.get("conditionals", {}).get("facts", {}).get("fact_data_by_name", {})
			else:
				line_conditionals = line.get("conditionals", {}).get("facts", {})
			
			for fact in line_conditionals:
				if fact == fact_name:
					if not ref_pages.has(page.get("number")):
						ref_pages.append(page.get("number"))
					ref_lines_condition.append(str(page.get("number"), ".", i))
			
			if line.get("line_type") == DIISIS.LineType.CHOICE:
				var options = line.get("content")
				var choice_index := 0
				for option in options.get("choices", {}):
					var option_conditionals:Dictionary
					if option.get("conditionals", {}).get("facts", {}).has("fact_data_by_name"):
						option_conditionals = option.get("conditionals", {}).get("facts", {}).get("fact_data_by_name", {})
					else:
						option_conditionals = option.get("conditionals", {}).get("facts", {})
					for fact in option_conditionals:
						if fact == fact_name:
							if not ref_pages.has(page.get("number")):
								ref_pages.append(page.get("number"))
							ref_lines_choice_condition.append(str(page.get("number"), ".", i, ".", choice_index))
					
					var option_facts:Dictionary
					if option.get("facts", {}).has("fact_data_by_name"):
						option_facts = option.get("facts", {}).get("fact_data_by_name", {})
					else:
						option_facts = option.get("facts", {})
					for fact in option_facts:
						if fact == fact_name:
							if not ref_pages.has(page.get("number")):
								ref_pages.append(page.get("number"))
							ref_lines_choice_declare.append(str(page.get("number"), ".", i, ".", choice_index))
					choice_index += 1
	
	var all_refs := {
		"ref_pages_fact": ref_pages,
		"ref_pages_page_bound": ref_pages_page_bound,
		"ref_lines_fact": ref_lines_declare,
		"ref_lines_condition": ref_lines_condition,
		"ref_choices_fact": ref_lines_choice_declare,
		"ref_choices_condition": ref_lines_choice_condition
	}
	
	return all_refs

func get_text_on_all_pages() -> String:
	var result := ""
	for i in page_data.keys():
		result += get_text_on_page(i)
	return result

func get_text_on_page(page_number:int) -> String:
	var result := ""
	var data := get_page_data(page_number)
	for line in data.get("lines", []):
		var line_type = line.get("line_type")
		var content = line.get("content")
		if line_type == DIISIS.LineType.CHOICE:
			for choice in content.get("choices"):
				result +=  Pages.get_text(choice.get("text_id_enabled", ""))
				result +=  Pages.get_text(choice.get("text_id_disabled", ""))
		elif line_type == DIISIS.LineType.TEXT:
			var text : String = Pages.get_text(content.get("text_id", ""))
			if use_dialog_syntax:
				var actor_tag_index := text.find("[]>")
				while actor_tag_index != -1:
					var tag_end = text.find(":", actor_tag_index)
					if tag_end == -1:
						break
					text = text.erase(actor_tag_index, tag_end - actor_tag_index)
					actor_tag_index = text.find("[]>")
			result += text
	return result

## Returns word count in x and character count in y
func get_count_on_page(page_number:int, include_skipped:=false) -> Vector2i:
	var character_count := 0
	var word_count := 0
	var data := get_page_data(page_number)
	if data.get("skip", false) and not include_skipped:
		return Vector2i.ZERO
	for line in data.get("lines", []):
		if line.get("skip", false) and not include_skipped:
			continue
		var line_type = line.get("line_type")
		var content = line.get("content")
		if line_type == DIISIS.LineType.CHOICE:
			for choice in content.get("choices"):
				character_count +=  Pages.get_text(choice.get("text_id_enabled", "")).length()
				character_count +=  Pages.get_text(choice.get("text_id_disabled", "")).length()
				word_count += Pages.get_text(choice.get("text_id_enabled", "")).count(" ") + 1
				word_count += Pages.get_text(choice.get("text_id_disabled", "")).count(" ") + 1
		elif line_type == DIISIS.LineType.TEXT:
			var text : String = Pages.get_text(content.get("text_id", ""))
			if use_dialog_syntax:
				var actor_tag_index := text.find("[]>")
				while actor_tag_index != -1:
					var tag_end = text.find(":", actor_tag_index)
					if tag_end == -1:
						break
					text = text.erase(actor_tag_index, tag_end - actor_tag_index)
					actor_tag_index = text.find("[]>")
			text = remove_tags(text)
			character_count += text.length()
			word_count += text.count(" ") + 1
	return Vector2(word_count, character_count)

## Returns word count in x and character count in y
func get_count_total(include_skipped:=false) -> Vector2i:
	var sum := Vector2.ZERO
	for i in page_data.keys():
		var result = get_count_on_page(i, include_skipped)
		sum.x += result.x
		sum.y += result.y
	
	return sum

func rename_fact(from:String, to:String):
	alter_fact(from, to)

func rename_stringkit_title(from:String, to:String):
	var dd_values = stringkits.get(from).duplicate(true)
	stringkits[to] = dd_values
	if from != to:
		stringkits.erase(from)
		stringkit_titles.insert(stringkit_titles.find(from), to)
		stringkit_titles.erase(from)
		if stringkit_dialog_arguments.has(from):
			var where = stringkit_dialog_arguments.find(from)
			stringkit_dialog_arguments.insert(where, to)
			stringkit_dialog_arguments.erase(from)
		if stringkit_title_for_dialog_syntax == from:
			stringkit_title_for_dialog_syntax = to
		if stringkit_title_for_skillchecks == from:
			stringkit_title_for_skillchecks = to
	
	# change in line data
	for page in page_data.values():
		var lines : Array = page.get("lines")
		for line : Dictionary in lines:
			if line.get("line_type") != DIISIS.LineType.TEXT:
				continue
			var text_id : String = line.get("content", {}).get("text_id")
			var content : String = Pages.get_text(text_id)
			content = content.replace(str("{", from, "|"), str("{", to, "|"))
			content = content.replace(str("[]>", from), str("[]>", to))
			Pages.save_text(text_id, content)

func set_stringkit_options(stringkit_title:String, options:Array, replace_in_text:=true, replace_speaker:=true):
	if replace_in_text:
		
		var old_options : Array = stringkits.get(stringkit_title, [])
		var is_speaker := stringkit_title == stringkit_title_for_dialog_syntax
		
		var map := {}
		var index := 0
		while index < min(old_options.size(), options.size()):
			map[old_options[index]] = options[index]
			index += 1
		if is_speaker:
			var new_ingestions := []
			var ingestions := ingestion_actor_declaration.split("\n")
			for ingestion in ingestions:
				var fixed := false
				for old_speaker in map.keys():
					if ingestion.ends_with(" %s" % old_speaker):
						new_ingestions.append(ingestion.replace(old_speaker, map.get(old_speaker)))
						fixed = true
				if not fixed:
					new_ingestions.append(ingestion)
			ingestion_actor_declaration = "\n".join(new_ingestions)
		
		
		for page in page_data.values():
			var lines : Array = page.get("lines")
			for line : Dictionary in lines:
				#if line.get("line_type") == DIISIS.LineType.INSTRUCTION:
					##print(line)
					#var instruction_name : String = line.get("content", {}).get("name")
					#var args_normal : Dictionary = custom_method_stringkit_limiters.get(instruction_name)
					#for arg in args_normal.keys():
						#if stringkit_title in (args_normal.get(arg) as Array):
							## TODO replace
							#pass
							#print("aaaa", get_custom_method_arg_names(instruction_name))
					### same for reverse
					#var args_reverse : Array = custom_method_stringkit_limiters.get(line.get("content", {}).get("reverse_name"))
					
				if line.get("line_type") != DIISIS.LineType.TEXT:
					continue
				
				var i := 0
				while i < min(old_options.size(), options.size()):
					var old_option:String=old_options[i]
					var new_option:String=options[i]
					if old_option == new_option:
						i += 1
						continue
					var old_arg := str(stringkit_title, "|", old_option)
					var new_arg := str(stringkit_title, "|", new_option)
					
					var text_id : String = line.get("content", {}).get("text_id")
					var content : String = Pages.get_text(text_id)
					content = content.replace(old_arg, new_arg)
					
					if is_speaker and replace_speaker:
						var old_speaker := str("[]>", old_option)
						var new_speaker := str("[]>", new_option)
						content = content.replace(old_speaker, new_speaker)
					Pages.save_text(text_id, content)
					
					i += 1
	
	# this has to be at the end so that we can compare to old values in the replace_in_text block
	stringkits[stringkit_title] = options

func is_new_stringkit_title_invalid(title:String, previous_title := "") -> bool:
	return (title in stringkit_titles and previous_title != title) or title.to_lower() in ["string", "bool", "float"] or title.is_empty()

func delete_stringkit(title:String, erase_from_text:=true):
	if erase_from_text and stringkit_dialog_arguments.has(title):
		var options : Array = stringkits.get(title, [])
		for page in page_data.values():
			var lines : Array = page.get("lines")
			for line : Dictionary in lines:
				if line.get("line_type") != DIISIS.LineType.TEXT:
					continue
				
				var text_id : String = line.get("content", {}).get("text_id")
				var content : String = Pages.get_text(text_id)
				var i := 0
				while i < options.size():
					var option:String=options[i]
					var option_str = str(title, "|", option)
					content = content.replace(option_str + ",", "")
					content = content.replace(option_str, "")
					i += 1
				content = content.replace("{}", "")
				Pages.save_text(text_id, content)
	
	stringkit_titles.erase(title)
	stringkit_dialog_arguments.erase(title)
	stringkits.erase(title)
	
	await get_tree().process_frame
	Pages.editor.refresh(false)

func register_fact(fact_name : String, value):
	if has_fact(fact_name):
		push_warning(str("Fact ", fact_name, " already exists with default value ", facts.get(fact_name), " and won't be registered again."))
		return
	facts[fact_name] = value

func alter_fact(from:String, to=null):
	for page in page_data.values():
		var page_facts:Dictionary
		page_facts = page.get("facts", {}).get("fact_data_by_name", {})
		for fact in page_facts.keys():
			if fact == from:
				if to is String:
					var fact_data = page_facts.get(fact)
					fact_data["fact_name"] = to
					page_facts[to] = fact_data
				page_facts.erase(from)
		
		for i in page.get("lines", []).size():
			var line = page.get("lines")[i]
			var line_facts:Dictionary
			line_facts = line.get("facts", {}).get("fact_data_by_name", {})
			for fact in line_facts.keys():
				if fact == from:
					if to is String:
						var fact_data = line_facts.get(fact)
						fact_data["fact_name"] = to
						line_facts[to] = fact_data
					line_facts.erase(from)
			
			var line_conditionals:Dictionary
			line_conditionals = line.get("conditionals", {}).get("facts", {}).get("fact_data_by_name", {})
			for fact in line_conditionals:
				if fact == from:
					if to is String:
						var fact_data = line_conditionals.get(fact)
						fact_data["fact_name"] = to
						line_conditionals[to] = fact_data
					line_conditionals.erase(from)
			if line.get("line_type") == DIISIS.LineType.TEXT:
				var text_id =  line.get("content").get("text_id")
				var text := get_text(text_id)
				text = text.replace(
					str("<fact:", from, ">"),
					str("<fact:", to, ">")
				)
				save_text(text_id, text)
			if line.get("line_type") == DIISIS.LineType.CHOICE:
				var options = line.get("content")
				var choice_index := 0
				for option in options.get("choices", {}):
					var option_conditionals:Dictionary
					option_conditionals = option.get("conditionals", {}).get("facts", {}).get("fact_data_by_name", {})
					for fact in option_conditionals:
						if fact == from:
							if to is String:
								var fact_data = option_conditionals.get(fact)
								fact_data["fact_name"] = to
								option_conditionals[to] = fact_data
							option_conditionals.erase(from)
					
					var option_facts:Dictionary
					option_facts = option.get("facts", {}).get("fact_data_by_name", {})
					for fact in option_facts:
						if fact == from:
							if to is String:
								var fact_data = option_facts.get(fact)
								fact_data["fact_name"] = to
								option_facts[to] = fact_data
							option_facts.erase(from)
					choice_index += 1
	
	if to is String:
		facts[to] = facts.get(from)
	facts.erase(from)
	editor.refresh(false)
	
func is_fact_new_and_not_empty(fact_name: String) -> bool:
	return not (has_fact(fact_name) or fact_name.is_empty())

func has_fact(fact_name:String) -> bool:
	return facts.keys().has(fact_name)

func does_address_exist(address:String) -> bool:
	if address.ends_with(".") or address.is_empty():
		return false
	var parts : Array[int] = DiisisEditorUtil.get_split_address(address)
	if parts.size() <= 0 or parts.size() > 3:
		return false
	
	if parts.size() == 1: # page
		return page_data.has(parts[0])
	elif parts.size() == 2: # line
		return page_data.get(parts[0], {}).get("lines", []).size() > parts[1]
	elif parts.size() == 3: # choice item
		if page_data.get(parts[0], {}).get("lines", []).size() <= parts[1]:
			return false
		var line = page_data.get(parts[0], {}).get("lines", [])[parts[1]]
		if line.get("line_type") != DIISIS.LineType.CHOICE:
			return false
		return line.get("content", {}).get("choices", []).size() > parts[2]
	
	return false


func delete_fact(fact:String):
	alter_fact(fact)


var _invalid_scripts := []
func get_list_of_evaluator_scripts() -> Array[Script]:
	var result : Array[Script] = []
	for evaluator : String in evaluator_paths:
		if evaluator.ends_with(".gd"):
			if not ResourceLoader.exists(evaluator):
				# only error every 15 seconds to not
				# clog up the console
				if not _invalid_scripts.has(evaluator):
					push_warning(str("Couldn't find ", evaluator, ". Please check path in Setup > Functions & Variables > Paths. Perhaps it has been renamed or deleted?"))
					_invalid_scripts.append(evaluator)
					var t := get_tree().create_timer(15)
					t.timeout.connect(_invalid_scripts.erase.bind(evaluator))
				continue
			var n = load(evaluator)
			result.append(n)
		else:
			push_warning(str("Couldn't resolve", evaluator, "because it doesn't end with .gd"))
			continue
	return result


func get_instruction_handler_methods() -> Array:
	var methods := []
	for script : Script in get_list_of_evaluator_scripts():
		var script_methods = script.get_script_method_list()
		for method in script_methods:
			methods.append(method.get("name"))
	
	methods = add_usable_line_reader_parts(false, methods)
	methods.sort()
	return methods


func get_custom_properties() -> Array:
	var methods := []
	for script : Script in get_list_of_evaluator_scripts():
		var script_methods = script.get_script_property_list()
		for method in script_methods:
			if not methods.has(method.get("name")):
				methods.append(method.get("name"))
	
	methods = add_usable_line_reader_parts(true, methods)
	for method : String in methods:
		if method.ends_with(".gd") or method.ends_with(".tscn"):
			methods.erase(method)
	
	return methods


## calls get_property_list if [member properties] else get_method_list
func add_usable_line_reader_parts(properties:bool, custom_array:Array) -> Array:
	var base := LineReader.new()
	var lr_things := base.get_property_list() if properties else base.get_method_list()
	var lr_methods := []
	for thing in lr_things:
		lr_methods.append(thing.get("name"))
	var base_node = Node.new()
	var node_methods := []
	var node_things := base_node.get_property_list() if properties else base_node.get_method_list()
	for thing in node_things:
		node_methods.append(thing.get("name"))
	
	var result := []
	var size := custom_array.size()
	var i := 0
	while i < size:
		var method = custom_array[i]
		if (
			method.begins_with("_") or
			method.begins_with("@") or
			method.contains(" ") or
			method != method.to_lower() or
			method.ends_with(".gd") or
			method.ends_with(".tscn") or
			method in node_methods
			):
			custom_array.remove_at(i)
			size -= 1
			continue
		result.append(method)
		i += 1
	
	base.queue_free()
	base_node.queue_free()
	return custom_array


func search_string(substr:String, case_insensitive:=false, include_tags:=false) -> Dictionary:
	var found_facts := {}
	for fact : String in facts:
		if (case_insensitive and fact.findn(substr) != -1) or (not case_insensitive and fact.find(substr) != -1):
			found_facts[fact] = fact
	var found_choices := {}
	var found_text := {}
	var found_instructions := {}
	var page_index := 0
	for page in page_data.values():
		var line_index := 0
		for line in page.get("lines"):
			if line.get("line_type") == DIISIS.LineType.CHOICE:
				var choice_index := 0
				for choice in line.get("content", {}).get("choices", []):
					var text_enabled : String = Pages.get_text(choice.get("text_id_enabled"))
					var text_disabled : String = Pages.get_text(choice.get("text_id_disabled"))
					if (case_insensitive and text_enabled.findn(substr) != -1) or (not case_insensitive and text_enabled.find(substr) != -1):
						found_choices[str(page_index, ".", line_index, ".", choice_index, " - enabled")] = text_enabled
					if (case_insensitive and text_disabled.findn(substr) != -1) or (not case_insensitive and text_disabled.find(substr) != -1):
						found_choices[str(page_index, ".", line_index, ".", choice_index, " - disabled")] = text_disabled
					choice_index += 1
			elif line.get("line_type") == DIISIS.LineType.TEXT:
				var text : String = Pages.get_text(line.get("content", {}).get("text_id", ""))
				if not include_tags:
					text = remove_tags(text)
				
				if (case_insensitive and text.findn(substr) != -1) or (not case_insensitive and text.find(substr) != -1):
					found_text[str(page_index, ".", line_index)] = text
			elif line.get("line_type") == DIISIS.LineType.INSTRUCTION:
				var text : String = line.get("content", {}).get("meta.text", "")
				var reverse_text : String = line.get("content", {}).get("meta.reverse_text", "")
				if (case_insensitive and text.findn(substr) != -1) or (not case_insensitive and text.find(substr) != -1):
					found_instructions[str(page_index, ".", line_index, " - default")] = text
				if (case_insensitive and reverse_text.findn(substr) != -1) or (not case_insensitive and reverse_text.find(substr) != -1):
					found_instructions[str(page_index, ".", line_index, " - reverse")] = reverse_text
			line_index += 1
		page_index += 1
	
	var result := {
		"facts":found_facts,
		"text":found_text,
		"choices":found_choices,
		"instructions":found_instructions,
	}
	return result


func get_cascading_trail(start_page:int) -> Array:
	var trail := []
	
	var terminate := false
	var current_page := start_page
	
	while not terminate:
		trail.append(current_page)
		terminate = get_page_data(current_page).get("terminate", false)
		current_page = get_page_data(current_page).get("next")
	
	return trail

func stringify_page(page_index:int, modifiers := {}) -> String:
	var data := get_page_data(page_index)
	
	var syntax_detail : int = modifiers.get("syntax_detail", 0)
	var line_types_to_include : Array = modifiers.get("line_types_to_include",[0,1,2,3])
	var include_skipped : bool = modifiers.get("include_skipped", false)
	
	if data.get("skip", false) and not include_skipped:
		return "\n"
	
	var include_ids := syntax_detail == 0
	var exclude_args := syntax_detail == 2
	var include_file_outline := syntax_detail != 2
	var result := ""
	if include_file_outline:
		result += "PAGE %s" % page_index
	if include_ids:
		result += " ID:%s" % data.get("id")
	
	var line_index := 0
	for line : Dictionary in data.get("lines", []):
		var line_type : int = line.get("line_type")
		if not line_type in line_types_to_include:
			line_index += 1
			continue
		if line.get("skip") and not include_skipped:
			line_index += 1
			continue
		result += "\n"
		var line_type_letter : String
		match line_type:
			DIISIS.LineType.TEXT:
				line_type_letter = "t"
			DIISIS.LineType.INSTRUCTION:
				line_type_letter = "i"
			DIISIS.LineType.CHOICE:
				line_type_letter = "c"
			DIISIS.LineType.FOLDER:
				line_type_letter = "f"
		if include_file_outline:
			result += "\nLINE %s %s" % [line_type_letter ,str(page_index, ".", line_index)]
		if include_ids:
			result += " ID:%s" % line.get("id")
		result += "\n"
		var content : Dictionary = line.get("content")
		match line_type:
			DIISIS.LineType.TEXT:
				var text : String = get_text(content.get("text_id"))
				text = text.replace("[]>", "")
				
				if exclude_args:
					var has_args := text.contains("{") and text.contains("}:")
					while has_args:
						var next_arg_end := text.find("}:")
						var next_arg_begin := text.rfind("{", next_arg_end)
						if next_arg_begin != -1 and next_arg_end != -1:
							text = text.erase(next_arg_begin, next_arg_end - next_arg_begin + 1)
						
						has_args = text.contains("{") and text.contains("}:")
				
				result += text
			DIISIS.LineType.INSTRUCTION:
				result += content.get("meta.text")
				var reverse_text : String = content.get("meta.reverse_text")
				var has_reverse : bool = content.get("meta.has_reverse", false)
				if not reverse_text.is_empty():
					var prefix := "\n"
					if has_reverse:
						prefix += "<"
					else:
						prefix += "x<"
					result += prefix + content.get("meta.reverse_text")
			DIISIS.LineType.CHOICE:
				var choices : Array = content.get("choices")
				var first_choice := true # just for visual \n placement
				for choice : Dictionary in choices:
					if not first_choice:
						result += "\n"
					first_choice = false
					
					var enabled_text : String = Pages.get_text(choice.get("text_id_enabled", ""))
					var disabled_text : String = Pages.get_text(choice.get("text_id_disabled", ""))
					if not enabled_text.is_empty():
						result += ">" + enabled_text
					if not disabled_text.is_empty():
						result += "<" + disabled_text
					
					if include_ids:
						result += "ID:"+choice.get("id")
			DIISIS.LineType.FOLDER:
				if not include_file_outline:
					line_index += 1
					continue
				result += str(content.get("range", 0))
		line_index += 1
	result += "\n"
	if include_file_outline:
		result += "\n\n"
	return result

## function used by Text2Diisis
func update_line_content(new_content_by_line_id:Dictionary):
	var ids_to_update := new_content_by_line_id.keys()
	var unused_ids := ids_to_update.duplicate(true)
	for page_index in get_page_count():
		var data = get_page_data(page_index, true)
		
		for line : Dictionary in data.get("lines", []):
			var line_id : String = line.get("id")
			if line_id in ids_to_update:
				unused_ids.erase(line_id)
				var line_type : DIISISGlobal.LineType = line.get("line_type")
				var new_content : Dictionary = new_content_by_line_id.get(line_id)
				var line_content : Dictionary = line.get("content")
				match line_type:
					DIISISGlobal.LineType.TEXT:
						var new_text : String = new_content.get("text")
						var text_id : String = line_content.get("text_id")
						save_text(text_id, new_text)
					DIISISGlobal.LineType.CHOICE:
						var choice_texts : Array = new_content.get("choice_texts")
						var existing_choices : Array = line_content.get("choices", [])
						var choice_index := 0
						
						var choice_item_data_by_choice_id := {}
						var id_order := []
						for choice : Dictionary in choice_texts:
							var id : String = choice.get("id", get_new_id())
							choice_item_data_by_choice_id[id] = choice
							id_order.append(id)
						
						# first go over all existing choices and update from there
						for choice : Dictionary in existing_choices:
							var id : String = choice.get("id", "")
							if choice_item_data_by_choice_id.has(id):
								var text_id_enabled : String = choice.get("text_id_enabled")
								var text_id_disabled : String = choice.get("text_id_disabled")
								
								var new_data : Dictionary = choice_item_data_by_choice_id.get(id)
								if new_data.has("enabled"):
									text_hacks_by_id[text_id_enabled] = new_data.get("enabled")
								if new_data.has("disabled"):
									text_hacks_by_id[text_id_disabled] = new_data.get("disabled")
								choice_item_data_by_choice_id.erase(id)
						# all remaining bits of choice data that haven't been used up in existing choices
						for key : String in choice_item_data_by_choice_id.keys():
							var unused_data : Dictionary = choice_item_data_by_choice_id.get(key)
							var new_choice_id := key
							
							var new_choice := {}
							new_choice["id"] = key
							if unused_data.has("enabled"):
								var new_enabled_text_id := get_new_id()
								new_choice["text_id_enabled"] = new_enabled_text_id
								save_text(new_enabled_text_id, unused_data.get("enabled"))
							if unused_data.has("disabled"):
								var new_disabled_text_id := get_new_id()
								new_choice["text_id_disabled"] = new_disabled_text_id
								save_text(new_disabled_text_id, unused_data.get("disabled"))
							
							existing_choices.append(new_choice)
						line["content"]["choice_order"] = id_order.duplicate(true)
						existing_choices = sort_choices(id_order, existing_choices)
						line["content"]["choices"] = existing_choices
					DIISISGlobal.LineType.INSTRUCTION:
						line["content"]["meta.text"] = new_content.get("meta.text")
						line["content"]["meta.has_reverse"] = new_content.get("meta.has_reverse", line.get("content").get("meta.has_reverse"))
						line["content"]["meta.reverse_text"] = new_content.get("meta.reverse_text", line.get("content").get("meta.reverse_text"))
					DIISISGlobal.LineType.FOLDER:
						line["content"]["range"] = new_content.get("range")
		
		page_data[page_index] = data
	
	await get_tree().process_frame
	editor.hide_window_by_string("TextImportWindow")
	editor.refresh(false)
	editor.set_opening_cover_visible(false)
	
	await get_tree().process_frame
	
	editor.step_through_pages()
	
	if not unused_ids.is_empty():
		var message := "Importing has unused ids: (Click on an ID to copy it)\n"
		for id : String in unused_ids:
			message += "[url=copy-%s]%s[/url]\n" % [id, id]
		message += "\nImport mode \"Update\" is intended to be used to update existing lines only. To add new ones from text, use import mode \"Override\"."
		editor.notify(
			message,
			max(unused_ids.size() * 7, 20)
		)

func sort_choices(id_order:Array, choices:Array) -> Array:
	var result := []
	result.resize(choices.size())
	
	for choice : Dictionary in choices:
		var target_index := id_order.find(choice.get("id"))
		result[target_index] = choice
	
	return result

func remove_tags(t:String) -> String:
	var text := t
	var pairs = ["<>", "[]"]
	for pair in pairs:
		var scan_index := 0
		while scan_index < text.length():
			if text[scan_index] == pair[0]:
				if text.find(pair[1]) < scan_index:
					scan_index += 1
					continue
				var local_scan_index := scan_index
				var control_to_replace := ""
				while text[local_scan_index] != pair[1]:
					if text[local_scan_index] == "\n":
						break
					control_to_replace += text[local_scan_index]
					local_scan_index += 1
				control_to_replace += pair[1]
				
				if text.length() >= scan_index + 3:
					var tag_end := scan_index
					if (
						text[scan_index + 1] == "i" and
						text[scan_index + 2] == "m" and
						text[scan_index + 3] == "g"):
							tag_end = text.find("[/img]") + 4
							control_to_replace = text.substr(scan_index, tag_end - scan_index+1)
				text = text.erase(scan_index, control_to_replace.length())
			scan_index += 1
	return text


## Only useful for linear games.
func get_regions(deliniation := region_delination) -> Dictionary:
	var trail := get_cascading_trail(0)
	
	var result := {}
	
	var last_page_index : int = trail.front()
	var last_line_index : int = 0
	var region_start_page_index : int = trail.front()
	var region_start_line_index : int = 0
	
	var region_name : String = ""
	var region_text : String = ""
	
	var last_region : String
	
	var actors_this_region := []
	
	var i := 0
	
	while i < trail.size():
		var page_index = trail[i]
		for line_index in get_line_count(page_index):
			if deliniation == RegionDeliniation.INSTRUCTIONS:
				if get_line_type(page_index, line_index) == DIISIS.LineType.INSTRUCTION:
					var line := get_line_data(page_index, line_index)
					var instruction_name : String = line.get("content").get("name")
					var instruction_text : String = line.get("content").get("meta.text")
					if instruction_name == region_delinator_instruction:
						result["%s.%s" % [region_start_page_index, region_start_line_index]] = {
							"actors" : actors_this_region.duplicate(),
							"text" : region_text,
							"region_name" : region_name,
							"region_end" : "%s.%s" % [page_index, line_index],
						}
						region_name = instruction_name
						region_text = instruction_text
						region_start_line_index = line_index
						region_start_page_index = page_index
						actors_this_region.clear()
					
			var actors_here := get_actors_at_line(page_index, line_index)
			for actor in actors_here:
				if not actors_this_region.has(actor):
					actors_this_region.append(actor)
			last_line_index = line_index
		last_page_index = page_index
		if deliniation == RegionDeliniation.PAGES:
			# put into region
			var end : String
			if i < trail.size() - 1:
				end = "%s.%s" % [trail[i + 1], 0]
			else:
				end = "%s.%s" % [page_index, get_line_count(page_index)]
			result["%s.%s" % [page_index, 0]] = {
							"actors" : actors_this_region.duplicate(),
							"region_end" : end,
						}
			region_start_page_index = page_index
			region_start_line_index = 0
			actors_this_region.clear()
		i += 1
	
	if deliniation == RegionDeliniation.INSTRUCTIONS:
		result["%s.%s" % [region_start_page_index, region_start_line_index]] = {
			"actors" : actors_this_region.duplicate(),
			"text" : region_text,
			"region_name" : region_name,
			"region_end" : "%s.%s" % [region_start_page_index, get_line_count(region_start_page_index)],
		}
	
	return result
	

func get_actors_at_line(page_index : int, line_index : int) -> Array:
	var line := get_line_data(page_index, line_index)
	
	if line.get("line_type") != DIISIS.LineType.TEXT:
		return []
		
	var result := []
	var text = get_text(line.get("content").get("text_id"))

	for speaker : String in get_speakers():
		if text.contains("[]>%s" % speaker):
			if not result.has(speaker):
				result.append(speaker)
	
	return result


func update_all_compliances():
	# check modified because updating all compliances makes diisis stutter a bit
	var modified := false
	for path in evaluator_paths:
		var modified_time = FileAccess.get_modified_time(path)
		if not evaluator_modified_times.has(path):
			evaluator_modified_times[path] = modified_time
			modified = true
			break
		else:
			if evaluator_modified_times.get(path) != modified_time:
				evaluator_modified_times[path] = modified_time
				modified = true
				break
	if not modified:
		for autoload in callable_autoloads:
			var path : String = ProjectSettings.get_setting(str("autoload/", autoload)).trim_prefix("*")
			var modified_time = FileAccess.get_modified_time(path)
			if not evaluator_modified_times.has(path):
				evaluator_modified_times[path] = modified_time
				modified = true
				break
			else:
				if evaluator_modified_times.get(path) != modified_time:
					evaluator_modified_times[path] = modified_time
					modified = true
					break
	
	if not modified:
		return
	
	for method in get_all_instruction_names():
		update_compliances(method)
	if is_instance_valid(editor):
		editor.update_error_text_box()

func update_compliances(instruction_name:String):
	for page in page_data.values():
		var lines : Array = page.get("lines", [])
		for line in lines:
			var content : Dictionary = line.get("content", {})
			if line.get("line_type") == DIISIS.LineType.INSTRUCTION:
				if content.get("name", "") == instruction_name:
					var text : String = content.get("meta.text", "")
					var text_reverse : String = content.get("meta.reverse_text", "")
					var status = get_method_validity(text)
					if status != "OK":
						line["content"]["meta.validation_status"] = status
						continue
					status = get_method_validity(text_reverse)
					if status != "OK" and content.get("meta.has_reverse"):
						line["content"]["meta.validation_status"] = status
						continue
					line["content"]["meta.validation_status"] = "OK"
			elif line.get("line_type") == DIISIS.LineType.TEXT:
				var functions : Array = content.get("meta.function_calls", [])
				var compliance : String = "OK"
				for function in functions:
					var validity = get_method_validity(function)
					if validity != "OK":
						compliance = validity
						break
				line["content"]["meta.validation_status"] = compliance

func get_custom_method_types(instruction_name:String) -> Array:
	var result := []
	for arg in get_custom_method_args(instruction_name):
		result.append(arg.get("type"))
	return result
func get_custom_method_typesd(instruction_name:String) -> Dictionary:
	var result := {}
	for arg in get_custom_method_args(instruction_name):
		result[arg.get("name")] = arg.get("type")
	
	return result
func get_custom_method_base_default(instruction_name:String, arg_name:String):
	return get_custom_method_base_defaultsd(instruction_name).get(arg_name)
func get_default_arg_value(instruction_name:String, arg_name:String):
	return get_custom_method_defaults(instruction_name).get(arg_name)

func does_instruction_name_exist(instruction_name:String):
	return get_all_instruction_names().has(instruction_name)

func get_autoload_names() -> Array:
	var autoload_names := []
	for property in ProjectSettings.get_property_list():
		var prop_name :String = property.get("name")
		if prop_name.begins_with("autoload/"):
			autoload_names.append(prop_name.trim_prefix("autoload/"))
	autoload_names.sort()
	return autoload_names

func get_method_validity(instruction:String) -> String:
	if instruction.is_empty():
		return "Function is empty."
	if not instruction.ends_with(")"):
		return "Function should end with \")\""
	var entered_name = instruction.split("(")[0]
	if not does_instruction_name_exist(entered_name):
		var autoload_warning := ""
		if entered_name.contains("."):
			var autoload_name := entered_name.split(".")[0]
			if not Pages.callable_autoloads.has(autoload_name):
				if autoload_name in get_autoload_names():
					return str("Autoload ", autoload_name, " is not set for function calls")
				else:
					return str("Autoload ", autoload_name, " does not exist")
		return str("Function ", entered_name, " does not exist", autoload_warning)
	
	var method_args := get_custom_method_args(entered_name)
	var arg_count : int = method_args.size()
	if arg_count == 0:
		if not instruction.ends_with("()"):
			return "Function doesn't expect arguments"
	var entered_arg_count := instruction.count(",") + 1
	if instruction.ends_with("()"):
		entered_arg_count = 0
	if entered_arg_count > arg_count:
		return str(entered_name, " expects ", arg_count, " arguments but is called with ", entered_arg_count)
	elif entered_arg_count < arg_count:
		# check if all omitted args are covered by defaults
		var entered_arg_names := []
		for i in entered_arg_count:
			entered_arg_names.append(method_args[i].get("name"))
		var all_arg_names := get_custom_method_arg_names(entered_name)
		for arg_name in entered_arg_names:
			all_arg_names.erase(arg_name)
		var defaults = get_custom_method_defaults(entered_name)
		
		for arg_name in all_arg_names: #is now only not submitted args
			if not arg_name in defaults.keys():
				return str(entered_name, " expects ", arg_count, " arguments but is called with ", entered_arg_count)
		
	# for every arg, if it's float, it can't have non float chars, if bool, it has to be "true" or "false"
	var args_string = instruction.trim_prefix(entered_name)
	args_string = args_string.trim_prefix("(")
	args_string = args_string.trim_suffix(")")
	var args := args_string.split(",")
	var template_arg_names : Array = get_custom_method_arg_names(entered_name)
	var template_types : Array = get_custom_method_types(entered_name)
	
	var i := 0
	while i < template_types.size() and not template_types.is_empty() and i < args.size():
		var arg_string : String = args[i]
		while arg_string.begins_with(" "):
			arg_string = arg_string.trim_prefix(" ")
		while arg_string.ends_with(" "):
			arg_string = arg_string.trim_suffix(" ")
		var arg_value : String = arg_string.split(":")[0]
		if arg_value.is_empty() and get_custom_method_base_default(entered_name, template_arg_names[i]) == null:
			return str("Argument ", i+1, " is empty")
		if arg_value == "*" and get_default_arg_value(entered_name, template_arg_names[i]) == null:
			return str("Argument ", i+1, " is declared as default but argument ", template_arg_names[i], " has no default value.")
		
		var type_compliance : String = get_type_compliance(entered_name, template_arg_names[i], arg_value, template_types[i], i)
		if not type_compliance.is_empty():
			return type_compliance
		i += 1
	
	return "OK"

func get_type_compliance(method:String, arg:String, value:String, type:int, arg_index:int) -> String:
	if value.is_empty() and get_custom_method_base_defaultsd(method).get(arg) != null:
		return ""
	var default_notice := ""
	if value == "*":
		value = str(get_custom_method_defaults(method).get(arg))
		default_notice = "\n(Derived from default)"
	if type == TYPE_BOOL:
		if value != "true" and value != "false":
			return str("Bool argument ", arg_index + 1, " is neither \"true\" nor \"false\"")
	if type == TYPE_FLOAT:
		for char in value:
			if not char in ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", ".", "-"]:
				return str("Float argument ", arg_index + 1, " contains non-float character.\n(Valid characters are 0 - 9 and . and -)")
	if type == TYPE_INT:
		for char in value:
			if not char in ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]:
				return str("Int argument ", arg_index + 1, " contains non-int character.\n(Valid characters are 0 - 9)")
	
	var selected_limiters : Array = custom_method_stringkit_limiters.get(method, {}).get(arg, [])
	if selected_limiters.size() > 0:
		# build list of all options
		var valid_strings := []
		for dd_name in selected_limiters:
			valid_strings.append_array(stringkits.get(dd_name))
		
		if not value in valid_strings:
			return str("Stringkit argument \"", value, "\" (", arg_index + 1, ") is not an option for ", ", ".join(selected_limiters), ".", default_notice, "\nValid strings are: ", ", ".join(valid_strings))
	return ""


func are_all_of_these_stringkit_titles(names:Array) -> bool:
	var result := true
	for dd_name in names:
		if not dd_name in stringkit_titles:
			result = false
			break
	return result


func capitalize_sentence_beginnings(text:String) -> String:
	var c12n_prefixes := [
		".", ":", ";", "?", "!", "~", "\n"
	]
	
	var letter_indices_after_elipses := {}
	var elipse_position := text.find("...")
	var elipse_length := 3
	while elipse_position != -1:
		if elipse_position < text.length() - elipse_length:
			if text[elipse_position + elipse_length + 1] in ALLOWED_INSTRUCTION_NAME_CHARACTERS:
				letter_indices_after_elipses[elipse_position + elipse_length + 1] = text[elipse_position + elipse_length + 1]
				elipse_position = text.find("...", elipse_position + elipse_length + 1)
				continue
			elif text[elipse_position + 1] == " " and elipse_position < text.length() - 1:
				if text[elipse_position + 2] in ALLOWED_INSTRUCTION_NAME_CHARACTERS:
					letter_indices_after_elipses[elipse_position + elipse_length + 2] = text[elipse_position + elipse_length + 2]
					elipse_position = text.find("...", elipse_position + elipse_length + 1)
					continue
		
		elipse_position = text.find("...", elipse_position + elipse_length + 1)

	var tags_in_text := []
	var scan_index := 0
	while scan_index < text.length():
		if text[scan_index] == "<":
			var tag_end = text.find(">", scan_index)
			if tag_end == -1:
				scan_index += 1
				continue
			var tag = text.substr(scan_index, tag_end - scan_index + 1)
			tags_in_text.append(tag)
		elif text[scan_index] == "{":
			var tag_end = text.find("}", scan_index)
			if tag_end == -1:
				scan_index += 1
				continue
			var tag = text.substr(scan_index, tag_end - scan_index + 1)
			tags_in_text.append(tag)
		elif text[scan_index] == "[":
			if text[scan_index-1] == "\\[":
				scan_index += 1
				continue
			var tag_end = text.find("]", scan_index)
			if tag_end == -1:
				scan_index += 1
				continue
			var tag = text.substr(scan_index, tag_end - scan_index + 1)
			
			if text.length() >= scan_index + 3:
				if (
					text[scan_index + 1] == "i" and
					text[scan_index + 2] == "m" and
					text[scan_index + 3] == "g"):
						var end_pos := text.find("[/img]", scan_index)
						if end_pos != -1:
							tag_end = end_pos + 5
							tag = text.substr(scan_index, tag_end - scan_index+1)
				elif (
					text[scan_index + 1] == "u" and
					text[scan_index + 2] == "r" and
					text[scan_index + 3] == "l"):
						var end_pos := text.find("[/url]", scan_index)
						if end_pos != -1:
							tag_end = end_pos + 5
							tag = text.substr(scan_index, tag_end - scan_index+1)
			tags_in_text.append(tag)
		scan_index += 1
	for letter : String in LETTERS:
		text = text.replace(str("<lc>", letter), str("<lc>", letter.capitalize()))
		text = text.replace(str("<lc> ", letter), str("<lc> ", letter.capitalize()))
		for prefix in c12n_prefixes:
			if prefix != "-":
				text = text.replace(str(prefix, letter), str(prefix, letter.capitalize()))
				text = text.replace(str(prefix, "<ap>", letter), str(prefix, "<ap>", letter.capitalize()))
				text = text.replace(str(prefix, "<mp>", letter), str(prefix, "<mp>", letter.capitalize()))
				text = text.replace(str(prefix, "<lc>", letter), str(prefix, "<lc>", letter.capitalize()))
			text = text.replace(str(prefix, " ", letter), str(prefix, " ", letter.capitalize()))
			text = text.replace(str(prefix, " <ap>", letter), str(prefix, " <ap>", letter.capitalize()))
			text = text.replace(str(prefix, " <mp>", letter), str(prefix, " <mp>", letter.capitalize()))
			text = text.replace(str(prefix, " <lc>", letter), str(prefix, " <lc>", letter.capitalize()))
	
	# this isn't really that good but oh well nya
	for file_ending in ["json", "svg", "png", "jpg", "txt", "tres", "res", "tscn", "scn", "dtf", "html", "webp", "ogg", "wav", "mp3", "mp4", "mov"]:
		text = text.replacen(".%s" % file_ending, ".%s" % file_ending)
	for tag in tags_in_text:
		text = text.replacen(tag, tag)
	
	if capitalization_rule_after_elipse != ElipseC12NMode.REMAIN: # small optimization because this will mean we don't have to do anything with the elipses
		for index in letter_indices_after_elipses.keys():
			var letter : String = letter_indices_after_elipses.get(index)
			
			if capitalization_rule_after_elipse == ElipseC12NMode.LOWER:
				letter = letter.to_lower()
			elif capitalization_rule_after_elipse == ElipseC12NMode.UPPER:
				letter = letter.to_upper()
			
			text[index] = letter
	
	text = text.replace(" i ", " I ")
	
	if not text.is_empty(): # useful for when not using dialogue syntax
		text[0] = text[0].capitalize()
	
	return text

func neaten_whitespace(text:String) -> String:
	for letter : String in LETTERS:
		text = text.replace(str(":", letter), str(": ", letter))
		text = text.replace(str(":", letter.to_upper()), str(": ", letter.to_upper()))
	text = text.replace("<", " <")
	text = text.replace("[", " [")
	text = text.replace(" []>", "[]>")
	
	var contains_dead_whitespace := text.contains("  ")
	while contains_dead_whitespace:
		var doublespace_index = text.find("  ")
		text = text.erase(doublespace_index)
		contains_dead_whitespace = text.contains("  ")
	
	contains_dead_whitespace = text.contains("> ")
	while contains_dead_whitespace:
		var doublespace_index = text.find("> ")
		text = text.erase(doublespace_index + 1)
		contains_dead_whitespace = text.contains("> ")
	
	contains_dead_whitespace = text.contains("] ")
	while contains_dead_whitespace:
		var doublespace_index = text.find("] ")
		text = text.erase(doublespace_index + 1)
		contains_dead_whitespace = text.contains("] ")
	
	var closing_bb_lead_space_position := text.find(" [/")
	while closing_bb_lead_space_position != -1:
		var end_bracket_position = text.find("]", closing_bb_lead_space_position)
		if end_bracket_position == -1:
			break
		text = text.insert(end_bracket_position + 1, " ")
		text = text.erase(closing_bb_lead_space_position)
		closing_bb_lead_space_position = text.find(" [/")
	
	for sequence in DIISIS.CONTROL_SEQUENCES:
		var full_sequence := str("<", sequence, ": ")
		var sequence_pos := text.find(full_sequence)
		while sequence_pos != -1:
			text = text.erase(sequence_pos + full_sequence.length() - 1)
			sequence_pos = text.find(full_sequence, sequence_pos)
	
	for space_trailer in ["name", "fact", "clname", "func", "var"]:
		if not text.contains("<%s:" % space_trailer):
			continue
		var scan_index := 0
		var text_length := text.length()
		while scan_index < text_length:
			if text.find("<%s:" % space_trailer, scan_index) == scan_index:
				var tag_end := text.find(">", scan_index)
				if tag_end < text.length() - 1:
					if not text[tag_end + 1] in [" ", "\n"]:
						text = text.insert(tag_end + 1, " ")
						text_length += 1
						scan_index += 1
			scan_index += 1
			
	
	text = text.replace("] .", "].")
	text = text.replace("> .", ">.")
	text = text.replace(": //", "://")
	text = text.replace(":...", ": ...")
	
	return text


func fix_punctuation(text:String) -> String:
	if text.is_empty():
		return text
	var lines = text.split("\n")
	var result := []
	var punctuation_marks := PUNCTUATION_MARKS.duplicate(true)
	for line : String in lines:
		if not append_periods:
			result.append(line)
			continue
		
		var ends_with_space := line.ends_with(" ")
		while ends_with_space:
			line = line.erase(line.length() - 1)
			ends_with_space = line.ends_with(" ")
		var has_punctuation := false
		
		for i in 10:
			punctuation_marks.append(str(i))
		
		if line.ends_with("]"):
			var opening_index = line.rfind("[")
			if opening_index > 0:
				if not line[opening_index - 1] in punctuation_marks:
					line = line.insert(opening_index, ".")
		
		for mark in punctuation_marks:
			if line.ends_with(mark):
				has_punctuation = true
		
		if has_punctuation:
			result.append(line)
		else:
			result.append(line + ".")
	
	var apostrophe_pairs := [
		["aint", "ain't"],
		["arent", "aren't"],
		["cant", "can't"],
		["couldnt", "couldn’t"],
		["couldve", "could've"],
		["didnt", "didn't"],
		["dont", "don't"],
		["hadnt", "hadn't"],
		["hasnt", "hasn't"],
		["havent", "haven't"],
		["hed", "he'd"],
		["hes", "he's"],
		["ive", "I've"],
		["im", "I'm"],
		["isnt", "isn't"],
		["itd", "it'd"],
		["itll", "it'll"],
		["mightnt", "mightn't"],
		["mustnt", "mustn't"],
		["shant", "shan't"],
		["shes", "she's"],
		["shouldnt", "shouldn't"],
		["thats", "that's"],
		["theres", "there's"],
		["theyd", "they'd"],
		["theyll", "they'll"],
		["theyre", "they're"],
		["theyve", "they've"],
		["weve", "we've"],
		["werent", "weren't"],
		["whatll", "what'll"],
		["whatre", "what're"],
		["whats", "what's"],
		["whatve", "what've"],
		["wheres", "where's"],
		["whod", "who'd"],
		["wholl", "who'll"],
		["whos", "who's"],
		["whove", "who've"],
		["wont", "won't"],
		["wouldnt", "wouldn't"],
		["wouldve", "would've"],
		["youd", "you'd"],
		["youll", "you'll"],
		["youre", "you're"],
		["youve", "you've"],
	]
	var suffixes := PUNCTUATION_MARKS.duplicate(true)
	suffixes.append(" ")
	
	
	var things_that_get_fucked_by_capitalize := [
		" ",
		"_",
		"-"
	]
	
	if fix_apostrophes:
		for i in result.size():
			var line : String = result[i]
			for pair : Array in apostrophe_pairs:
				var typo : String = pair[0]
				#var beginning_sequence : int = 
				
				for j in 3:
					for prefix in suffixes:
						for suffix in suffixes:
							var what : String = prefix + pair[0] + suffix
							var forwhat : String = prefix + pair[1] + suffix
							
							if j == 0:
								what = what.capitalize()
								forwhat = forwhat.capitalize()
								for thing : String in things_that_get_fucked_by_capitalize:
									if suffix == thing:
										what += thing
										forwhat += thing
									if prefix == thing:
										what = str(thing, what)
										forwhat = str(thing, forwhat)
							elif j == 1:
								what = what.to_upper()
								forwhat = forwhat.to_upper()
							
							line = line.replace(what, forwhat)

			result[i] = line
	
	for rule : Dictionary in replacement_rules:
		var enabled : bool = rule.get("enabled")
		if not enabled:
			continue
		var what : String = rule.get("symbol", "")
		var forwhat : String = rule.get("replacement", "")
		for i in result.size():
			var line : String = result[i]
			result[i] = line.replace(what, forwhat)
	
	
	return "\n".join(result)


func fix_skillcheck_indentation(text : String) -> IndentResult:
	var indent_level := 0
	var lines := text.split("\n", false)
	
	var last_closing_tag_index := lines.size() - 1
	var line_index := 0
	var indent_level_by_index := {}
	var fail_count_by_indent_level := {}
	while line_index < lines.size():
		var line : String = lines[line_index]
		
		if not line.contains("[]>"):
			line_index += 1
			continue
		
		var begins_with_control := line.begins_with("[]>")
		while not begins_with_control:
			line = line.erase(0)
			begins_with_control = line.begins_with("[]>")
		
		lines[line_index] = line
		
		if "<skillcheck:" in line:
			while last_closing_tag_index >= 0:
				var line_text := lines[last_closing_tag_index]
				var is_closing := "</skillcheck>" in line_text
				if is_closing:
					#print("closing skillcheck in ", last_closing_tag_index, line_text)
					for line_index_to_indent in range(line_index, last_closing_tag_index + 1):
						indent_level_by_index[line_index_to_indent] = indent_level
					indent_level += 1
					last_closing_tag_index -= 1
					break
				last_closing_tag_index -= 1
		line_index += 1
	
	line_index = 0
	var fail_strings := []
	while line_index < lines.size():
		var indent_amount : int = indent_level_by_index.get(line_index, 0)
		var line_text := lines[line_index]
		if "<fail>" in line_text:
			var fail_count := fail_count_by_indent_level.get(indent_amount, 0)
			fail_count_by_indent_level[indent_amount] = fail_count + 1
			if fail_count_by_indent_level[indent_amount] > 1:
				var fail_string = "More than one <fail> tag present in line %s. Order of skillcheck tags is probably wrong." % line_index
				fail_strings.append(fail_string)
		var indent_string := ""
		for i in indent_amount:
			indent_string += "	"
		
		lines[line_index] = "%s%s" % [indent_string, line_text]
		line_index += 1
	
	var result := IndentResult.new()
	result.text = "\n".join(lines)
	if not fail_strings.is_empty():
		result.fail_string = "\n".join(fail_strings)
	return result


func save_text(id:String, text:String) -> void:
	text_data[id] = text

func get_text(id:String, default:="") -> String:
	return text_data.get(id, default)

func does_text_id_exist(id:String) -> bool:
	return id in text_data.keys()

func get_text_id_address_and_type(id:String) -> Array:
	for page in page_data.values():
		var page_index = page.get("number")
		var line_index := 0
		for line in page.get("lines"):
			var content = line.get("content")
			if line.get("line_type") == DIISIS.LineType.CHOICE:
				if content.get("title_id") == id:
					var address := str(page_index, ".", line_index)
					return [address, "Choice Title"]
				var choice_index := 0
				for choice in content.get("choices"):
					var address := str(page_index, ".", line_index, ".", choice_index)
					if choice.get("text_id_enabled") == id:
						return [address, "Choice Enabled"]
					elif choice.get("text_id_disabled") == id:
						return [address, "Choice Disabled"]
					choice_index += 1
			elif line.get("line_type") == DIISIS.LineType.TEXT:
				if content.get("text_id") == id:
					var address := str(page_index, ".", line_index)
					return [address, "Text Line"]
			line_index += 1
	return ["0.0", "Not Found"]

func get_speakers() -> Array:
	return stringkits.get(stringkit_title_for_dialog_syntax, []).duplicate()

## exact means only the passed speakers can be entered
func get_text_line_adrs_with_speakers(speakers:Array, search_mode := ActorSearchContainer.SearchMode.ALL) -> Array:
	if speakers.is_empty():
		#push_warning("Speakers is empty. Returning empty results.")
		return []
	var results := []
	for i in page_data.size():
		var pdata = get_page_data(i)
		for line : Dictionary in pdata.get("lines", []):
			if line.get("line_type") != DIISIS.LineType.TEXT:
				continue
			var text = get_text(line.get("content").get("text_id"))
			var contains_all := true
			if search_mode == ActorSearchContainer.SearchMode.ANY:
				contains_all = false
				for speaker : String in speakers:
					if text.contains("[]>%s" % speaker):
						contains_all = true
						break
			if search_mode == ActorSearchContainer.SearchMode.ALL:
				for speaker : String in speakers:
					if not text.contains("[]>%s" % speaker):
						contains_all = false
						break
			if search_mode == ActorSearchContainer.SearchMode.EXACT:
				for speaker : String in speakers:
					if not text.contains("[]>%s" % speaker):
						contains_all = false
						break
				var invalid_speakers := get_speakers()
				for speaker in speakers:
					invalid_speakers.erase(speaker)
				for invalid_speaker in invalid_speakers:
					if text.contains("[]>%s" % invalid_speaker):
						contains_all = false
						break
			if contains_all:
				results.append(line.get("address"))
	return results

func change_text_id(old_id : String, new_id : String) -> void:
	for page in page_data.values():
		var page_index = page.get("number")
		var broken:=false
		for line in page.get("lines"):
			var content = line.get("content")
			if line.get("line_type") == DIISIS.LineType.CHOICE:
				if content.get("title_id") == old_id:
					content["title_id"] = new_id
					broken = true
					break
				for choice in content.get("choices"):
					if choice.get("text_id_enabled") == old_id:
						choice["text_id_enabled"] = new_id
						broken = true
						break
					if choice.get("text_id_disabled") == old_id:
						choice["text_id_disabled"] = new_id
						broken = true
						break
			elif line.get("line_type") == DIISIS.LineType.TEXT:
				if content.get("text_id") == old_id:
					content["text_id"] = new_id
					broken = true
					break
		if broken:
			break
	
	if text_data.has(old_id):
		var old_value : String = text_data.get(old_id)
		text_data[new_id] = old_value
		text_data.erase(old_id)


## Takes all things that have a text id
## (text lines, choice lines, choice line titles,
## choice items (enabled&disabled))
## and gives them a context-sensitive text id.
## note that this becomes nonsense as soon as you add another item anywhere
## so this is usually better used towards script finalization
## it also overrides ALL text ids, even if you set them yourself (sorry)
## I could add a feature tzhat prevents this by tracking all manually-set
## ids once they've been changed via the dialogue but that's overkill for now?
## this one goes out to the l10n talk at inerga 2026
func bake_readable_text_ids() -> void:
	# first do this to avoid collisions
	var keys := text_data.keys()
	for i in keys.size():
		var old_key : String = keys[i]
		change_text_id(old_key, "OLDKEYAAAAA%s" % i)
		await get_tree().process_frame
	
	await get_tree().process_frame
	
	# then bake
	for page in page_data.values():
		var page_index : int = page.get("number")
		var broken := false
		for line in page.get("lines"):
			var line_index : int = line.get("meta.line_index")
			var content = line.get("content")
			if line.get("line_type") == DIISIS.LineType.CHOICE:
				var title_id = content.get("title_id")
				var readable_title_id = "page%s.choice%s.title" % [page_index, line_index]
				change_text_id(title_id, readable_title_id)
				var choice_index := 0
				for choice in content.get("choices"):
					var text_id_enabled : String = choice.get("text_id_enabled")
					var text_id_disabled : String = choice.get("text_id_disabled")
					var readable_enabled_id = "page%s.choice%s.item%s.enabled" % [page_index, line_index, choice_index]
					var readable_disabled_id = "page%s.choice%s.item%s.disabled" % [page_index, line_index, choice_index]
					
					change_text_id(text_id_enabled, readable_enabled_id)
					change_text_id(text_id_disabled, text_id_disabled)
					choice_index += 1
					
			elif line.get("line_type") == DIISIS.LineType.TEXT:
				var text_id = content.get("text_id")
				var readable_text_id = "page%s.text%s" % [page_index, line_index]
				change_text_id(text_id, readable_text_id)
	
	await get_tree().process_frame
	editor.refresh(false)

func get_new_id() -> String:
	id_counter += 1
	return str(str("%0.3f" % Time.get_unix_time_from_system()), "-", id_counter)

## Returns a dict with keys "loopback", "jump" and "next"
func get_references_to_page(page_index:int) -> Dictionary:
	var line_count = get_page_data(page_index).get("lines", []).size()
	var loopback_references := []
	var jump_references := []
	if first_index_as_page_reference_only:
		loopback_references.append_array(get_loopback_references_to(page_index, 0))
		jump_references.append_array(get_jump_references_to(page_index, 0))
	else:
		for i in line_count:
			loopback_references.append_array(get_loopback_references_to(page_index, i))
			jump_references.append_array(get_jump_references_to(page_index, i))
	var next_references := []
	for page in page_data.values():
		if page.get("next", -1) == page_index and not page.get("terminate", false):
			next_references.append(str(int(page.get("number"))))
	return {
		"loopback" : loopback_references,
		"jump" : jump_references,
		"next" : next_references,
	}

func get_loopback_references_to(page_index:int, line_index:int) -> Array:
	return loopback_references_by_page.get(page_index, {}).get(line_index, [])
	
func get_jump_references_to(page_index:int, line_index:int) -> Array:
	return jump_page_references_by_page.get(page_index, {}).get(line_index, [])

func get_facts_data(address:String) -> Dictionary:
	var parts = DiisisEditorUtil.get_split_address(address)
	var cpn : int = editor.get_current_page_number()
	match DiisisEditorUtil.get_address_depth(address):
		DiisisEditorUtil.AddressDepth.PAGE:
			var data : Dictionary = editor.get_current_page().serialize()
			return data.get("facts", {}).get("fact_data_by_name", {})
		DiisisEditorUtil.AddressDepth.LINE:
			var data := get_line_data(parts[0], parts[1])
			return data.get("facts", {}).get("fact_data_by_name", {})
		DiisisEditorUtil.AddressDepth.CHOICE_ITEM:
			var data : Dictionary = get_line_data(parts[0], parts[1]).get("content").get("choices")[parts[2]]
			return data.get("facts", {}).get("fact_data_by_name", {})
	
	return {}

func get_line_data_adr(address:String) -> Dictionary:
	var data := {}
	var parts = DiisisEditorUtil.get_split_address(address)
	return get_lines_safe(parts[0], parts[1])[parts[1]]

func get_line_data(page_index:int, line_index:int) -> Dictionary:
	return get_line_data_adr(str(page_index, ".", line_index))

func get_fact_data_payload_before_deletion(address:String) -> Dictionary:
	var facts_by_address := {}
	var parts = DiisisEditorUtil.get_split_address(address)
	match DiisisEditorUtil.get_address_depth(address):
		DiisisEditorUtil.AddressDepth.PAGE:
			var facts_data : Dictionary = get_facts_data(address)
			if not facts_data.is_empty():
				facts_by_address[address] = facts_data
			for i in editor.get_current_page().get_line_count():
				var line_address := str(address, ".", i)
				var line_payload = get_fact_data_payload_before_deletion(line_address)
				if not line_payload.is_empty():
					for key : String in line_payload.keys():
						facts_by_address[key] = line_payload.get(key)#.get(line_address)
		DiisisEditorUtil.AddressDepth.LINE:
			var line_type := get_line_type(parts[0], parts[1])
			var line_data = get_line_data(parts[0], parts[1])
			var line_facts_data = get_facts_data(address)
			if not line_facts_data.is_empty():
				facts_by_address[address] = line_facts_data
			if line_type == DIISIS.LineType.CHOICE:
				var choices : Array = line_data.get("content", {}).get("choices", [])
				for i in choices.size():
					var choice_address := str(address, ".", i)
					var choice_payload = get_fact_data_payload_before_deletion(choice_address)
					if not choice_payload.is_empty():
						facts_by_address[choice_address] = choice_payload.get(choice_address)
		DiisisEditorUtil.AddressDepth.CHOICE_ITEM:
			var facts_data = get_facts_data(address)
			if not facts_data.is_empty():
				facts_by_address[address] = facts_data
	
	return facts_by_address

func set_setting(value, setting:StringName):
	set(setting, value)

func make_puppy() -> String:
	var eyes := [
		[">", "<"],
		[",,>", "<,,"],
		["o", "o"],
		["O", "O"],
		["U", "U"],
		["u", "u"],
		["-", "-"],
		["^", "^"],
		["*^", "^*"],
		[".", "."],
		[";", ";"],
		["q", "q"],
		["e", "e"],
		["x", "x"],
		[",;,", ",;,"],
		]

	var whiskers := [
		[">", "<"],
		["-", "-"],
		["=", "="],
		["☆⌒", "⌒☆"],
	]

	var mouths := [
		"w",
		"w",
		"//w//",
		"w",
		"v",
		"m",
		"ω",
		"//ω//",
		"_",
		"∀",
		"▽",
		"﹏",
	]
	randomize()
	
	var has_whiskers = randf() < 0.7
	
	var emoticon = ""
	var w = whiskers.pick_random()
	if has_whiskers:
		emoticon += w[0]
	var e = eyes.pick_random()
	emoticon += e[0]
	emoticon += mouths.pick_random()
	emoticon += e[1]
	if has_whiskers:
		emoticon += w[1]
	return emoticon


func linearize_pages():
	for i in get_page_count():
		var data := get_page_data(i)
		data["next"] = i + 1
		data["terminate"] = i == get_page_count() - 1
		page_data[i] = data
	await get_tree().process_frame
	editor.refresh(false)


func get_editor_window() -> Node:
	if DiisisEditorUtil.embedded:
		return editor.get_parent().get_parent()
	else:
		return editor


func purge_unused_text_ids() -> void:
	var used_text_ids := []
	
	for i in get_page_count():
		var page_data : Dictionary = get_page_data(i)
		for line : Dictionary in page_data.get("lines", []):
			var line_type : DIISIS.LineType = line.get("line_type")
			var content : Dictionary = line.get("content")
			match line_type:
				DIISIS.LineType.TEXT:
					used_text_ids.append(content.get("text_id"))
				DIISIS.LineType.CHOICE:
					used_text_ids.append(content.get("title_id"))
					var choices : Array = content.get("choices")
					for choice : Dictionary in choices:
						used_text_ids.append(choice.get("text_id_enabled"))
						used_text_ids.append(choice.get("text_id_disabled"))
	
	for key in text_data.keys():
		if not key in used_text_ids:
			text_data.erase(key)



func ensure_line_reader_scripts() -> void:
	if evaluator_paths.is_empty() and editor:
		evaluator_paths = editor.get_line_reader_scripts()



func save_csv(
	path : String,
	locales := [],
	separate_files := false,
	split_dialines := false
) -> void:
	await purge_unused_text_ids()
	
	var key_lists := []
	if separate_files:
		for extra_locale in locales:
			var keys := [
				"key",
				ProjectSettings.get_setting("internationalization/locale/fallback"),
				extra_locale
			]
			key_lists.append(keys)
	else:
		locales.push_front(ProjectSettings.get_setting("internationalization/locale/fallback"))
		var keys := ["key"]
		keys.append_array(locales)
		key_lists.append(keys)
	
	var base_path := path
	for keys : Array in key_lists:
		var file:FileAccess
		
		if key_lists.size() > 1:
			var actual_locale : String = keys[2]
			var parts := base_path.rsplit(".", true, 1)
			path = str(parts[0], "_", actual_locale, ".", parts[1])
		
		file = FileAccess.open(path, FileAccess.WRITE)
		file.store_csv_line(keys)
		
		file.seek_end()
		
		var extra_locales := []
		for i in keys.size() - 2: # -1 for "keys" and -1 for "fallback"
			extra_locales.append("")
		
		for key in text_data.keys():
			var text : String = text_data.get(key)
			if text.begins_with("[]>") and split_dialines:
				var dialines := text.split("[]>")
				var i := 0
				for dialine : String in dialines:
					if dialine.ends_with("\n"):
						dialine = dialine.trim_suffix("\n")
					if dialine.is_empty():
						continue
					var subkey := "%s:%s" % [key, i]
					var line := [subkey, dialine]
					line.append_array(extra_locales) # pad with empty strings to be filled with l10n
					file.store_csv_line(line)
					i += 1
			else:
				var line := [key, text]
				line.append_array(extra_locales) # pad with empty strings to be filled with l10n
				file.store_csv_line(line)
		
		file.close()


class IndentResult:
	var fail_string : String = "OK"
	var text : String
	
