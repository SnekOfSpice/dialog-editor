extends CustomWindow
class_name WaveFormWindow


enum Style {
	LONER_DOG,
	HARSH_NOISE,
}

@export var band := 7
## Modulate the color of the wave form by the actor color
@export var modulate_color := false
## Loner Dog is jumpier, Harsh Noise is smoother
@export var style := Style.LONER_DOG


func _ready() -> void:
	super()
	
	ParserEvents.word_read.connect(on_word_read)
	
	for segment : ColorRect in get_segments():
		segment.offset_transform_enabled = true
		segment.offset_transform_scale.y = 0
		
		if style == Style.LONER_DOG:
			segment.offset_transform_pivot_ratio = Vector2(0.5, 0)
		elif style == Style.HARSH_NOISE:
			segment.offset_transform_pivot_ratio = Vector2(0.5, 0.5)


func get_segments() -> Array:
	return %Segments.get_children() as Array


func on_word_read(word:String):
	if Parser.line_reader.is_reading_blank_name():
		return
	
	if Game.game_stage:
		if not Game.game_stage.are_words_being_spoken:
			return
	
	if modulate_color:
		modulate = Parser.line_reader._get_actor_color(Parser.line_reader.current_raw_name)
	
	if word.is_empty():
		return
	
	var i := 0.0
	var segment_count := get_segments().size()
	var used_band = band + randi_range(-2, 2)
	
	if style == Style.HARSH_NOISE:
		used_band += get_band_offset(word) + int(word.length() * 0.6)
	
	if randf() <= 0.4:
		used_band = band
	
	for segment : ColorRect in get_segments():
		var amp:float
		if i <= used_band:
			amp = i / float(used_band)
			if style == Style.HARSH_NOISE:amp *= 0.25
		elif i >= segment_count - used_band:
			amp = (segment_count - i) / float(segment_count - used_band)
			if style == Style.HARSH_NOISE: amp *= 0.7
		else:
			amp = 1
		amp *= randf_range(0.76, 1.23)
		
		var duration
		if style == Style.LONER_DOG:
			duration = 0.05 + word.length() * 0.0075
		elif style == Style.HARSH_NOISE:
			duration = 0.15 + word.length() * 0.0175
		duration *= randf_range(0.9, 1.13)
		
		var t = create_tween()
		if style == Style.LONER_DOG:
			segment.offset_transform_scale.y = amp
			t.tween_property(segment, "offset_transform_scale:y", 0, duration)
		elif style == Style.HARSH_NOISE:
			t.tween_property(segment, "offset_transform_scale:y", amp, 0.1).set_delay(randf_range(0.008, 0.011) * (segment.get_index()))
			t.tween_property(segment, "offset_transform_scale:y", 0, duration).set_trans(Tween.TRANS_QUART)
		
		i += 1

func get_band_offset(word : String) -> int:
	var result := 0
	
	result += word.countn("i") * 2
	result += word.countn("e") * 1
	result -= word.countn("o") * 1
	result -= int(word.countn("u") * 1.5)
	
	return result
