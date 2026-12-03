class_name GuildPanel
extends ModalPanel
## The Adventurers' Guild: the identification card, promotion trials, the
## quest board, legacy commissions, achievements, titles and reputation.

var _note := ""


func _build() -> void:
	_title.text = "Adventurers' Guild"
	_frame.position = Vector2(24, 10)
	_frame.size = Vector2(592, 340)


func _refresh() -> void:
	_clear_content()
	_id_card()
	if _note != "":
		_add_row(_content, _note, UITheme.GREEN)
		_note = ""
	var box := _add_scroll()
	_exam_section(box)
	_quest_section(box)
	_commission_section(box)
	_achievement_section(box)
	_title_section(box)
	_reputation_section(box)
	_add_row(box, "Rumour: " + QuestDB.rumor_for_day(Game.day), UITheme.MUTED)


func _wrapped(text: String, size: int, color: Color, width: float) -> Label:
	var label := UITheme.label(text, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(width, 0)
	return label


func _rank_color(letter: String) -> Color:
	match letter:
		"E":
			return UITheme.GREEN
		"D":
			return Color(0.55, 0.76, 1.0)
		"C":
			return Color(0.82, 0.68, 1.0)
		"B":
			return UITheme.GOLD
		"A":
			return UITheme.RED
		"S":
			return Color(0.5, 1.0, 0.92)
	return UITheme.MUTED


func _id_card() -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	_content.add_child(head)
	head.add_child(UITheme.label("ASHRAFUL", 10, UITheme.GOLD))
	head.add_child(UITheme.label("Rank %s — %s" % [Game.rank_name(), Game.rank_title()],
		10, _rank_color(Game.rank_name())))
	head.add_child(UITheme.label("“%s”" % Game.active_title_name(), 8, UITheme.MUTED))
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 10)
	_content.add_child(meta)
	meta.add_child(UITheme.label("Renown %d" % Game.guild_xp, 8, UITheme.MUTED))
	meta.add_child(UITheme.label("Quests %d" % int(Game.stats.get("quests_done", 0)),
		8, UITheme.MUTED))
	meta.add_child(UITheme.label("Dungeons %d" % int(Game.stats.get("dungeons_cleared", 0)),
		8, UITheme.MUTED))
	meta.add_child(UITheme.label("Gear %d" % Game.gear_score(), 8, UITheme.MUTED))
	meta.add_child(UITheme.label("Achievements %d/%d" % [Game.achievements.size(),
		QuestDB.ACHIEVEMENTS.size()], 8, UITheme.MUTED))
	if not bool(Game.flags.get("guild_joined", false)):
		_add_row(_content, "Unregistered. Speak to Receptionist Lina at the desk.",
			UITheme.MUTED)


func _exam_section(box: VBoxContainer) -> void:
	_add_row(box, "Rank promotion", UITheme.GOLD)
	if Game.at_max_rank():
		_add_row(box, "Mythril: every guild licence has been earned.", UITheme.GREEN)
		return
	if not bool(Game.flags.get("guild_joined", false)):
		_add_row(box, "Registration is the first licence. Lina handles it at the desk.",
			UITheme.MUTED)
		return
	if not Game.exam.is_empty():
		var kind := Game.exam_kind()
		_add_row(box, "TRIAL FOR RANK %s — %s" % [
			QuestDB.rank_letter(int(Game.exam.get("rank", 1))),
			String(Game.quest_display_kind(kind))], UITheme.GOLD)
		var target := Game.exam_target()
		_add_row(box, "Trial progress: %s %d/%d" % [String(kind).capitalize(),
			Game.exam_progress(), target],
			UITheme.GREEN if Game.exam_ready() else UITheme.INK)
		_add_row(box, "The guild examiner is waiting. The kill credit only counts for this trial.",
			UITheme.MUTED)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		box.add_child(row)
		var finish := UITheme.button("Complete trial", 112)
		finish.disabled = not Game.exam_ready()
		finish.pressed.connect(func() -> void:
			if Game.complete_rank_exam():
				Audio.play_sfx("ui_confirm", 0.05, 1.0)
				_note = "Promoted to rank %s." % Game.rank_name()
			_refresh())
		row.add_child(finish)
		var abandon := UITheme.button("Abandon", 80)
		abandon.pressed.connect(func() -> void:
			Game.abandon_rank_exam()
			_refresh())
		row.add_child(abandon)
		return

	var info := Game.next_rank_requirements()
	_add_row(box, "Next licence: Rank %s, %s" % [String(info.get("letter", "?")),
		String(info.get("title", ""))], _rank_color(String(info.get("letter", "F"))))
	for requirement: Dictionary in Game.rank_requirement_status():
		var met := bool(requirement.get("met", false))
		_add_row(box, "%s %s" % ["[x]" if met else "[ ]", String(requirement["text"])],
			UITheme.GREEN if met else UITheme.MUTED)
	_add_row(box, String(info.get("exam", "")), UITheme.MUTED)
	var begin := UITheme.button("Begin promotion trial", 150)
	begin.disabled = not Game.can_take_rank_exam()
	begin.pressed.connect(func() -> void:
		if Game.begin_rank_exam():
			Audio.play_sfx("ui_confirm", 0.05, 0.9)
			_note = "Trial begun: %s" % String(info.get("exam", ""))
		_refresh())
	box.add_child(begin)


