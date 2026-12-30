extends "res://tests/Harness.gd"

const Mixer = preload("res://src/Sound.gd")
var sound := Mixer.new()
var failures := 0

func verify(ok: bool, context: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ",context)

func run():
	root.add_child(sound)
	sound.settings({"music":.0,"sfx":.52})
	for tape in catalog.tapes:
		var path: String = "res://assets/audio/"+tape.track+".ogg"
		var song := load(path) as AudioStreamOggVorbis
		verify(song!=null and song.get_length()>50.0,"full song "+tape.track)
		sound.play_music(tape.track)
		if not headless:
			await process_frame
			verify(sound.deck.playing and sound.deck.stream==song and song.loop,"music deck "+tape.track)
	sound.play_music("off")
	await mount("sunny")
	world.rides.call_ride("heavy")
	var tank = world.rides.current
	var heli = world.patrol.spawn("heli",world.crew.body.position+Vector3.FORWARD*10,120,false)
	await physics_frame
	var streams := []
	for id in Mixer.VOICES:
		var voice: String = Mixer.VOICES[id]
		var wav: AudioStreamWAV = load("res://assets/audio/"+voice+".wav")
		verify(wav.get_length()>.1 and not streams.has(wav.data),"distinct timbre "+id)
		streams.append(wav.data)
		sound.dialogue(id,true)
		if not headless:
			verify(sound.sounds[voice].playing,"spoken line "+id)
	for id in ["rotor","engine","treads"]:
		var wav: AudioStreamWAV = load("res://assets/audio/"+id+".wav")
		verify(wav.get_length()>1.9 and not wav.stereo,"spatial loop "+id)
	if headless:
		verify(not sound.active and not tank.motor and not heli.rotor_sound and sound.sounds.is_empty(),"silent fixture")
	else:
		var motor: AudioStreamPlayer3D = tank.motor
		var rotor: AudioStreamPlayer3D = heli.rotor_sound
		# The mixer starts a pending 3D stream on the next physics mix.
		for frame in 8:
			await physics_frame
		var pitch := motor.pitch_scale
		verify(rotor.get_parent()==heli and rotor.playing and rotor.max_distance==48,"rotor follows helicopter")
		verify(motor.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD and motor.stream.loop_end==64000,"loop bounds")
		tank.rev(.38,12.0)
		verify(motor.pitch_scale>pitch+.4 and tank.tracks.playing and tank.tracks.volume_linear>.1,"throttle and tracks")
		world.freeze(true)
		await process_frame
		verify(motor.stream_paused and rotor.stream_paused,"pause loop with world")
		world.freeze(false)
		sound.settings({"music":0.0,"sfx":0.0})
		await physics_frame
		await physics_frame
		verify(motor.volume_linear<.0001 and rotor.volume_linear<.0001,"muted in settings")
		world.rides.leave()
		verify(not motor.playing and not tank.tracks.playing,"stop on foot")
	sound.close(root)
	world.free()
	sound.free()
	await process_frame
	if not headless:
		await create_timer(.15,true,false,true).timeout
	if not failures:
		print("PASS 10 soundtrack loops, spatial engines, rotors and five dialogue timbres · ", "silent headless" if headless else "rendered audio")
	quit(1 if failures else 0)
