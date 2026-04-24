# PROTOTYPE - NOT FOR PRODUCTION
# Question: Does dialogue that remembers choices and closes options feel meaningfully different from a flat tree?
# Date: 2026-04-23
#
# One artist (Marcus V.), three sessions, trust variable visible at all times.
# Locked options shown greyed-out with the reason. S3 deal determined by accumulated state.
# Restart to try a different path.

extends Node2D

# ---------------------------------------------------------------------------
# State
# ---------------------------------------------------------------------------
var trust: int = 40
var flags := {
	"flattery_used": false,
	"direct_used": false,
	"money_first": false,
	"coffee_offered": false,
	"insider_unlocked": false,
	"studio_visit_requested": false,
	"s1_done": false,
	"s2_done": false,
	"s3_done": false,
}
var history: Array[String] = []

enum Phase { SPLASH, LOBBY, DIALOGUE }
var phase := Phase.LOBBY
var active_beats: Array = []
var active_session_idx: int = -1
var active_beat_idx: int = 0

# ---------------------------------------------------------------------------
# Layout constants
# ---------------------------------------------------------------------------
const LW  := 190   # left sidebar width
const BX  := 195   # main area x
const BW  := 600   # main area width
const BH  := 48    # choice button height
const BG  := 1     # gap between buttons

# ---------------------------------------------------------------------------
# UI node references
# ---------------------------------------------------------------------------
var _trust_label: Label
var _trust_fill: ColorRect
var _history_label: RichTextLabel
var _flags_label: Label
var _dialogue_text: RichTextLabel
var _choice_btns: Array[Button] = []
var _session_btns: Array[Button] = []
var _status_label: Label
var _restart_btn: Button
var _splash_layer: CanvasLayer = null

# ---------------------------------------------------------------------------
# _ready
# ---------------------------------------------------------------------------
func _ready() -> void:
	_build_ui()
	_build_splash()
	_refresh()


# ---------------------------------------------------------------------------
# Splash screen
# ---------------------------------------------------------------------------
func _build_splash() -> void:
	phase = Phase.SPLASH
	_splash_layer = CanvasLayer.new()
	_splash_layer.layer = 10
	add_child(_splash_layer)

	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.size = Vector2(800, 600)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash_layer.add_child(bg)

	var poster := TextureRect.new()
	poster.texture = load("res://assets/game-poster.webp")
	poster.position = Vector2(0, 0)
	poster.size = Vector2(800, 600)
	poster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	poster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	poster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash_layer.add_child(poster)

	var hint := Label.new()
	hint.text = "— CLICK OR PRESS ANY KEY TO BEGIN —"
	hint.position = Vector2(0, 572)
	hint.size = Vector2(800, 22)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color(0.78, 0.63, 0.27, 0.8))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash_layer.add_child(hint)


func _dismiss_splash() -> void:
	if _splash_layer:
		_splash_layer.queue_free()
		_splash_layer = null
	phase = Phase.LOBBY


func _unhandled_input(event: InputEvent) -> void:
	if phase != Phase.SPLASH:
		return
	if event is InputEventMouseButton and event.pressed:
		_dismiss_splash()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		_dismiss_splash()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------------------
