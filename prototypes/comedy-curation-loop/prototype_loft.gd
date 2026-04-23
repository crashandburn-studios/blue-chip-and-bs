# PROTOTYPE - NOT FOR PRODUCTION
# Question: Does the comedy-curation loop (negotiate → acquire → place → show) feel satisfying and funny?
# Date: 2026-04-21
#
# Everything is hardcoded. No production architecture. One file, one scene.
# Run this, click Marcus, try all three negotiation paths.

extends Node2D

# ---------------------------------------------------------------------------
# State
# ---------------------------------------------------------------------------

enum Phase { EXPLORE, DIALOGUE, SHOW_RESULT }

var phase := Phase.EXPLORE
var current_beat_idx := 0
var inventory: Array[Dictionary] = []
var wall_slots: Array[Dictionary] = [{}, {}, {}]  # 3 slots, empty = {}
var has_special := false  # Marcus attending The Show

# ---------------------------------------------------------------------------
# Hardcoded content
# ---------------------------------------------------------------------------

const ARTIST := {
	"name": "Marcus V.",
	"description": "Painter. Talks about\nconsciousness.\nNeeds beer money.",
	"color": Color(0.72, 0.38, 0.14),
}

const ARTWORKS: Array[Dictionary] = [
	{
		"id": "beer_can",
		"title": "Untitled #7\n(Beer Can on Fire)",
		"quality": 2,
		"color": Color(0.85, 0.65, 0.15),
	},
	{
		"id": "bourgeois",
		"title": "The Bourgeois\nCondition (Study)",
		"quality": 3,
		"color": Color(0.28, 0.52, 0.75),
	},
	{
		"id": "yearning",
		"title": "Post-Industrial\nYearning #12",
		"quality": 1,
		"color": Color(0.48, 0.28, 0.48),
	},
]

# Dialogue tree: array index = beat ID
# choices: [{label, next}] — next == -1 means close dialogue
# acquire_ids: list of ARTWORKS ids to add to inventory
# acquire_all: true to take all three
# special: "marcus_at_show" for the trade deal
const DIALOGUE: Array[Dictionary] = [
	# 0 — Opening
	{
		"speaker": "Marcus",
		"text": "Marcus eyes you with the suspicion of a man who has been 'discovered' before.\n\n'Yeah?' He doesn't look up from his canvas.",
		"choices": [
			{"label": "A: 'Your work is genuinely important.'", "next": 1},
			{"label": "B: 'I can get you into my February show.'", "next": 2},
			{"label": "C: 'I'll pay two hundred bucks.'", "next": 3},
			{"label": "D: [Leave]", "next": -1},
		],
	},
	# 1 — Flattery
	{
		"speaker": "Marcus",
		"text": "'Important.'\n\nHe says the word like he's checking if it's counterfeit. Then he starts pulling canvases from behind the radiator.\n\n'Most people curate with their eyes closed. You actually looked.'",
		"choices": [
			{"label": "A: 'I want all three. No money.'", "next": 10},
			{"label": "B: 'Just the strongest piece.'", "next": 11},
			{"label": "C: [Walk away]", "next": -1},
		],
	},
	# 2 — Power move
	{
		"speaker": "Marcus",
		"text": "'February.' He puts down the brush. 'Which building?'\n\n'My loft. Bronx. Real people, no velvet rope.'\n\nA pause. He considers this with his entire body.",
		"choices": [
			{"label": "A: 'Three pieces — $200 each.'", "next": 12},
			{"label": "B: 'Best piece only, trade for wall space at the show.'", "next": 13},
			{"label": "C: [Not ready for this]", "next": -1},
		],
	},
	# 3 — Money
	{
		"speaker": "Marcus",
		"text": "He laughs. Not unkindly.\n\n'Two hundred. That's a Pathmark run and a MetroCard.' He wipes his hands on his jeans. 'Fine. But I'm getting a credit.'",
		"choices": [
			{"label": "A: Take all three — $200 each.", "next": 14},
			{"label": "B: '$150 and a show credit.' (better deal)", "next": 11},
			{"label": "C: [Never mind]", "next": -1},
		],
	},
	# 10 — Flattery: all three, free
	{
		"speaker": "Marcus",
		"text": "'You know what? Take them. All three. Just — don't hang them near the bathroom.'\n\nYou acquire: Untitled #7, The Bourgeois Condition, Post-Industrial Yearning #12.\n[Free]",
		"choices": [],
		"acquire_all": true,
	},
	# 11 — Best piece only (flattery or money renegotiate)
	{
		"speaker": "Marcus",
		"text": "'The strongest one.' He doesn't hesitate. 'Bourgeois Condition. It's the only one where I forgot what I was doing — which is when I actually do something.'\n\nYou acquire: The Bourgeois Condition (Study).",
		"choices": [],
		"acquire_ids": ["bourgeois"],
	},
	# 12 — Power move: three pieces paid
	{
		"speaker": "Marcus",
		"text": "'Six hundred total. You want a receipt?' He clearly finds this funny.\n\nYou acquire all three. $600 spent. Worth it? Ask the critics.",
		"choices": [],
		"acquire_all": true,
	},
	# 13 — Trade: best piece + Marcus attends
	{
		"speaker": "Marcus",
		"text": "'Wall space in February.' He considers. 'Okay. Best piece plus I come to the opening. Deal.'\n\nYou acquire: The Bourgeois Condition (Study).\nBonus: Marcus will appear at The Show.",
		"choices": [],
		"acquire_ids": ["bourgeois"],
		"special": "marcus_at_show",
	},
	# 14 — Money: three pieces paid
	{
		"speaker": "Marcus",
		"text": "'Six hundred.' He starts rolling canvases. You don't know if he owns anything to roll them with.\n\nYou acquire all three.",
		"choices": [],
		"acquire_all": true,
	},
]

