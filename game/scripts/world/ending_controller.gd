class_name EndingController
extends CanvasLayer

## Plays any of CANOPY's 4 endings strictly as Illustrated Still-Image Slides + Voiceover Narration.
## Zero animated cutscenes! Automatically loads PNG slides & `.ogg` narration if present in assets/.

var endings: Dictionary = {}
var active_profile: EndingProfile = null
var current_slide_index: int = -1
var slide_timer_sec: float = 0.0
var is_playing: bool = false

var _bg: ColorRect = null
var _image_rect: TextureRect = null
var _storyboard_card: PanelContainer = null
var _card_header_label: Label = null
var _card_footer_label: Label = null
var _title_label: Label = null
var _visual_note_label: Label = null
var _narration_label: Label = null
var _hint_label: Label = null
var _end_actions_row: HBoxContainer = null
var _menu_btn: Button = null
var _restart_btn: Button = null
var _vo_player: AudioStreamPlayer = null


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	endings = EndingProfile.build_all_endings()
	_build_ui()
	visible = false
	EventBus.ending_triggered.connect(play_ending)


func _build_ui() -> void:
	_bg = ColorRect.new()
	_bg.color = Color(0.03, 0.04, 0.04, 1.0)
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)

	_image_rect = TextureRect.new()
	_image_rect.position = Vector2(140, 80)
	_image_rect.size = Vector2(1000, 440)
	_image_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_image_rect)

	_storyboard_card = PanelContainer.new()
	_storyboard_card.position = Vector2(140, 80)
	_storyboard_card.size = Vector2(1000, 440)
	_storyboard_card.visible = false
	var card_sb := StyleBoxFlat.new()
	card_sb.bg_color = Color(0.05, 0.07, 0.06, 0.96)
	card_sb.border_color = Color(0.30, 0.64, 0.46, 0.90)
	card_sb.set_border_width_all(2)
	card_sb.set_corner_radius_all(8)
	card_sb.content_margin_left = 48
	card_sb.content_margin_right = 48
	card_sb.content_margin_top = 36
	card_sb.content_margin_bottom = 36
	_storyboard_card.add_theme_stylebox_override("panel", card_sb)

	var card_vb := VBoxContainer.new()
	card_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	card_vb.add_theme_constant_override("separation", 18)

	_card_header_label = Label.new()
	_card_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_header_label.modulate = Color(0.42, 0.88, 0.58)
	_card_header_label.add_theme_font_size_override("font_size", 18)
	card_vb.add_child(_card_header_label)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(680, 2)
	divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	divider.color = Color(0.28, 0.56, 0.40, 0.65)
	card_vb.add_child(divider)

	_visual_note_label = Label.new()
	_visual_note_label.custom_minimum_size = Vector2(840, 120)
	_visual_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_visual_note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_visual_note_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_visual_note_label.add_theme_font_size_override("font_size", 20)
	_visual_note_label.modulate = Color(0.88, 0.92, 0.88)
	card_vb.add_child(_visual_note_label)

	_card_footer_label = Label.new()
	_card_footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_footer_label.modulate = Color(0.55, 0.62, 0.58)
	_card_footer_label.text = "[STORYBOARD PLATE — AETHELGARD ARCHIVAL RECONSTRUCTION]"
	card_vb.add_child(_card_footer_label)

	_storyboard_card.add_child(card_vb)
	add_child(_storyboard_card)

	_title_label = Label.new()
	_title_label.position = Vector2(140, 24)
	_title_label.size = Vector2(1000, 34)
	_title_label.add_theme_font_size_override("font_size", 22)
	_title_label.modulate = Color(0.84, 0.94, 0.86)
	add_child(_title_label)

	_narration_label = Label.new()
	_narration_label.position = Vector2(120, 536)
	_narration_label.size = Vector2(1040, 96)
	_narration_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_narration_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_narration_label.add_theme_font_size_override("font_size", 18)
	add_child(_narration_label)

	_hint_label = Label.new()
	_hint_label.position = Vector2(140, 636)
	_hint_label.size = Vector2(1000, 22)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.modulate = Color(0.70, 0.78, 0.72)
	_hint_label.text = "[SPACE / CLICK] Next Slide   |   [R] Restart Campaign"
	add_child(_hint_label)

	_end_actions_row = HBoxContainer.new()
	_end_actions_row.position = Vector2(340, 666)
	_end_actions_row.size = Vector2(600, 42)
	_end_actions_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_actions_row.add_theme_constant_override("separation", 24)
	_end_actions_row.visible = false

	_menu_btn = Button.new()
	_menu_btn.text = "Return to Main Menu"
	_menu_btn.custom_minimum_size = Vector2(220, 38)
	_menu_btn.pressed.connect(_return_to_main_menu)
	_end_actions_row.add_child(_menu_btn)

	_restart_btn = Button.new()
	_restart_btn.text = "Restart Campaign"
	_restart_btn.custom_minimum_size = Vector2(220, 38)
	_restart_btn.pressed.connect(_restart_campaign)
	_end_actions_row.add_child(_restart_btn)
	add_child(_end_actions_row)

	_vo_player = AudioStreamPlayer.new()
	_vo_player.bus = "RadioVoice"
	add_child(_vo_player)

	# Prevent full-rect ColorRect/TextureRect inside hidden CanvasLayer from swallowing mouse input!
	# Only the final-slide action buttons accept mouse clicks when visible.
	for c: Node in get_children():
		_set_mouse_ignore_recursive(c)
	_menu_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_restart_btn.mouse_filter = Control.MOUSE_FILTER_STOP


