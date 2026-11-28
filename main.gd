extends Control

var gold := 500
var level := 0
var stage := 0
var turns := 20
var has_sword := true
var ended := false
var taxes := [700, 1100, 1700, 2600, 4000]
var status: Label
var weapon: Label
var odds: Label
var message: Label
var progress: ProgressBar
var forge: Button
var sell: Button
var pay: Button
var sword_view: TextureRect

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("18191f")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	margin.add_child(col)
	make_label(col, "G R E E D S M I T H", 40)
	status = make_label(col, "", 30)
	progress = ProgressBar.new()
	progress.custom_minimum_size.y = 28
	progress.show_percentage = false
	col.add_child(progress)
	sword_view = TextureRect.new()
	sword_view.texture = preload("res://sword.svg")
	sword_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sword_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sword_view.custom_minimum_size.y = 260
	sword_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(sword_view)
	weapon = make_label(col, "", 36)
	odds = make_label(col, "", 25)
	message = make_label(col, "Welcome to the forge.", 25)
	message.custom_minimum_size.y = 76
	forge = make_button(col, "Forge", enhance)
	sell = make_button(col, "Sell", sell_sword)
	pay = make_button(col, "Pay tax", pay_tax)
	make_button(col, "New game", restart)
	refresh()

func make_label(parent: VBoxContainer, content: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = content
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	parent.add_child(l)
	return l

func make_button(parent: VBoxContainer, content: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = content
	b.custom_minimum_size.y = 88
	b.add_theme_font_size_override("font_size", 30)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func value() -> int:
	return roundi(100.0 * pow(1.65, level))

func cost() -> int:
	return 25 + level * 15

func success() -> int:
	return maxi(25, 90 - level * 7)

func destruction() -> int:
	return mini(25, maxi(0, (level - 2) * 3))

func enhance() -> void:
	if ended or turns <= 0:
		return
	if not has_sword:
		if gold < 100:
			return
		gold -= 100
		has_sword = true
		level = 0
		turns -= 1
		message.text = "A new iron sword."
	else:
		if gold < cost():
			return
		gold -= cost()
		turns -= 1
		var roll := randi_range(1, 100)
		if roll <= success():
			level += 1
			message.text = "SUCCESS! +%d" % level
		elif roll > 100 - destruction():
			has_sword = false
			level = 0
			message.text = "The sword shattered."
		else:
			message.text = "Failed. Level retained."
	check_end()
	refresh()

func sell_sword() -> void:
	if ended or not has_sword:
		return
	var earned := value()
	gold += earned
	has_sword = false
	level = 0
	message.text = "Sold for %d G." % earned
	check_end()
	refresh()

func pay_tax() -> void:
	if ended or gold < taxes[stage]:
		return
	gold -= taxes[stage]
	stage += 1
	if stage == taxes.size():
		ended = true
		message.text = "VICTORY! All debts paid."
	else:
		turns = 20
		message.text = "Tax paid. A new round begins."
		check_end()
	refresh()

func check_end() -> void:
	var liquid := gold + (value() if has_sword else 0)
	var stuck := (not has_sword and gold < 100) or (has_sword and gold < cost() and liquid < 100)
	if liquid < taxes[stage] and (turns == 0 or stuck):
		ended = true
		message.text = "GAME OVER: unable to pay tax."

func refresh() -> void:
	var target: int = taxes[mini(stage, taxes.size()-1)]
	status.text = "ROUND %d / 5   |   %d G\nTAX %d G   |   ACTIONS %d" % [mini(stage+1,5), gold, target, turns]
	progress.max_value = target
	progress.value = gold
	weapon.text = "+%d IRON SWORD\nValue: %d G" % [level, value()] if has_sword else "NO WEAPON"
	sword_view.visible = has_sword
	sword_view.modulate = Color.from_hsv(fmod(0.1 + level * 0.07, 1.0), minf(0.7, level * 0.08), 1.0)
	odds.text = "Success %d%%  |  Fail %d%%  |  Break %d%%" % [success(), 100-success()-destruction(), destruction()] if has_sword else "Buy a new sword to continue."
	forge.text = "ENHANCE  (%d G)" % cost() if has_sword else "BUY SWORD  (100 G)"
	forge.disabled = ended or turns <= 0 or gold < (cost() if has_sword else 100)
	sell.text = "SELL  (%d G)" % value() if has_sword else "SELL"
	sell.disabled = ended or not has_sword
	pay.text = "PAY TAX  (%d G)" % target
	pay.disabled = ended or gold < target

func restart() -> void:
	gold = 500
	level = 0
	stage = 0
	turns = 20
	has_sword = true
	ended = false
	message.text = "Welcome to the forge."
	refresh()
