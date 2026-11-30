extends Control

const NEWS_IMAGES: Array[Texture2D] = [
	preload("res://assets/final/news/News_01.png"),
	preload("res://assets/final/news/News_02.png"),
	preload("res://assets/final/news/News_03.png"),
	preload("res://assets/final/news/News_04.png"),
	preload("res://assets/final/news/News-05.png")
]
const DAY_2_IMAGE = preload("res://assets/final/news/News_day2.png")
const POPUP_SIZE := Vector2(400, 552)

var news_card: TextureRect
var popup_anchor: Control
var news_deck: Array[Texture2D] = []
var current_news: Texture2D

func _ready():
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_news_card()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	if not GameCalendar.day_changed.is_connected(_on_day_changed):
		GameCalendar.day_changed.connect(_on_day_changed)
	_refill_news_deck()
	_show_news_for_day(GameCalendar.current_day)

func toggle_for(anchor_button: Control):
	if visible:
		hide()
		return
	popup_anchor = anchor_button
	_position_popup(anchor_button)
	show()
	move_to_front()

func _build_news_card():
	news_card = TextureRect.new()
	news_card.custom_minimum_size = POPUP_SIZE
	news_card.size = POPUP_SIZE
	news_card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	news_card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	news_card.mouse_filter = Control.MOUSE_FILTER_STOP
	news_card.gui_input.connect(_on_news_card_input)
	add_child(news_card)

func _show_news_for_day(day_number: int):
	if day_number == 2:
		current_news = DAY_2_IMAGE
	else:
		if news_deck.is_empty():
			_refill_news_deck()
		current_news = news_deck.pop_back()
	news_card.texture = current_news

func _refill_news_deck():
	news_deck.clear()
	for image in NEWS_IMAGES:
		news_deck.append(image)
	news_deck.shuffle()
	if current_news != null and news_deck.size() > 1 and news_deck.back() == current_news:
		var other_index = randi_range(0, news_deck.size() - 2)
		var last_index = news_deck.size() - 1
		var swap_image = news_deck[last_index]
		news_deck[last_index] = news_deck[other_index]
		news_deck[other_index] = swap_image

func _on_day_changed(new_day: int, _week: int, _day_in_week: int):
	_show_news_for_day(new_day)

func _position_popup(anchor_button: Control):
	var anchor_rect = anchor_button.get_global_rect()
	var screen_size = get_viewport_rect().size
	var scale_factor = minf(1.0, minf((screen_size.x - 24.0) / POPUP_SIZE.x, (screen_size.y - 80.0) / POPUP_SIZE.y))
	scale_factor = maxf(scale_factor, 0.1)
	news_card.scale = Vector2.ONE * scale_factor
	var displayed_size = POPUP_SIZE * scale_factor
	var target_x = anchor_rect.end.x - displayed_size.x
	var target_y = anchor_rect.position.y - displayed_size.y - 10.0
	var max_x = maxf(8.0, screen_size.x - displayed_size.x - 8.0)
	var max_y = maxf(8.0, screen_size.y - displayed_size.y - 8.0)
	news_card.position = Vector2(clampf(target_x, 8.0, max_x), clampf(target_y, 8.0, max_y))

func _on_viewport_size_changed():
	if visible and is_instance_valid(popup_anchor):
		_reposition_after_resize()

func _reposition_after_resize():
	await get_tree().process_frame
	if visible and is_instance_valid(popup_anchor):
		_position_popup(popup_anchor)

func _on_news_card_input(event: InputEvent):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		hide()

func _gui_input(event: InputEvent):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not news_card.get_global_rect().has_point(event.global_position):
			hide()
			accept_event()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		hide()
		accept_event()