func _quest_section(box: VBoxContainer) -> void:
	_add_row(box, "Active contracts  (%d/%d)" % [Game.active_quest_count(),
		Game.quest_log_limit()], UITheme.GOLD)
	if Game.quests.is_empty():
		_add_row(box, "No active contracts. Accept one from the board below.",
			UITheme.MUTED)
	for q: Dictionary in Game.quests:
		_quest_row(box, q, true)

	_add_row(box, "Main story", UITheme.GOLD)
	var main_any := false
	for offer: Dictionary in Game.quest_board:
		if String(offer.get("type", "")) != "main":
			continue
		main_any = true
		_quest_row(box, offer, false)
	if not main_any:
		_add_row(box, "No main contracts available at this rank. Raise your licence.",
			UITheme.MUTED)

	_add_row(box, "Daily commissions", UITheme.GOLD)
	for offer: Dictionary in Game.quest_board:
		if String(offer.get("type", "")) != "daily":
			continue
		_quest_row(box, offer, false)

	_add_row(box, "Weekly bounties", UITheme.GOLD)
	for offer: Dictionary in Game.quest_board:
		if String(offer.get("type", "")) != "weekly":
			continue
		_quest_row(box, offer, false)

	var hidden: Array = []
	for offer: Dictionary in Game.quest_board:
		if String(offer.get("type", "")) == "hidden":
			hidden.append(offer)
	if not hidden.is_empty():
		_add_row(box, "Discovered secrets", UITheme.GOLD)
		for offer: Dictionary in hidden:
			_quest_row(box, offer, false)


