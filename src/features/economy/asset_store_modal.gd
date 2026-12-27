class_name AssetStoreModal
extends Control

signal closed

var _service: MonetizationService = null
var _focus_asset: int = EconomyConfig.AssetType.HINT
var _title_label: Label = null
var _balance_label: Label = null
var _ad_button: Button = null
var _feedback_label: Label = null


class _PlayTriangleIcon extends Control:
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var pts: PackedVector2Array = PackedVector2Array([
			c + Vector2(-6.0, -8.0),
			c + Vector2(-6.0, 8.0),
			c + Vector2(8.0, 0.0),
		])
		draw_colored_polygon(pts, GameConfig.RUNE_CYAN)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	z_index = 60
	_build_ui()


func set_service(service: MonetizationService) -> void:
	if _service != null and _service.action_unavailable.is_connected(_on_action_unavailable):
		_service.action_unavailable.disconnect(_on_action_unavailable)
	_service = service
	if _service != null and not _service.action_unavailable.is_connected(_on_action_unavailable):
		_service.action_unavailable.connect(_on_action_unavailable)


func open_for_asset(asset_type: int, hints: int, retries: int) -> void:
	_focus_asset = asset_type
	if _title_label != null:
		_title_label.text = (
			"Out of Hints"
			if asset_type == EconomyConfig.AssetType.HINT
			else "Out of Retries"
		)
	if _balance_label != null:
		_balance_label.text = "Hints: %d   ·   Retries: %d" % [hints, retries]
	if _ad_button != null:
		var reward_text: String = (
			"+%d Hints" % EconomyConfig.AD_REWARD_HINTS
			if asset_type == EconomyConfig.AssetType.HINT
			else "+%d Retries" % EconomyConfig.AD_REWARD_RETRIES
		)
		_ad_button.text = "Watch Short Ad  →  %s  (Coming Soon)" % reward_text
	if _feedback_label != null:
		_feedback_label.text = ""
		_feedback_label.visible = false
	visible = true


func close_modal() -> void:
	visible = false


func _on_action_unavailable(reason: String) -> void:
	if _feedback_label != null:
		_feedback_label.text = reason
		_feedback_label.visible = true


func _build_ui() -> void:
	var scrim: ColorRect = ColorRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.024, 0.047, 0.086, 0.80)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(460.0, 0.0)
	UIStyles.apply_popup_card(card)
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	_title_label = Label.new()
	_title_label.text = "Out of Hints"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 28)
	_title_label.add_theme_color_override("font_color", GameConfig.TEXT_PRIMARY)
	vbox.add_child(_title_label)

	_balance_label = Label.new()
	_balance_label.text = "Hints: 0   ·   Retries: 0"
	_balance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_balance_label.add_theme_font_size_override("font_size", 18)
	_balance_label.add_theme_color_override("font_color", GameConfig.TEXT_MUTED)
	vbox.add_child(_balance_label)

	_ad_button = Button.new()
	_ad_button.custom_minimum_size = Vector2(0.0, 62.0)
	_ad_button.add_theme_font_size_override("font_size", 19)
	UIStyles.apply_button_style(_ad_button, UIStyles.ButtonVariant.SECONDARY)
	_ad_button.pressed.connect(func() -> void:
		if _service != null:
			_service.request_rewarded_ad(_focus_asset)
	)
	vbox.add_child(_ad_button)

	for pack: Dictionary in EconomyConfig.get_store_packs():
		var pack_id: String = str(pack["id"])
		var btn: Button = Button.new()
		btn.text = "%s: %d Hints + %d Retries  (%s)" % [
			str(pack["title"]),
			int(pack["hints"]),
			int(pack["retries"]),
			str(pack["status_label"]),
		]
		btn.custom_minimum_size = Vector2(0.0, 56.0)
		btn.add_theme_font_size_override("font_size", 17)
		UIStyles.apply_button_style(btn, UIStyles.ButtonVariant.SECONDARY)
		btn.pressed.connect(func() -> void:
			if _service != null:
				_service.request_purchase(pack_id)
		)
		vbox.add_child(btn)

	_feedback_label = Label.new()
	_feedback_label.visible = false
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_label.add_theme_font_size_override("font_size", 16)
	_feedback_label.add_theme_color_override("font_color", GameConfig.RUNE_CYAN)
	vbox.add_child(_feedback_label)

	var close_btn: Button = Button.new()
	close_btn.text = GameConfig.TEXT_BTN_CLOSE
	close_btn.custom_minimum_size = Vector2(0.0, 54.0)
	close_btn.add_theme_font_size_override("font_size", 20)
	UIStyles.apply_button_style(close_btn, UIStyles.ButtonVariant.PRIMARY)
	close_btn.pressed.connect(func() -> void:
		close_modal()
		closed.emit()
	)
	vbox.add_child(close_btn)