# UI construction — all nodes generated from code
# ---------------------------------------------------------------------------
func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.13, 0.10, 0.08)
	bg.size = Vector2(800, 600)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var sidebar_bg := ColorRect.new()
	sidebar_bg.color = Color(0.09, 0.07, 0.06)
	sidebar_bg.size = Vector2(LW, 600)
	sidebar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sidebar_bg)

	var div := ColorRect.new()
	div.color = Color(0.28, 0.20, 0.13)
	div.position = Vector2(LW, 0)
	div.size = Vector2(2, 600)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(div)

	_make_label("BLUE CHIP AND BULLSH*T  ·  PROTOTYPE  ·  artist-dialogue",
			Vector2(BX, 6), Color(0.78, 0.63, 0.27))

	_make_label("MARCUS V.\nPainter / Bronx, 1988",
			Vector2(8, 38), Color(0.9, 0.82, 0.56), Vector2(LW - 16, 44))

	_trust_label = _make_label("Trust: 40 / 100", Vector2(8, 90), Color(0.85, 0.72, 0.2))

	var trust_bg := ColorRect.new()
	trust_bg.color = Color(0.18, 0.14, 0.10)
	trust_bg.position = Vector2(8, 110)
	trust_bg.size = Vector2(LW - 16, 10)
	trust_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(trust_bg)

	_trust_fill = ColorRect.new()
	_trust_fill.color = Color(0.85, 0.72, 0.2)
	_trust_fill.position = Vector2(8, 110)
	_trust_fill.size = Vector2(0, 10)
	_trust_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_trust_fill)

	_make_label("── CHOICES ──", Vector2(8, 128), Color(0.45, 0.45, 0.45))

	_history_label = RichTextLabel.new()
	_history_label.position = Vector2(5, 146)
	_history_label.size = Vector2(LW - 10, 248)
	_history_label.bbcode_enabled = true
	_history_label.scroll_active = false
	_history_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_history_label.add_theme_color_override("default_color", Color(0.68, 0.60, 0.42))
	_history_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_history_label)

	_make_label("── FLAGS ──", Vector2(8, 400), Color(0.45, 0.45, 0.45))

	_flags_label = _make_label("", Vector2(8, 418), Color(0.52, 0.52, 0.52), Vector2(LW - 16, 175))
	_flags_label.autowrap_mode = TextServer.AUTOWRAP_WORD

	_dialogue_text = RichTextLabel.new()
	_dialogue_text.position = Vector2(BX, 28)
	_dialogue_text.size = Vector2(BW, 155)
	_dialogue_text.bbcode_enabled = true
	_dialogue_text.scroll_active = true
	_dialogue_text.add_theme_color_override("default_color", Color(0.90, 0.87, 0.76))
	_dialogue_text.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_dialogue_text)

	for i in 6:
		var btn := Button.new()
		btn.position = Vector2(BX, 190 + i * (BH + BG))
		btn.size = Vector2(BW, BH)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD
		btn.pressed.connect(_on_choice.bind(i))
		btn.visible = false
		add_child(btn)
		_choice_btns.append(btn)

	_status_label = _make_label("", Vector2(BX, 490), Color(0.45, 0.45, 0.45))

	var s_labels := [
		"SESSION 1\nFirst Meeting",
		"SESSION 2\nSecond Visit",
		"SESSION 3\nThe Deal",
	]
	for i in 3:
		var btn := Button.new()
		btn.position = Vector2(BX + i * 200, 506)
		btn.size = Vector2(196, 46)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD
		btn.text = s_labels[i]
		btn.pressed.connect(_start_session.bind(i))
		add_child(btn)
		_session_btns.append(btn)

	_restart_btn = Button.new()
	_restart_btn.text = "[ RESTART — TRY A DIFFERENT PATH ]"
	_restart_btn.position = Vector2(BX + 100, 562)
	_restart_btn.size = Vector2(400, 30)
	_restart_btn.visible = false
	_restart_btn.pressed.connect(func(): get_tree().reload_current_scene())
	add_child(_restart_btn)

	_dialogue_text.clear()
	_dialogue_text.append_text(
		"[color=#888888][i]Choose a session below to begin.\n\nRun each session in order. Watch the trust meter and flag list on the left — they determine what will be available to you later.[/i][/color]"
	)


func _make_label(text: String, pos: Vector2, color: Color, sz: Vector2 = Vector2.ZERO) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos
	if sz != Vector2.ZERO:
		lbl.size = sz
	lbl.add_theme_color_override("font_color", color)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lbl)
	return lbl


# ---------------------------------------------------------------------------
# Session management
# ---------------------------------------------------------------------------
func _start_session(idx: int) -> void:
	if phase == Phase.DIALOGUE or phase == Phase.SPLASH:
		return
	match idx:
		0:
			if flags["s1_done"]:
				return
			active_beats = _build_s1()
		1:
			if not flags["s1_done"] or flags["s2_done"]:
				return
			active_beats = _build_s2()
		2:
			if not flags["s2_done"] or flags["s3_done"]:
				return
			active_beats = _build_s3()
	active_session_idx = idx
	active_beat_idx = 0
	phase = Phase.DIALOGUE
	_show_current_beat()
	_refresh()


