extends Node

# Mono one-shots, baked once in memory. A layer describes onset, length,
# start/end frequency, gain, and attack. Negative frequencies are filtered
# noise with the absolute value specifying the smoothing coefficient.
const RATE := 12000
const LAYERS := {
	"dodge": [[0,0.24,-0.14,0,0.75,0.05],[0,0.22,135,44,0.31,0.025]],
	"parry": [[0,0.32,986,938,0.31,0.004],[0.055,0.53,1479,1450,0.23,0.004]],
	"dart": [[0,0.11,-0.61,0,0.37,0.004],[0,0.17,612,140,0.28,0.014]],
	"orb": [[0,0.39,280,127,0.39,0.022],[0,0.36,-0.19,0,0.51,0.046]],
	"warning": [[0,0.68,210,480,0.25,0.17],[0,0.61,219,434,0.22,0.13]],
	"coin": [[0,0.15,1318,1318,0.28,0.004], [0.039,0.26,1760,1760,0.21,0.004]],
	"chest": [[0,0.16,-0.39,0,0.38,0.008], [0,0.25,132,62,0.48,0.009],
		[0.118,0.20,493,421,0.19,0.006], [0.153,0.32,659,658,0.16,0.012]],
	"cast": [[0,0.31,-0.18,0,0.43,0.11], [0.03,0.32,218,442,0.24,0.09],
		[0.062,0.38,329,657,0.16,0.102]],
	"hit": [[0,0.116,-0.74,0,0.46,0.003], [0,0.235,215,47,0.52,0.005],
		[0.029,0.145,633,451,0.13,0.005]],
	"hurt": [[0,0.36,146,39,0.44,0.008], [0.033,0.29,169,51,0.22,0.015],
		[0.008,0.21,-0.35,0,0.48,0.013]],
	"bell": [[0,1.57,196,196,0.35,0.012], [0,1.22,393,393,0.21,0.009],
		[0,0.62,531,531,0.15,0.006], [0.15,1.33,194,194,0.13,0.077]],
	"heal": [[0,0.53,293.66,293.66,0.28,0.035], [0.092,0.60,440,440,0.21,0.045],
		[0.19,0.57,659.25,659.25,0.16,0.062]],
	"fire": [[0,0.45,-0.127,0,0.77,0.064], [0.043,0.24,-0.59,0,0.32,0.021],
		[0,0.352,154,49,0.32,0.041]],
	"victory": [[0,1.46,146.83,146.83,0.32,0.065], [0.119,1.31,220,220,0.23,0.035],
		[0.24,1.18,349.23,349.23,0.22,0.064], [0.42,1.23,587.33,587.33,0.21,0.039]],
	"trap": [[0,0.08,-0.9,0,0.52,0.003], [0.018,0.26,804,788,0.25,0.003],
		[0.068,0.38,577,565,0.23,0.004]],
	"page": [[0,0.132,-0.65,0,0.21,0.047], [0.064,0.159,-0.29,0,0.34,0.022]],
	"stone": [[0,0.134,127,65,0.41,0.007], [0,0.086,-0.44,0,0.36,0.007],
		[0.074,0.115,-0.69,0,0.18,0.023]],
	"wood": [[0,0.181,182,126,0.38,0.006], [0.015,0.138,307,255,0.18,0.008],
		[0.046,0.135,-0.23,0,0.38,0.022]]
}

const TRACKS := [
	preload("res://art/audio/ashriver.ogg"),
	preload("res://art/audio/martial.ogg"),
	preload("res://art/audio/merchant.ogg")
]
const RITUAL := preload("res://art/audio/ritual0.wav")
const BANK := {
	"draw":[preload("res://art/audio/draw0.wav"),preload("res://art/audio/draw1.wav")],
	"loose":[preload("res://art/audio/loose0.wav"),preload("res://art/audio/loose1.wav")],
	"blade":[preload("res://art/audio/blade0.wav"),preload("res://art/audio/blade1.wav"),
		preload("res://art/audio/blade2.wav"),preload("res://art/audio/blade3.wav")],
	"steel":[preload("res://art/audio/steel0.wav"),preload("res://art/audio/steel1.wav"),
		preload("res://art/audio/steel2.wav"),preload("res://art/audio/steel3.wav"),
		preload("res://art/audio/steel4.wav"),preload("res://art/audio/steel5.wav")],
	"rime":[preload("res://art/audio/rime0.wav"),preload("res://art/audio/rime1.wav")],
	"impact":[preload("res://art/audio/impact0.wav"),preload("res://art/audio/impact1.wav")]
}
var music: Array[AudioStreamPlayer] = []
var music_muted := false
var last_take := {}
var mix_weights := [0.0,0.0,0.0]
var cursors := [0.0,0.0,0.0]
var playing := -1
var duck := 0.0
var rest := 0.0
var samples := {}
var voices: Array[AudioStreamPlayer] = []
# Fast, headless simulations can outrun the dummy audio thread.
var muted := DisplayServer.get_name()=="headless"
var last_strike := -1
var chant := AudioStreamPlayer.new()
var pending := LAYERS.keys()
var requested := {}
var preparing := ""
var noise := RandomNumberGenerator.new()
var mix := PackedFloat32Array()
var bytes := PackedByteArray()
var layer_index := 0
var frame := 0
var phase := 0.0
var increment := 0.0
var value := 0.0
var pitch_rng := RandomNumberGenerator.new()


