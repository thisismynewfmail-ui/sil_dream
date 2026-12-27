class_name Story
extends RefCounted
## What the journal says you are doing, worked out from what has actually happened.

const CONTROLS := """[b]Moving[/b]
W A S D — walk        Shift — run
Space — jump; hold it at a ledge to climb
Ctrl or C — crouch        Q / T — lean

[b]The hand[/b]
E — use, pick up, put down
Left button — throw what you are holding
F — torch        Z or middle button — zoom

[b]Raytracer[/b]
Left — fire        Right — see where the ray will go        R — reload

[b]Gizmo[/b]
Right — grab, or take hold of a dial        Left — throw or push
Wheel — make it bigger or smaller        R + mouse — turn it round

[b]The rest[/b]
1 2 3 or wheel — tools        Tab — this window
F5 / F9 — quick save and load        Esc — pause"""


## Said once each, the first time they matter.
const HINTS := {
	"move": "W A S D to walk, Shift to run, Space to jump. E uses whatever the pointer is on.",
	"journal": "Tab opens your journal: what to do next, everything you have found, and all the controls.",
	"hand": "You have a hand. E picks things up and puts them down. The left button throws.",
	"climb": "Hold Space at a ledge to climb. Ctrl to crouch.",
	"raytracer": "Left button fires. Hold the right button to see where the ray will go. It bounces off anything polished, and hits harder every time it does.",
	"gizmo": "Hold the right button on a dial, a glass or anything loose, and move the mouse. The wheel changes its size.",
	"tessellator": "Left button fires a cone of triangles. Very good at close range. Very bad at being precise.",
	"weapons": "1, 2 and 3 change tools, or roll the wheel.",
	"reflection": "Something is touching you, and there is nobody there. Look at the floor. A ray has to bounce before it can reach a thing like that.",
	"owed": "Clocks only exist on the tick. Whatever you do to one between ticks is owed, and paid all at once.",
	"save": "The game saves at every step that matters. F5 saves by hand, F9 loads.",
}


static func objective() -> String:
	var g := Game
	if g.flag("a1_done") and not g.flag("placed_1"):
		return "Put what you brought back on plinth One."
	if g.flag("placed_1"):
		return "Section One is home. The rest of the picture has not been rendered yet."
	if not g.flag("has_hand"):
		return "Speak to the gentleman at the desk."
	if not g.flag("a1_arrived"):
		return "Room One. Lie down. Look at the monitor."
	if g.flag("a1_struck") or g.flag("a1_quiet"):
		return "The arcade has an end now. Walk to it."
	if g.flag("a1_striking"):
		return "Stay on your feet until the twelfth stroke."
	if g.flag("a1_key_in") and g.flag("a1_pend_in"):
		return "Speak to the Grandfather. He would like a word before you wind him."
	var left: Array[String] = []
	if not g.flag("a1_key_in"):
		left.append("take the Winding Key to the Grandfather" if g.has("winding_key") else "make it nine o'clock, and follow the great hand's shadow to the Winding Key")
	if not g.flag("a1_pend_in"):
		left.append("take the Pendulum to the Grandfather" if g.has("pendulum") else "turn the hourglass and cross the north arcade for the Pendulum")
	if not g.flag("a1_met"):
		return "Something in this picture is still talking. Find the clock."
	if not g.flag("a1_sun"):
		return "Start with the sundial."
	return " and ".join(left).capitalize().left(1) + " and ".join(left).substr(1) + "."


static func current() -> String:
	var s := "[b]Now[/b]\n\n" + objective()
	var h := int(Game.play_time / 60.0)
	s += "\n\n[i]Dreaming for %d minute%s.[/i]" % [h, "" if h == 1 else "s"]
	if Game.scene_path == Game.AREA1:
		s += "\n[i]Tick: %s[/i]" % {0: "none", 1: "one every two seconds", 2: "one a second", 3: "two a second"}[Clock.stage]
	return s