func _show_current_beat() -> void:
	if active_beat_idx >= active_beats.size():
		_end_session()
		return

	var beat: Dictionary = active_beats[active_beat_idx]
	_dialogue_text.clear()
	_dialogue_text.append_text("[b]%s:[/b]\n\n%s" % [beat.get("speaker", ""), beat.get("text", "")])

	for btn in _choice_btns:
		btn.visible = false

	var choices: Array = beat.get("choices", [])
	if choices.is_empty():
		_choice_btns[0].text = "[ Continue ]"
		_choice_btns[0].disabled = false
		_choice_btns[0].modulate = Color.WHITE
		_choice_btns[0].visible = true
	else:
		for i in choices.size():
			var c: Dictionary = choices[i]
			var lock_fn = c.get("locked_if")
			var is_locked: bool = lock_fn != null and lock_fn.call()
			var btn := _choice_btns[i]
			if is_locked:
				btn.text = c.get("label", "") + "\n  → " + c.get("lock_reason", "locked")
				btn.disabled = true
				btn.modulate = Color(0.45, 0.45, 0.45, 0.7)
			else:
				btn.text = c.get("label", "")
				btn.disabled = false
				btn.modulate = Color.WHITE
			btn.visible = true


func _on_choice(idx: int) -> void:
	if active_beat_idx >= active_beats.size():
		return
	var beat: Dictionary = active_beats[active_beat_idx]
	var choices: Array = beat.get("choices", [])

	if choices.is_empty():
		active_beat_idx += 1
		if active_beat_idx >= active_beats.size():
			_end_session()
		else:
			_show_current_beat()
		return

	if idx >= choices.size():
		return
	var c: Dictionary = choices[idx]
	var lock_fn = c.get("locked_if")
	if lock_fn != null and lock_fn.call():
		return

	var effect = c.get("effect")
	if effect != null:
		effect.call()

	var goto_idx: int = c.get("goto", -1)
	if goto_idx >= 0 and goto_idx < active_beats.size():
		active_beat_idx = goto_idx
		_show_current_beat()
	else:
		_end_session()
	_refresh()


func _end_session() -> void:
	match active_session_idx:
		0: flags["s1_done"] = true
		1: flags["s2_done"] = true
		2: flags["s3_done"] = true

	phase = Phase.LOBBY
	active_beats = []
	active_session_idx = -1
	active_beat_idx = 0

	for btn in _choice_btns:
		btn.visible = false

	if flags["s3_done"]:
		_restart_btn.visible = true
		_dialogue_text.clear()
		_dialogue_text.append_text(
			"[color=#888888][i]Prototype complete. Restart to try a different path.[/i][/color]"
		)
	else:
		_dialogue_text.clear()
		_dialogue_text.append_text(
			"[color=#888888][i]Session ended. Choose the next session below.[/i][/color]"
		)
	_refresh()


# ---------------------------------------------------------------------------
# Trust helper
# ---------------------------------------------------------------------------
func _apply(delta: int, flag_key: String, log_entry: String) -> void:
	trust = clamp(trust + delta, 0, 100)
	if not flag_key.is_empty():
		flags[flag_key] = true
	var delta_str := "+%d" % delta if delta >= 0 else str(delta)
	history.append("%s [%s → %d]" % [log_entry, delta_str, trust])
	_refresh()


