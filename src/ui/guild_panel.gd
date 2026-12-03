class_name GuildPanel
extends ModalPanel
## Adventurers' guild: rank, commissions, turn-ins.


func _build() -> void:
	_title.text = "Adventurers' Guild"


func _refresh() -> void:
	_clear_content()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	_content.add_child(head)
	head.add_child(UITheme.label("Rank %s" % Game.rank_name(), 10, UITheme.GOLD))
	var next := Game.next_rank_xp()
	head.add_child(UITheme.label("Guild XP %d / %d" % [Game.guild_xp, next], 8, UITheme.MUTED))
	if not bool(Game.flags.get("guild_joined", false)):
		_add_row(_content, "Speak to Receptionist Lina to register.", UITheme.MUTED)

	var box := _add_scroll()
	_add_row(box, "Commissions", UITheme.GOLD)
	if Game.commissions.is_empty():
		_add_row(box, "No commissions today. Return tomorrow.", UITheme.MUTED)
	for c: Dictionary in Game.commissions:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		box.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)
		info.add_child(UITheme.label(String(c["title"]), 8, UITheme.INK))
		var goal := ""
		if String(c.get("type", "hunt")) == "gather":
			goal = "Collect %s  %d/%d" % [
				ItemDB.display_name(String(c.get("item", ""))),
				Game.commission_progress(c), Game.commission_target(c)]
		else:
			goal = "Slay %s  %d/%d" % [String(c.get("kind", "")).capitalize(),
				Game.commission_progress(c), Game.commission_target(c)]
		info.add_child(UITheme.label("%s   +%d c  +%d guild xp" % [
			goal, int(c["coins"]), int(c["gxp"])], 8, UITheme.MUTED))
		var active := String(c["id"]) == Game.active_commission_id
		var btn := UITheme.button("Turn in" if active else "Accept", 72)
		if active and not Game.commission_ready(c):
			btn.text = "Collecting"
			btn.disabled = true
		elif not active and Game.active_commission_id != "":
			btn.disabled = true
		var cid := String(c["id"])
		btn.pressed.connect(func() -> void:
			if active:
				var done := Game.turn_in_commission()
				if not done.is_empty():
					Audio.play_sfx("ui_confirm", 0.05, 0.9)
					Game.notify("Commission complete!")
			else:
				if Game.accept_commission(cid):
					Audio.play_sfx("ui_confirm", 0.05, 0.8)
					Game.notify("Commission accepted. Check your objective.")
			_refresh())
		row.add_child(btn)