const SHOW_OUTCOMES: Array[Dictionary] = [
	{
		"count": 1, "special": false,
		"headline": "INTIMATE. OR THIN.",
		"critic": "\"One piece. Bold choice. Incredibly bold.\nThe negative space is doing a LOT of work.\"\n— Z., who left after twenty minutes",
		"result": "Seven people came. Three were looking for a different address.\nThe piece sold.",
		"cash": 150, "rep": 1,
	},
	{
		"count": 1, "special": true,
		"headline": "INTIMATE. ARTIST PRESENT.",
		"critic": "\"One piece and the artist. Almost confrontational.\nI mean that as a compliment.\"\n— Someone's gallerist friend",
		"result": "Twelve people. Marcus argued about authenticity with himself\nin the corner for an hour. Three pieces sold from his studio later.",
		"cash": 280, "rep": 3,
	},
	{
		"count": 2, "special": false,
		"headline": "A DIALOGUE BETWEEN OBJECTS.",
		"critic": "\"There's a tension here. Between the pieces.\nOr possibly between you and your landlord. Hard to tell.\"\n— Unattributed, photocopied, left on your door",
		"result": "Twenty-two people. Someone brought wine nobody asked for.\nThe vibe was off in a good way.",
		"cash": 310, "rep": 3,
	},
	{
		"count": 2, "special": true,
		"headline": "A DIALOGUE. ARTIST PRESENT.",
		"critic": "\"Two works and the man who made them. Something about\nseeing him standing next to his own anxiety.\"\n— Said by a woman in a good coat",
		"result": "Thirty people. One collector asked Marcus to explain the work.\nHe did. For forty-five minutes. She bought it.",
		"cash": 490, "rep": 5,
	},
	{
		"count": 3, "special": false,
		"headline": "THE SHOW.",
		"critic": "\"This is either the beginning of something or the end of something.\nEither way, I'll be watching.\"\n— Photocopied zine review, left under three doors",
		"result": "Forty people. Someone's documentary filmmaker filmed it.\nMarcus showed up uninvited. This was somehow perfect.",
		"cash": 640, "rep": 6,
	},
	{
		"count": 3, "special": true,
		"headline": "THE SHOW. (ARTIST PRESENT)",
		"critic": "\"Marcus argued with someone about authenticity for forty-five minutes\nnear the beer and it was the best thing at an opening all year.\"\n— Photocopied, found in three mailboxes",
		"result": "Sixty people. Two fights (art-related). One sold to a collector\nwho said he 'didn't usually do this.' He absolutely does.",
		"cash": 950, "rep": 9,
	},
]