# ---------------------------------------------------------------------------
# Dialogue data — built on demand so trust/flags are current at session start
# ---------------------------------------------------------------------------
func _build_s1() -> Array:
	return [
		{
			"speaker": "Marcus V.",
			"text": "Marcus is mixing paint. He doesn't look up.\n\n'Yeah?'",
			"choices": [
				{
					"label": "A: 'I've been watching your texture pieces develop. There's something happening there.'",
					"effect": func(): _apply(15, "flattery_used", "Opened with genuine observation (+15)"),
					"locked_if": null, "lock_reason": "", "goto": 1,
				},
				{
					"label": "B: 'I curate shows out of a loft in the Bronx. I want to talk about February.'",
					"effect": func(): _apply(5, "direct_used", "Opened direct/professional (+5)"),
					"locked_if": null, "lock_reason": "", "goto": 2,
				},
				{
					"label": "C: 'What's your asking price for the large canvas?'",
					"effect": func(): _apply(-10, "money_first", "Led with money, no context (-10)"),
					"locked_if": null, "lock_reason": "", "goto": 3,
				},
				{
					"label": "D: 'I brought coffee.'",
					"effect": func(): _apply(3, "coffee_offered", "Brought coffee — small gesture (+3)"),
					"locked_if": null, "lock_reason": "", "goto": 4,
				},
			],
		},
		# 1 — flattery
		{
			"speaker": "Marcus V.",
			"text": "'Important.'\n\nHe says the word like he's checking if it's counterfeit. A pause.\n\n'Most people curate with their eyes closed. You actually looked.'\n\nHe wipes his hands. 'Come back when you know what you want.'",
			"choices": [],
		},
		# 2 — direct
		{
			"speaker": "Marcus V.",
			"text": "'The Bronx.' He puts down the brush. 'Which block?'\n\nNot being difficult. Actually asking.\n\n'Come back. I want to think about it.'",
			"choices": [],
		},
		# 3 — money first
		{
			"speaker": "Marcus V.",
			"text": "A long pause. He keeps mixing.\n\n'You come into someone's studio and open with a price.' Not angry. Just noting it. 'Okay.'\n\n'The large canvas isn't for sale. Come back when you want a different conversation.'",
			"choices": [],
		},
		# 4 — coffee
		{
			"speaker": "Marcus V.",
			"text": "He takes the cup without looking up.\n\nPaint sounds.\n\n'Thanks.'\n\nNot a breakthrough. But not nothing.",
			"choices": [],
		},
	]


func _build_s2() -> Array:
	return [
		{
			"speaker": "Marcus V.",
			"text": "He's working on something larger. He glances up when you walk in.\n\n'You came back.'",
			"choices": [
				{
					"label": "A: 'I meant what I said about the texture work. I've been thinking about it since.'",
					"effect": func(): _apply(10, "", "Followed up on the flattery — it landed (+10)"),
					"locked_if": func(): return not flags["flattery_used"],
					"lock_reason": "LOCKED — you didn't go that route in session 1",
					"goto": 1,
				},
				{
					"label": "B: 'I've firmed up the February slot. Three weeks. Good wall space.'",
					"effect": func(): _apply(8, "", "Made the show offer concrete (+8)"),
					"locked_if": func(): return not flags["direct_used"],
					"lock_reason": "LOCKED — you never mentioned a show in session 1",
					"goto": 2,
				},
				{
					"label": "C: 'I led with money last time. That was wrong.'",
					"effect": func(): _apply(5, "", "Acknowledged the mistake (+5)"),
					"locked_if": func(): return not flags["money_first"],
					"lock_reason": "LOCKED — you didn't lead with money in session 1",
					"goto": 3,
				},
				{
					"label": "D: 'I've heard you've got pieces not everyone's seen.'",
					"effect": func(): _apply(15, "insider_unlocked", "Asked about hidden work — insider path opened (+15)"),
					"locked_if": func(): return trust < 55,
					"lock_reason": "LOCKED — trust too low (need 55, have %d)" % trust,
					"goto": 4,
				},
				{
					"label": "E: 'Can I bring a few collectors by the studio sometime?'",
					"effect": func(): _apply(10, "studio_visit_requested", "Requested studio access (+10)"),
					"locked_if": func(): return flags["money_first"] and trust < 40,
					"lock_reason": "LOCKED — studio isn't open after you led with price (trust too low)",
					"goto": 5,
				},
				{
					"label": "F: 'What are you working on?'",
					"effect": func(): _apply(5, "", "Asked about new work (+5)"),
					"locked_if": null, "lock_reason": "", "goto": 6,
				},
			],
		},
		# 1 — flattery follow-up
		{
			"speaker": "Marcus V.",
			"text": "He stops. Actually stops.\n\n'You know what's in those pieces. You're not guessing.'\n\nSomething shifts in his posture.\n\n'Come by Thursday. I want to show you something before it's finished.'",
			"choices": [],
		},
		# 2 — show concrete
		{
			"speaker": "Marcus V.",
			"text": "'Three weeks.' He does the math in his head.\n\n'Who else is in it?'\n\n'No one yet. I want the space to be yours first.'\n\nA long beat. He nods once. Not a yes — but it's close.",
			"choices": [],
		},
		# 3 — money apology
		{
			"speaker": "Marcus V.",
			"text": "He doesn't say anything for a moment.\n\n'Yeah.'\n\n'People lead with price because they're scared of the work. I get it.' He shrugs. 'So. What do you actually want to talk about?'",
			"choices": [],
		},
		# 4 — insider
		{
			"speaker": "Marcus V.",
			"text": "He looks at you. Long.\n\n'Who told you that.'\n\nNot a question. An assessment.\n\n'Nobody. Just — the way you talk about what's on the wall versus what you're working on. There's a gap.'\n\nAnother pause.\n\n'Thursday. There's a piece I haven't shown anyone. Come then.'",
			"choices": [],
		},
		# 5 — studio visit
		{
			"speaker": "Marcus V.",
			"text": "'Collectors.' He says it like a weather forecast.\n\n'Yeah, fine. But I'm not performing. They see what's here and they decide or they don't.'\n\n'That's exactly right,' you say.\n\nHe almost smiles.",
			"choices": [],
		},
		# 6 — new work
		{
			"speaker": "Marcus V.",
			"text": "He looks at the large canvas.\n\n'Something bigger. I don't know what it is yet. That's the only interesting part.'\n\nHe goes back to mixing.\n\n'You can stay if you want. Just don't talk while I'm working.'",
			"choices": [],
		},
	]