func _set_mouse_ignore_recursive(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Node in node.get_children():
		_set_mouse_ignore_recursive(c)


func play_ending(ending_id: String) -> bool:
	var profile: EndingProfile = endings.get(ending_id, null)
	if profile == null or profile.slides.is_empty():
		return false
	ProfileManager.mark_campaign_completed()
	active_profile = profile
	is_playing = true
	visible = true
	# Fixes BUG-22: Pause world simulation & primates cleanly while narrated slides play!
	if is_inside_tree():
		get_tree().paused = true
	if not DisplayServer.get_name().to_lower().contains("headless"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_show_slide(0)
	return true


func advance_slide() -> bool:
	if not is_playing or active_profile == null:
		return false
	if current_slide_index + 1 < active_profile.slides.size():
		_show_slide(current_slide_index + 1)
		return true
	return false


func _show_slide(idx: int) -> void:
	current_slide_index = idx
	var slide: Dictionary = active_profile.slides[idx]
	slide_timer_sec = float(slide.get("duration_sec", 7.0))
	var is_last := idx >= active_profile.slides.size() - 1

	_title_label.text = "%s — %s (Slide %d/%d)" % [
		active_profile.title, active_profile.subtitle, idx + 1, active_profile.slides.size()
	]
	_narration_label.text = "%s: \"%s\"" % [str(slide.get("speaker", "")), str(slide.get("narration", ""))]

	var img_path: String = str(slide.get("image_path", ""))
	if not img_path.is_empty() and ResourceLoader.exists(img_path):
		_image_rect.texture = ResourceLoader.load(img_path) as Texture2D
		_image_rect.visible = true
		_storyboard_card.visible = false
	else:
		_image_rect.texture = null
		_image_rect.visible = false
		_storyboard_card.visible = true
		_card_header_label.text = "STORYBOARD FRAME %d / %d  —  %s" % [idx + 1, active_profile.slides.size(), active_profile.title]
		_visual_note_label.text = str(slide.get("visual_note", "Placeholder Storyboard Frame"))

	_end_actions_row.visible = is_last
	_hint_label.text = "FINAL SLIDE — Choose Return to Main Menu or Restart Campaign [R]" if is_last else "[SPACE / CLICK] Next Slide   |   [R] Restart Campaign"

	var vo_path: String = str(slide.get("voiceover_path", ""))
	if _vo_player != null:
		_vo_player.stop()
		if not vo_path.is_empty() and ResourceLoader.exists(vo_path):
			_vo_player.stream = ResourceLoader.load(vo_path) as AudioStream
			_vo_player.play()


func _return_to_main_menu() -> void:
	if is_inside_tree():
		get_tree().paused = false
	is_playing = false
	visible = false
	active_profile = null
	GameState.active_ending_id = ""
	if not DisplayServer.get_name().to_lower().contains("headless"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_inside_tree():
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _restart_campaign() -> void:
	if is_inside_tree():
		get_tree().paused = false
	GameState.reset_campaign()
	IslandBlackboard.initialize_island()
	is_playing = false
	visible = false
	active_profile = null
	var restart_scene := "res://scenes/world/pelagus_island.tscn"
	if is_inside_tree() and get_tree().current_scene is GreyboxSectorBuilder:
		restart_scene = "res://scenes/greybox/sector_1_bamboo_lowlands.tscn"
	if is_inside_tree():
		get_tree().change_scene_to_file(restart_scene)


func _process(delta: float) -> void:
	if not is_playing or active_profile == null:
		return
	if current_slide_index >= active_profile.slides.size() - 1:
		slide_timer_sec = maxf(0.0, slide_timer_sec - delta)
		return
	slide_timer_sec -= delta
	if slide_timer_sec <= 0.0:
		advance_slide()


func _input(event: InputEvent) -> void:
	if not is_playing:
		return
	if event is InputEventKey and event.pressed:
		if event.physical_keycode == KEY_SPACE:
			advance_slide()
		elif event.physical_keycode == KEY_R:
			_restart_campaign()
	elif event is InputEventMouseButton and event.pressed:
		advance_slide()