# ---------------------------------------------------------------------------
# UI nodes
# ---------------------------------------------------------------------------

var _dialogue_panel: Panel
var _dialogue_text: RichTextLabel
var _choice_btns: Array[Button] = []
var _wall_btns: Array[Button] = []
var _wall_labels: Array[Label] = []
var _wall_art_displays: Array[Panel] = []
var _inv_label: Label
var _status_label: Label
var _show_btn: Button
var _outcome_panel: Panel
var _outcome_text: RichTextLabel
var _restart_btn: Button
var _npc_btn: Button
var _placing_hint: Label
var _current_beat: Dictionary = {}

# ---------------------------------------------------------------------------
# Ready
# ---------------------------------------------------------------------------

func _ready() -> void:
	_build_ui()
	_refresh()


func _make_artwork_stylebox(fill: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_width_left = 6
	sb.border_width_right = 6
	sb.border_width_top = 6
	sb.border_width_bottom = 6
	sb.border_color = Color(0.86, 0.81, 0.67)   # cream frame
	return sb


func _make_opaque_stylebox(col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.border_width_top = 0
	sb.border_width_bottom = 0
	return sb


func _build_ui() -> void:
	# ── Decorative / background nodes go first.
	# ALL non-interactive nodes get MOUSE_FILTER_IGNORE so they never swallow clicks.

	# Background
	var bg := ColorRect.new()
	bg.color = Color(0.15, 0.12, 0.09)
	bg.size = Vector2(800, 600)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Proto banner
	var banner := Label.new()
	banner.text = "BLUE CHIP AND BULLSH*T  ·  PROTOTYPE  ·  comedy-curation loop"
	banner.position = Vector2(8, 6)
	banner.add_theme_color_override("font_color", Color(0.78, 0.63, 0.27))
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(banner)

	_status_label = Label.new()
	_status_label.position = Vector2(8, 26)
	_status_label.add_theme_color_override("font_color", Color(0.65, 0.65, 0.65))
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_status_label)

	# ── Loft wall area ───────────────────────────────────────────────────────
	var wall_bg := ColorRect.new()
	wall_bg.color = Color(0.22, 0.17, 0.13)
	wall_bg.position = Vector2(210, 50)
	wall_bg.size = Vector2(580, 300)
	wall_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wall_bg)

	var wall_lbl := Label.new()
	wall_lbl.text = "[ LOFT WALL ]"
	wall_lbl.position = Vector2(360, 54)
	wall_lbl.add_theme_color_override("font_color", Color(0.38, 0.30, 0.22))
	wall_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wall_lbl)

	# ── NPC visual (procedural avatar) ──────────────────────────────────────
	var marcus := Node2D.new()
	marcus.set_script(load("res://prototypes/comedy-curation-loop/prototype_marcus.gd"))
	marcus.position = Vector2(15, 55)
	add_child(marcus)

	var npc_name := Label.new()
	npc_name.text = ARTIST.name
	npc_name.position = Vector2(15, 290)
	npc_name.add_theme_color_override("font_color", Color(1, 1, 1))
	npc_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(npc_name)

	var npc_desc := Label.new()
	npc_desc.text = ARTIST.description
	npc_desc.position = Vector2(15, 310)
	npc_desc.size = Vector2(175, 70)
	npc_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	npc_desc.add_theme_color_override("font_color", Color(0.65, 0.65, 0.65))
	npc_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(npc_desc)

	# ── Inventory background and label (decorative) ──────────────────────────
	var inv_bg := ColorRect.new()
	inv_bg.color = Color(0.10, 0.08, 0.06)
	inv_bg.position = Vector2(0, 398)
	inv_bg.size = Vector2(800, 202)
	inv_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(inv_bg)

	_inv_label = Label.new()
	_inv_label.position = Vector2(10, 404)
	_inv_label.size = Vector2(780, 190)
	_inv_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_inv_label.add_theme_color_override("font_color", Color(0.82, 0.74, 0.50))
	_inv_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_inv_label)

	# ── Wall slot labels (decorative, under buttons) ─────────────────────────
	for i in 3:
		var lbl := Label.new()
		lbl.position = Vector2(228 + i * 180, 296)
		lbl.size = Vector2(150, 54)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		lbl.add_theme_color_override("font_color", Color(0.9, 0.82, 0.56))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.visible = false
		add_child(lbl)
		_wall_labels.append(lbl)

	# ── Artwork display panels (framed painting placeholder, decorative) ──────
	for i in 3:
		var frame := Panel.new()
		frame.position = Vector2(228 + i * 180, 78)
		frame.size = Vector2(149, 186)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.visible = false
		add_child(frame)
		_wall_art_displays.append(frame)

	# ── Placing hint (decorative) ─────────────────────────────────────────────
	_placing_hint = Label.new()
	_placing_hint.text = "↑  Click a wall slot to hang"
	_placing_hint.position = Vector2(210, 358)
	_placing_hint.add_theme_color_override("font_color", Color(0.88, 0.76, 0.28))
	_placing_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_placing_hint.visible = false
	add_child(_placing_hint)

	# ── Interactive nodes — added after all decorative nodes ─────────────────
	# Wall slot buttons
	for i in 3:
		var btn := Button.new()
		btn.position = Vector2(225 + i * 180, 75)
		btn.size = Vector2(155, 220)
		btn.disabled = true
		btn.pressed.connect(_on_wall_slot.bind(i))
		add_child(btn)
		_wall_btns.append(btn)

	# NPC button (transparent, sits over the NPC rect)
	_npc_btn = Button.new()
	_npc_btn.position = Vector2(15, 55)
	_npc_btn.size = Vector2(175, 230)
	_npc_btn.flat = true
	_npc_btn.pressed.connect(_on_npc_clicked)
	add_child(_npc_btn)

	# Show button
	_show_btn = Button.new()
	_show_btn.text = "HOST THE SHOW"
	_show_btn.position = Vector2(590, 355)
	_show_btn.size = Vector2(200, 38)
	_show_btn.disabled = true
	_show_btn.pressed.connect(_on_show_pressed)
	add_child(_show_btn)

	# ── Dialogue panel — opaque, covers inventory zone ────────────────────────
	_dialogue_panel = Panel.new()
	_dialogue_panel.position = Vector2(0, 398)
	_dialogue_panel.size = Vector2(800, 202)
	_dialogue_panel.add_theme_stylebox_override("panel", _make_opaque_stylebox(Color(0.10, 0.08, 0.07)))
	_dialogue_panel.visible = false
	add_child(_dialogue_panel)

	_dialogue_text = RichTextLabel.new()
	_dialogue_text.position = Vector2(10, 402)
	_dialogue_text.size = Vector2(780, 76)
	_dialogue_text.bbcode_enabled = true
	_dialogue_text.scroll_active = false
	_dialogue_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogue_text.add_theme_color_override("default_color", Color(0.90, 0.87, 0.76))
	add_child(_dialogue_text)

	# 4 choice buttons — 24px × 4 at 27px pitch = 108px → y=480..588 (within 600) ✓
	for i in 4:
		var btn := Button.new()
		btn.position = Vector2(10, 480 + i * 27)
		btn.size = Vector2(780, 24)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(_on_choice.bind(i))
		btn.visible = false
		add_child(btn)
		_choice_btns.append(btn)

	# ── Outcome panel — opaque overlay, full scene coverage ───────────────────
	_outcome_panel = Panel.new()
	_outcome_panel.position = Vector2(60, 40)
	_outcome_panel.size = Vector2(680, 480)
	_outcome_panel.add_theme_stylebox_override("panel", _make_opaque_stylebox(Color(0.12, 0.09, 0.07)))
	_outcome_panel.visible = false
	add_child(_outcome_panel)

	_outcome_text = RichTextLabel.new()
	_outcome_text.position = Vector2(72, 50)
	_outcome_text.size = Vector2(656, 410)
	_outcome_text.bbcode_enabled = true
	_outcome_text.scroll_active = true
	_outcome_text.mouse_filter = Control.MOUSE_FILTER_PASS
	_outcome_text.add_theme_color_override("default_color", Color(0.90, 0.87, 0.76))
	_outcome_text.visible = false
	add_child(_outcome_text)

	# Restart button — hidden until outcome is shown
	_restart_btn = Button.new()
	_restart_btn.text = "[ RESTART — TRY ANOTHER PATH ]"
	_restart_btn.position = Vector2(240, 498)
	_restart_btn.size = Vector2(320, 32)
	_restart_btn.visible = false
	_restart_btn.pressed.connect(func(): get_tree().reload_current_scene())
	add_child(_restart_btn)


