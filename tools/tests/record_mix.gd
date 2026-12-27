extends "res://tools/tests/bot.gd"
## Plays the loudest and quietest moments and writes what the speakers would get to a WAV.
##   xvfb-run godot --path . --audio-driver Dummy -s tools/run.gd -- res://tools/tests/record_mix.gd out.wav
signal done
var code := 0


func run(t: SceneTree, args: Array) -> Signal:
	_go(t, args)
	return done


func _go(t: SceneTree, args: Array) -> void:
	setup(t)
	var A: Node = tree.root.get_node("Audio")
	var rec := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, rec)
	rec.set_recording_active(true)
	var t0 := Time.get_ticks_msec()
	var mark := func(s: String) -> void: print("MARK %.2f %s" % [(Time.get_ticks_msec() - t0) / 1000.0, s])
	var sec := func(s: float) -> void: await tree.create_timer(s, true, false, true).timeout
	mark.call("title")
	A.music("title", {"pad": 1.0, "bells": 1.0}, 0.3)
	A.ambience("void", -14.0, 0.3)
	await sec.call(9.0)
	mark.call("hotel")
	A.music("hotel", {"pad": 1.0, "keys": 1.0, "bass": 1.0, "drums": 1.0, "melody": 1.0, "clockwork": 0.8}, 0.3)
	A.ambience("hotel", -12.0, 0.3)
	await sec.call(9.0)
	mark.call("hotel voice")
	A.say("ml_first_3")
	await sec.call(6.0)
	mark.call("hours still")
	A.music("hours", {"still": 1.0}, 0.3)
	A.ambience("void", -10.0, 0.3)
	await sec.call(7.0)
	mark.call("grandfather voice")
	A.say("gf_first_3")
	await sec.call(8.0)
	mark.call("finale")
	A.mix({"pulse": 1.0, "choir": 1.0, "glass": 0.5, "bass": 1.0, "drums": 1.0, "strings": 1.0, "bells": 0.7}, 0.2)
	for i in 28:
		A.play("ray_fire", -4.0)
		if i % 3 == 0: A.play("tess_fire", -1.0)
		if i % 4 == 0: A.play("tock_strike", 0.0)
		if i % 7 == 0: A.play("bell_strike", 0.0)
		if i % 5 == 0: A.play("tock_die", 0.0)
		if i % 6 == 0: A.play("hurt", -3.0)
		await sec.call(0.32)
	mark.call("end")
	rec.set_recording_active(false)
	rec.get_recording().save_to_wav(args[0])
	done.emit()