func _build_s3() -> Array:
	var t := trust
	var deal_text := ""
	var notes: Array[String] = []
	var locked_notes: Array[String] = []

	if t >= 71:
		deal_text = "'Three pieces. February rate — you know what that means.'\n\nA pause.\n\n'And I'll be there opening night.'"
		notes.append("✓ trust ≥ 71 → full deal: 3 pieces + Marcus attends The Show")
		if flags["insider_unlocked"]:
			deal_text += "\n\nHe crosses to the back wall and turns a canvas around.\n\n'Plus the piece nobody's seen. It goes in the show.'"
			notes.append("✓ insider_unlocked → bonus piece included")
		else:
			locked_notes.append("✗ Insider path never opened — bonus piece unavailable\n     (unlock: ask option D in S2, requires trust ≥ 55 entering S2)")
	elif t >= 51:
		deal_text = "'Three pieces. February rate.'\n\nHe says it quickly, like it was already decided.\n\n[Deal: 3 pieces, discounted rate]"
		notes.append("✓ trust 51–70 → three pieces at discounted rate")
		notes.append("✗ trust < 71 → Marcus won't commit to attending the opening")
		if flags["insider_unlocked"]:
			locked_notes.append("✗ Insider piece available but needs trust ≥ 71 at show level — not included")
		else:
			locked_notes.append("✗ Insider path never opened — bonus piece unavailable")
	elif t >= 31:
		deal_text = "'Two pieces. Standard rate. You know the work so I'll skip the pitch.'\n\nHe looks at you levelly.\n\n[Deal: 2 pieces, full price]"
		notes.append("✓ trust 31–50 → two pieces at standard rate")
		notes.append("✗ trust < 51 → couldn't unlock third piece or the discount")
		if flags["money_first"]:
			notes.append("⚠ money_first flag active — surfaced here: 'no one-sided price conversations this time'")
		locked_notes.append("✗ Marcus attending: requires trust ≥ 71")
	else:
		deal_text = "'One piece.' He's not unkind about it.\n\n'The small one. Full price. We don't know each other well enough yet.'\n\n[Deal: 1 piece, full price]"
		notes.append("✗ trust < 31 → minimum deal only")
		if flags["money_first"]:
			notes.append("⚠ money_first flag — ceiling limited: 'come in and look at the work before you talk numbers'")
		locked_notes.append("✗ More pieces: requires trust ≥ 31")
		locked_notes.append("✗ Marcus attending: requires trust ≥ 71")

	if flags["money_first"] and trust < 40 and not flags["studio_visit_requested"]:
		locked_notes.append("✗ Studio visit blocked — would have added +10 trust toward a better deal")
	if not flags["insider_unlocked"] and trust >= 55:
		locked_notes.append("✗ Insider option D was available in S2 but not chosen — +15 trust + bonus piece missed")

	var summary := "\n\n[color=#888888]── How your choices shaped this:[/color]\n" + "\n".join(notes)
	if locked_notes.size() > 0:
		summary += "\n\n[color=#888888]── What stayed locked:[/color]\n" + "\n".join(locked_notes)

	return [
		{
			"speaker": "Marcus V.",
			"text": "He's cleared space on the worktable. Three pieces lean against the wall.\n\n'Okay.' He faces you. 'Let's talk about the show.'",
			"choices": [
				{
					"label": "[ Hear the deal → ]",
					"effect": null, "locked_if": null, "lock_reason": "", "goto": 1,
				},
			],
		},
		{
			"speaker": "The deal.",
			"text": deal_text + summary,
			"choices": [],
		},
	]