# ---------------------------------------------------------------------------
# Event handlers
# ---------------------------------------------------------------------------

func _on_npc_clicked() -> void:
	if phase != Phase.EXPLORE:
		return
	phase = Phase.DIALOGUE
	_inv_label.visible = false
	_show_beat(0)


func _on_choice(idx: int) -> void:
	if _current_beat.is_empty():
		return

	if _current_beat.get("_is_terminal", false):
		_close_dialogue()
		return

	var choices: Array = _current_beat.get("choices", [])
	if idx >= choices.size():
		return

	var next: int = choices[idx].next
	if next == -1:
		_close_dialogue()
	else:
		_show_beat(next)


func _show_beat(beat_idx: int) -> void:
	# Map beat_idx to DIALOGUE array index
	# Beats 0-3 map directly; beats 10-14 map to indices 4-8
	var arr_idx := beat_idx if beat_idx < 10 else (beat_idx - 10 + 4)
	if arr_idx >= DIALOGUE.size():
		_close_dialogue()
		return

	_current_beat = DIALOGUE[arr_idx].duplicate()
	_dialogue_panel.visible = true
	_dialogue_text.visible = true

	_dialogue_text.clear()
	_dialogue_text.append_text("[b]%s:[/b]  %s" % [_current_beat.speaker, _current_beat.text])

	for btn in _choice_btns:
		btn.visible = false

	var choices: Array = _current_beat.get("choices", [])

	if choices.is_empty():
		# Terminal beat — process acquisition
		_acquire_from_beat(_current_beat)
		_current_beat["_is_terminal"] = true
		_choice_btns[0].text = "[Continue]"
		_choice_btns[0].visible = true
	else:
		_current_beat.erase("_is_terminal")
		for i in choices.size():
			_choice_btns[i].text = choices[i].label
			_choice_btns[i].visible = true