func setup() -> void:
	if not voices.is_empty():
		return
	for track in TRACKS:
		var player := AudioStreamPlayer.new()
		add_child(player)
		player.stream = track
		player.volume_db = -65.0
		player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		music.append(player)
	add_child(chant)
	chant.stream = RITUAL
	chant.volume_db = -6
	for i in 20:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	set_process(true)


func _process(_delta: float) -> void:
	# Baking in short slices keeps start-up responsive on the Web build.
	if preparing.is_empty():
		if pending.is_empty():
			set_process(false)
			return
		preparing = pending.pop_back()
		noise.seed = preparing.hash()
		mix.clear()
		bytes.clear()
		layer_index = 0
		frame = 0
	_bake(preparing)


# Leave a short release between encounters. Muting affects only this game.
func score(delta: float, combat: bool, store: bool, quiet: bool) -> void:
	rest = 1.5 if combat else maxf(0.0,rest-delta)
	duck = maxf(0.0,duck-delta)
	playing = 2 if store else (1 if rest>0 else 0)
	if muted or music_muted:
		playing = -1
	for i in music.size():
		var bus := music[i]
		var goal := 1.0 if i==playing else 0.0
		var rate := 12.0 if playing<0 else (1.7 if i==1 else 1.22)
		mix_weights[i] = move_toward(mix_weights[i],goal,delta*rate)
		if mix_weights[i]>0.0:
			var dim := (6.5 if quiet else 0.0) + duck*8.0
			bus.volume_db = linear_to_db(mix_weights[i])-dim-[5.0,9.0,7.0][i]
			if not bus.playing:
				bus.play(cursors[i])
		elif bus.playing:
			cursors[i] = fmod(bus.get_playback_position(),bus.stream.get_length())
			bus.stop()


func suspend() -> void:
	chant.stream_paused = true
	for bus in music:
		bus.stream_paused = true


func resume() -> void:
	chant.stream_paused = false
	for bus in music:
		bus.stream_paused = false


func set_muted(value: bool) -> void:
	if muted == value:
		return
	muted = value
	if muted:
		chant.stop()
		requested.clear()
		for voice in voices:
			if voice.playing:
				var fade := voice.create_tween()
				fade.tween_property(voice, "volume_db", -65.0, 0.032)
				fade.tween_callback(voice.stop)


func _voice(stream: AudioStream, db: float, speed: float) -> void:
	for voice in voices:
		if not voice.playing:
			voice.stream = stream
			voice.volume_db = db
			voice.pitch_scale = speed
			voice.play()
			return


# Choose an actual alternate recording before varying pitch and intensity.
func variant(key: String, db := -12.0, speed := 1.0) -> void:
	if muted:
		return
	var choices: Array = BANK[key]
	var index := pitch_rng.randi_range(0,choices.size()-1)
	if index==last_take.get(key,-1):
		index = (index+1)%choices.size()
	last_take[key] = index
	_voice(choices[index],db+pitch_rng.randf_range(-1,0.5),speed*pitch_rng.randf_range(0.91,1.08))


func enemy_attack(kind: int,ranged: bool) -> void:
	if kind==4:
		variant("draw",-7,0.78)
	elif ranged:
		cue("warning")
		cue("bell")
	else:
		variant("blade",-9.0,[0.88,0.76,0.66,1.14,1.0,0.60][kind])
		if kind in [1,5]:
			variant("steel",-18.0,0.72)


func release_arrow() -> void:
	variant("loose",-6,0.83)
	variant("blade",-14,1.41)