# ---------------------------------------------------------------------------
# Refresh
# ---------------------------------------------------------------------------
func _refresh() -> void:
	_update_trust()
	_update_history()
	_update_flags()
	_update_session_buttons()


func _update_trust() -> void:
	var t := trust
	var c: Color
	if t >= 65:
		c = Color(0.30, 0.75, 0.30)
	elif t >= 40:
		c = Color(0.85, 0.72, 0.20)
	else:
		c = Color(0.80, 0.28, 0.18)
	_trust_label.text = "Trust: %d / 100" % t
	_trust_label.add_theme_color_override("font_color", c)
	_trust_fill.color = c
	_trust_fill.size.x = (t / 100.0) * (LW - 16)


func _update_history() -> void:
	_history_label.clear()
	for entry in history:
		_history_label.append_text("· %s\n" % entry)


func _update_flags() -> void:
	var shown := ["flattery_used", "direct_used", "money_first", "coffee_offered",
				  "insider_unlocked", "studio_visit_requested"]
	var lines: Array[String] = []
	for f in shown:
		lines.append(("%s %s" % ["✓" if flags[f] else "✗", f]))
	_flags_label.text = "\n".join(lines)


func _update_session_buttons() -> void:
	var labels := [
		"SESSION 1\nFirst Meeting",
		"SESSION 2\nSecond Visit",
		"SESSION 3\nThe Deal",
	]
	var done_keys := ["s1_done", "s2_done", "s3_done"]
	var unlock_keys: Array = [null, "s1_done", "s2_done"]

	for i in 3:
		var btn := _session_btns[i]
		var is_done: bool = flags[done_keys[i]]
		var is_unlocked: bool = unlock_keys[i] == null or flags[unlock_keys[i]]
		var is_active: bool = active_session_idx == i

		if is_done:
			btn.text = labels[i] + "\n[DONE]"
			btn.disabled = true
			btn.modulate = Color(0.48, 0.48, 0.48)
		elif not is_unlocked:
			btn.text = labels[i] + "\n[locked]"
			btn.disabled = true
			btn.modulate = Color(0.35, 0.35, 0.35)
		elif is_active:
			btn.text = labels[i] + "\n[active]"
			btn.disabled = true
			btn.modulate = Color(0.9, 0.75, 0.3)
		elif phase == Phase.DIALOGUE:
			btn.text = labels[i]
			btn.disabled = true
			btn.modulate = Color(0.7, 0.7, 0.7)
		else:
			btn.text = labels[i]
			btn.disabled = false
			btn.modulate = Color.WHITE