func _acquire_from_beat(beat: Dictionary) -> void:
	if beat.get("acquire_all", false):
		for art in ARTWORKS:
			if not _in_inventory(art.id):
				inventory.append(art.duplicate())
	elif beat.has("acquire_ids"):
		for art_id: String in beat.acquire_ids:
			if not _in_inventory(art_id):
				for art in ARTWORKS:
					if art.id == art_id:
						inventory.append(art.duplicate())
						break

	if beat.get("special", "") == "marcus_at_show":
		has_special = true

	_refresh()


func _close_dialogue() -> void:
	_dialogue_panel.visible = false
	_dialogue_text.visible = false
	for btn in _choice_btns:
		btn.visible = false
	_inv_label.visible = true
	_current_beat = {}
	phase = Phase.EXPLORE
	_refresh()


func _on_wall_slot(slot_idx: int) -> void:
	if inventory.is_empty():
		return
	# Find first unplaced artwork
	for art in inventory:
		if not _on_wall(art.id):
			wall_slots[slot_idx] = art
			_placing_hint.visible = false
			_refresh()
			return


func _on_show_pressed() -> void:
	var placed := _placed_count()
	if placed == 0:
		return
	phase = Phase.SHOW_RESULT
	_show_outcome(placed)


# ---------------------------------------------------------------------------
# Show outcome
# ---------------------------------------------------------------------------

