class_name NoticePanel
extends ModalPanel
## Village notice board: today's merchant supply contract.


func _build() -> void:
	_title.text = "Notice Board"


func _refresh() -> void:
	_clear_content()
	var c := Game.contract
	if c.is_empty():
		_add_row(_content, "No contract today.", UITheme.MUTED)
		return
	var item := String(c.get("item", ""))
	var amount := int(c.get("amount", 0))
	var reward := int(c.get("coins", 0))
	var have := Game.item_count(item)
	_add_row(_content, "Merchant Supply Contract", UITheme.GOLD)
	_add_row(_content, "Rafi needs %d x %s for the caravan." % [amount, ItemDB.display_name(item)], UITheme.INK)
	_add_row(_content, "Delivered: %d/%d" % [mini(have, amount), amount], UITheme.MUTED)
	_add_row(_content, "Reward: %d coins + 25 xp" % reward, UITheme.GOLD)
	var done := bool(c.get("done", false))
	var btn := UITheme.button("Deliver goods", 150)
	btn.disabled = done or have < amount
	btn.pressed.connect(func() -> void:
		if Game.fulfil_contract():
			Audio.play_sfx("ui_confirm", 0.05, 0.9)
			_refresh())
	_content.add_child(btn)
	if done:
		_add_row(_content, "Contract complete. A new one is posted tomorrow.", UITheme.GREEN)
	else:
		_add_row(_content, "Tip: the note rotates every in-game day.", UITheme.MUTED)