func _quest_row(box: VBoxContainer, q: Dictionary, is_active: bool) -> void:
	var qid := String(q.get("qid", q.get("id", "")))
	if not is_active and not Game.active_quest(qid).is_empty():
		return
	var rank_letter := String(q.get("rank", "F"))
	var flow := HBoxContainer.new()
	flow.add_theme_constant_override("separation", 6)
	box.add_child(flow)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 1)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_child(info)
	info.add_child(_wrapped("%s  [%s]" % [String(q.get("title", "")), rank_letter],
		8, _rank_color(rank_letter), 336.0))
	var progress := Game.quest_progress(q)
	info.add_child(_wrapped(QuestDB.objective_text(q, progress), 8,
		UITheme.GREEN if Game.quest_ready(q) else UITheme.INK, 336.0))
	var reward := "+%d c   +%d guild xp   +%d xp" % [int(q.get("coins", 0)),
		int(q.get("gxp", 0)), int(q.get("xp", 0))]
	info.add_child(_wrapped(reward, 8, UITheme.GOLD, 336.0))
	var rep: Dictionary = q.get("rep", {})
	if not rep.is_empty():
		var parts: Array[String] = []
		for region: String in rep:
			parts.append("%s +%d" % [String(QuestDB.REGIONS.get(region, region)),
				int(rep[region])])
		info.add_child(_wrapped("Reputation:  " + ", ".join(parts), 8,
			UITheme.GOLD, 336.0))
	info.add_child(_wrapped(String(q.get("desc", "")), 8, UITheme.MUTED, 336.0))
	var threats := String(QuestDB.rank_info(QuestDB.rank_index(rank_letter)).get("threats", ""))
	info.add_child(_wrapped("Difficulty %s — %s" % [rank_letter, threats], 8,
		UITheme.MUTED, 336.0))

	if is_active:
		var turn := UITheme.button("Turn in" if Game.quest_ready(q) else "In progress", 96)
		turn.disabled = not Game.quest_ready(q)
		turn.pressed.connect(func() -> void:
			var done := Game.turn_in_quest(qid)
			if not done.is_empty():
				Audio.play_sfx("ui_confirm", 0.05, 1.0)
				_note = "Reward paid: %d c." % int(done.get("paid", 0))
			_refresh())
		flow.add_child(turn)
		var cancel := UITheme.button("Abandon", 72)
		cancel.pressed.connect(func() -> void:
			Game.cancel_quest(qid)
			Audio.play_sfx("ui_back", 0.05, 0.6)
			_refresh())
		flow.add_child(cancel)
	else:
		var accept := UITheme.button("Accept", 72)
		accept.disabled = Game.active_quest_count() >= Game.quest_log_limit()
		var offer_title := String(q.get("title", ""))
		accept.pressed.connect(func() -> void:
			if Game.accept_quest(qid):
				Audio.play_sfx("ui_confirm", 0.05, 0.9)
				_note = "Accepted: %s" % offer_title
			_refresh())
		flow.add_child(accept)
	var sep := ColorRect.new()
	sep.color = Color(0.3, 0.26, 0.24, 0.4)
	sep.custom_minimum_size = Vector2(0, 1)
	box.add_child(sep)


func _commission_section(box: VBoxContainer) -> void:
	if Game.commissions.is_empty():
		return
	_add_row(box, "Guild commissions (walk-in board)", UITheme.GOLD)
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
					_note = "Commission complete."
			else:
				if Game.accept_commission(cid):
					Audio.play_sfx("ui_confirm", 0.05, 0.8)
					_note = "Commission accepted."
			_refresh())
		row.add_child(btn)


func _achievement_section(box: VBoxContainer) -> void:
	_add_row(box, "Achievements  %d/%d" % [Game.achievements.size(),
		QuestDB.ACHIEVEMENTS.size()], UITheme.GOLD)
	for a: Dictionary in QuestDB.ACHIEVEMENTS:
		var unlocked := Game.achievements.has(String(a["id"]))
		_add_row(box, "%s %s — %s" % ["[x]" if unlocked else "[ ]", String(a["name"]),
			String(a["desc"])], UITheme.GREEN if unlocked else UITheme.MUTED)


func _title_section(box: VBoxContainer) -> void:
	_add_row(box, "Titles", UITheme.GOLD)
	for t: Dictionary in QuestDB.TITLES:
		var id := String(t["id"])
		if not Game.title_unlocked(id):
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		box.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 1)
		row.add_child(info)
		info.add_child(UITheme.label(String(t["name"]), 8, UITheme.INK))
		info.add_child(UITheme.label("%s   %s" % [String(t["desc"]), String(t["bonus"])],
			8, UITheme.MUTED))
		var active := id == Game.active_title
		var btn := UITheme.button("Equipped" if active else "Equip", 78)
		btn.disabled = active
		btn.pressed.connect(func() -> void:
			Game.equip_title(id)
			_refresh())
		row.add_child(btn)


func _reputation_section(box: VBoxContainer) -> void:
	var parts: Array[String] = []
	for region: String in QuestDB.REGIONS:
		parts.append("%s %d" % [String(QuestDB.REGIONS[region]), Game.reputation_of(region)])
	_add_row(box, "Reputation: " + ", ".join(parts), UITheme.MUTED)
	_add_row(box, "Rival: %s — %d quests, renown %d, rank %s" % [
		String(Game.rival.get("name", "Rin")), int(Game.rival.get("quests", 0)),
		int(Game.rival.get("renown", 0)),
		QuestDB.rank_letter(Game.rival_rank())], UITheme.MUTED)