func _show_outcome(placed: int) -> void:
	_dialogue_panel.visible = false

	# Find matching outcome
	var outcome := _find_outcome(placed, has_special)

	var hung: Array[String] = []
	for slot in wall_slots:
		if not slot.is_empty():
			hung.append(slot.title.replace("\n", " "))

	var t := ""
	t += "[color=#C8820A][b]── THE SHOW ──[/b][/color]\n\n"
	t += "[b]%s[/b]\n\n" % outcome.headline
	t += "[i]On the wall:[/i] %s\n" % "  /  ".join(hung)
	if has_special:
		t += "[color=#78a878]Marcus V. is present.[/color]\n"
	t += "\n"
	t += "[color=#888888]%s[/color]\n\n" % outcome.critic
	t += "%s\n\n" % outcome.result
	t += "[color=#C8820A]Cash: +$%d   Reputation: +%d[/color]\n\n" % [outcome.cash, outcome.rep]
	t += "[color=#444444]── PROTOTYPE END  ·  restart to try a different path ──[/color]"

	_outcome_text.clear()
	_outcome_text.append_text(t)

	_outcome_panel.modulate.a = 0.0
	_outcome_panel.visible = true
	_outcome_text.modulate.a = 0.0
	_outcome_text.visible = true
	_restart_btn.modulate.a = 0.0
	_restart_btn.visible = true
	var tw := create_tween()
	tw.tween_property(_outcome_panel, "modulate:a", 1.0, 0.4)
	tw.parallel().tween_property(_outcome_text, "modulate:a", 1.0, 0.4)
	tw.tween_property(_restart_btn, "modulate:a", 1.0, 0.3)


func _find_outcome(count: int, special: bool) -> Dictionary:
	for o in SHOW_OUTCOMES:
		if o.count == count and o.special == special:
			return o
	# Fallback: match count only
	for o in SHOW_OUTCOMES:
		if o.count == count:
			return o
	return SHOW_OUTCOMES[SHOW_OUTCOMES.size() - 1]


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _in_inventory(art_id: String) -> bool:
	return inventory.any(func(a): return a.id == art_id)


func _on_wall(art_id: String) -> bool:
	return wall_slots.any(func(s): return s.get("id", "") == art_id)


func _placed_count() -> int:
	return wall_slots.filter(func(s): return not s.is_empty()).size()


# ---------------------------------------------------------------------------
# Refresh all UI
# ---------------------------------------------------------------------------

func _refresh() -> void:
	_update_status()
	_update_wall_display()
	_update_inventory_display()
	_update_placing_hint()
	_show_btn.disabled = _placed_count() == 0 or phase == Phase.SHOW_RESULT


func _update_status() -> void:
	var inv_n := inventory.size()
	var placed_n := _placed_count()
	var npc_hint := "Click Marcus to negotiate." if inventory.is_empty() else "Select wall slots to hang artwork."
	_status_label.text = "Inventory: %d piece(s)  ·  On wall: %d / 3  ·  %s" % [inv_n, placed_n, npc_hint]


func _update_wall_display() -> void:
	var has_unplaced := inventory.any(func(a): return not _on_wall(a.id))
	for i in 3:
		var slot: Dictionary = wall_slots[i]
		if slot.is_empty():
			_wall_btns[i].disabled = not has_unplaced
			_wall_btns[i].flat = false
			_wall_btns[i].self_modulate = Color.WHITE
			_wall_btns[i].text = "[ slot %d\nempty ]" % (i + 1)
			_wall_art_displays[i].visible = false
			_wall_labels[i].visible = false
		else:
			_wall_btns[i].disabled = true
			_wall_btns[i].flat = true
			_wall_btns[i].text = ""
			_wall_art_displays[i].add_theme_stylebox_override("panel", _make_artwork_stylebox(slot.color))
			_wall_art_displays[i].visible = true
			_wall_labels[i].text = slot.title
			_wall_labels[i].visible = true


func _update_inventory_display() -> void:
	if inventory.is_empty():
		_inv_label.text = "INVENTORY: empty\n\nClick Marcus (left side) to negotiate."
		return
	var lines: Array[String] = ["INVENTORY — click an empty wall slot above to hang a piece:"]
	for art in inventory:
		var placed_str := "  [on wall]" if _on_wall(art.id) else ""
		lines.append("  · %s  (quality: %d)%s" % [art.title.replace("\n", " "), art.quality, placed_str])
	if has_special:
		lines.append("\n  ★ Marcus V. will attend The Show.")
	_inv_label.text = "\n".join(lines)


func _update_placing_hint() -> void:
	var has_unplaced := inventory.any(func(a): return not _on_wall(a.id))
	_placing_hint.visible = has_unplaced and _placed_count() < 3
