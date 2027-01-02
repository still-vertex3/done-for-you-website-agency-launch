class_name NightNotes
extends Notes
## The same paper note, for the night lamp. It borrows every line and step the
## two repairs share, and adds the frost.

@export var cloth: FrostCloth

const NIGHT_LINES := {
	&"take_cloth": "This night lamp keeps flickering. Something in it runs hot. Tap the pale blue frost cloth.",
	&"open_cloth": "That crack is not the only fault. Something else runs hot. Tap the pale blue frost cloth.",
	&"frost": "Press the cloth on the lamp, and hold it there until everything turns white.",
	&"let_go": "White all over! Now let go, and watch where the frost melts first.",
	&"take_driver": "It melted first above the painted 9. The fault is under there. Tap the screwdriver.",
	&"tip": "Drag down on the front of the lamp until you can see straight into it.",
	&"take_pick": "The frost turned it green: rust, joining two wires that must never touch. Tap the thin pick.",
	&"take_iron": "Clean! But the copper beside it has cracked. Tap the iron, the tool with the glowing tip.",
	&"cut": "One tiny cut on the pale metal block, on the right. Use the iron to mend it, the screwdriver to leave it.",
	&"mend": "Rub along the tiny cut on the pale metal block, on the right. This can't be undone.",
	&"choice": "It holds steady. Tap the cook to hand it back, or the screwdriver to reopen it and mend the cut.",
	&"end": "It holds steady, and something in it is awake. Tap the cook to hand it back.",
	&"gone_left": "Bed nine sleeps, and nothing listens. That's the end for now.",
	&"gone_mended": "Bed nine sleeps, and something is listening. That's the end for now.",
}


func _line() -> String:
	return NIGHT_LINES.get(step, LINES.get(step, ""))


func _sealed_line() -> String:
	return "That one's sealed. Try the tiny cut on the pale metal block, on the right."


func _next_step() -> StringName:
	var night := item as NightLamp
	if hand_off.given:
		return super()
	if night.result().works:
		if night.fused[&"cut"] >= 1.0:
			return &"end"
		return &"unscrew" if _opening else &"choice"
	if night.steady:
		# Taking the driver leaves the cut, unless it was just opened again for it.
		if night.fused[&"cut"] >= 1.0 or (driver.in_hand and not hand_off.here):
			return _closing_step()
		var next := _cut_step()
		return &"cut" if next == &"take_iron_cut" else next
	if night.found:
		var next := _repair_step()
		# No gear in here. With nothing left to mend, it is about to burn steady.
		return step if next == &"gear" else next
	if not cloth.in_hand:
		return &"open_cloth" if night.is_open else &"take_cloth"
	return &"let_go" if night.frosted else &"frost"


func _spot() -> Vector3:
	match step:
		&"take_cloth", &"open_cloth":
			return cloth.global_position
		# The cut itself, not a tool: either choice is fine.
		&"cut":
			return item.to_global(MusicBox.CUT)
	return super()