func ritual(start: bool) -> void:
	if start and not muted:
		duck = 0.72
		chant.play()
	else:
		chant.stop()


func strike(kind: int, damage: int, fatal: bool) -> void:
	if muted:
		return
	# An explosion may hit a whole group on a single physics tick.
	if last_strike==Engine.get_physics_frames():
		return
	last_strike = Engine.get_physics_frames()
	if fatal:
		duck = 0.4
	if kind in [1,5]:
		variant("steel",-9.0 if fatal else -13.5,0.78 if kind==5 else 0.98)
	elif damage>=3 or fatal:
		variant("impact",-13.5,0.78 if fatal else 1.12)
	elif kind==4:
		cue("wood")
	else:
		variant("blade",-14.0,0.72)
	cue("hit")


func spell(plan: Array) -> void:
	if muted:
		return
	duck = 0.32
	# Each plan starts with the title, followed by actions such as "lure:left".
	for i in range(1,plan.size()):
		match plan[i].get_slice(":",0):
			"freeze","slow","wet","flash","stasis","splash":
				variant("rime",-9.5)
			"shock","storm":
				variant("rime",-13,1.42)
				variant("impact",-12,1.44)
			"fireball","burn","burst","scorch","brand":
				variant("impact",-8,0.92)
			"shield","parry","bash","ward","barrier","anchor","disarm":
				variant("steel",-9,0.87)
			"snare","root","trap":
				cue("trap")
			"veil","screen","blink","retreat","dash","hidden":
				cue("page")
				variant("blade",-14,0.88)
			"lure","echo","track","scan","beacon","light":
				cue("orb")
				variant("rime",-16,0.65)
			"heal","cleanse","rescue":
				cue("heal")
			"stagger","wallstrike","pull","push","gust":
				variant("impact",-11,1.3)
			_:
				continue
		return
	variant("blade",-11,1.30)


func cue(key: String) -> void:
	if muted or not LAYERS.has(key):
		return
	if not samples.has(key):
		# Prioritize early input without blocking the main thread.
		requested[key] = Time.get_ticks_msec()
		if key != preparing:
			pending.erase(key)
			pending.append(key)
		return
	var foot := key in ["stone","wood"]
	var pitch := pitch_rng.randf_range(0.88,1.13) if key!="victory" else 1.0
	if key=="parry":
		variant("steel",-9.0,1.21)
	elif key=="dodge":
		variant("blade",-15,1.33)
	if key=="hurt":
		duck = 0.3
	_voice(samples[key],(-16.5 if foot else -11.0)+pitch_rng.randf_range(-1.0,0.4),pitch)


func step(wood: bool) -> void:
	cue("wood" if wood else "stone")


func _bake(key: String) -> void:
	var deadline := Time.get_ticks_usec()+1800
	var layers: Array = LAYERS[key]
	while layer_index<layers.size():
		var layer: Array = layers[layer_index]
		var start := roundi(layer[0] * RATE)
		var frames := roundi(layer[1] * RATE)
		if mix.size()<start+frames:
			mix.resize(start+frames)
		var hz: float = layer[2]
		var gain: float = layer[4]
		var attack := maxi(2,roundi(layer[5]*RATE))
		if frame==0:
			phase = 0.0
			value = 0.0
			increment = TAU * hz / RATE
		var glide: float = TAU * (layer[3] - hz) / (frames * RATE)
		while frame<frames:
			if hz<0:
				value += (noise.randf_range(-1,1)-value)*-hz
			else:
				value = sin(phase)
				phase += increment
				increment += glide
			var tail := 1.0-float(frame)/(frames-1)
			mix[start+frame] += value*gain*tail*tail*smoothstep(0,attack,frame)
			frame += 1
			if (frame & 255)==0 and Time.get_ticks_usec()>=deadline:
				return
		frame = 0
		layer_index += 1
	if bytes.is_empty():
		bytes.resize(mix.size()*2)
	while frame<mix.size():
		bytes.encode_s16(frame*2,roundi(32767.0*clampf(mix[frame],-1.0,1.0)))
		frame += 1
		if (frame & 255)==0 and Time.get_ticks_usec()>=deadline:
			return
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = bytes
	samples[key] = stream
	mix.clear()
	bytes = PackedByteArray()
	if requested.has(key):
		if Time.get_ticks_msec() - requested[key] < 220:
			cue(key)
		requested.erase(key)
	preparing = ""
