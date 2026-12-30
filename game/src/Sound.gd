extends Node

const GAINS := {"pulse":.31,"talk":.47,"word":.36,"bubble":.22,"pop":.5,"siren":.52,"star":.67,"tick":.58,"boom":.66,
	"cannon":.76,"door":.95}
const VOICES := {"Momoi":"voice_momoi","Midori":"voice_midori","Yuzu":"voice_yuzu","Arisu":"voice_arisu","Kei":"voice_kei"}

class Loop3D extends AudioStreamPlayer3D:
	var mixer

	func _exit_tree() -> void:
		stop()
		stream = null

	func rev(ratio: float, strength: float) -> void:
		pitch_scale = ratio
		volume_linear = strength*mixer.fx if mixer.active else 0.0
		if not playing and volume_linear>.0001:
			play()
var tunes := {}
var sounds := {}
var deck: AudioStreamPlayer
var track := ""
var fx := 0.63
var bg := 0.46
var active := true
var duck := 1.0
var decks := []
var busys := {}
var sfx_clock := 0.0

func _ready() -> void:
	active = DisplayServer.get_name()!="headless"
	if not active:
		return
	for i in 2:
		var player := AudioStreamPlayer.new()
		add_child(player)
		decks.append(player)
	deck = decks.front()

func settings(settings_data: Dictionary) -> void:
	fx = float(settings_data.sfx)
	bg = float(settings_data.music)
	for id in sounds:
		sounds[id].volume_db = linear_to_db(maxf(.00001,fx*GAINS.get(id,.76)))

func close(branch: Node) -> void:
	active = false
	for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for player in branch.find_children("*",kind,true,false):
			player.stop()
			player.stream = null

func _process(dt: float) -> void:
	if not active:
		return
	sfx_clock += dt
	for song in decks:
		if song.playing:
			var gain := bg*duck if song==deck and track!="off" else 0.0
			song.volume_linear = move_toward(song.volume_linear,gain,dt*1.12)
			if gain==0 and song.volume_linear<.0002 and song!=deck:
				song.stop()

func play_music(id: String) -> void:
	if not active or track==id:
		return
	track = id
	if track=="off":
		return
	if not tunes.has(id):
		var path := "res://assets/audio/"+id+".ogg"
		if not ResourceLoader.exists(path):
			push_warning("Missing soundtrack "+id)
			return
		tunes[id] = load(path)
		tunes[id].loop = true
	deck = decks[0] if deck==decks[1] else decks[1]
	deck.stop()
	deck.stream = tunes[id]
	deck.volume_linear = .00001
	deck.play()

func loop_at(source: Node3D, id: String, radius: float) -> Loop3D:
	if not active:
		return null
	var stream := load("res://assets/audio/"+id+".wav") as AudioStreamWAV
	if not stream:
		return null
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = roundi(stream.get_length()*stream.mix_rate)
	var player := Loop3D.new()
	player.mixer = self
	player.stream = stream
	player.max_distance = radius
	player.unit_size = 8.5 if id=="rotor" else 5.0
	player.max_db = -4.0
	player.panning_strength = .86
	player.attenuation_filter_cutoff_hz = 7300
	source.add_child(player)
	return player

func dialogue(speaker: String, first: bool) -> void:
	var actor := speaker.get_slice(" (",0)
	if not VOICES.has(actor):
		effect("talk" if first else "word")
		return
	effect(VOICES[actor],1.09 if first else .985,.64 if first else .35)

func effect(id: String, pitch := 1.0, gain := 1.0) -> void:
	if not active or fx<=.001:
		return
	if busys.get(id,-1.0)>sfx_clock:
		return
	busys[id] = sfx_clock+.04
	if not sounds.has(id):
		var path := "res://assets/audio/"+id+".wav"
		if not ResourceLoader.exists(path):
			push_warning("Missing audio "+id)
			return
		var sound := AudioStreamPlayer.new()
		sound.stream = load(path)
		sound.volume_linear = fx*GAINS.get(id,.76)
		sound.max_polyphony = 4
		add_child(sound)
		sounds[id] = sound
	var player: AudioStreamPlayer = sounds[id]
	player.volume_linear = fx*GAINS.get(id,.76)*gain
	player.pitch_scale = pitch
	if id in ["talk","word","pulse","bubble","pop"]:
		player.pitch_scale = randf_range(.91,1.08)
	player.play()
