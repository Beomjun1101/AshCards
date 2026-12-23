extends Node

# Mono one-shots, baked once in memory. A layer describes onset, length,
# start/end frequency, gain, and attack. Negative frequencies are filtered
# noise with the absolute value specifying the smoothing coefficient.
const RATE := 12000
const LAYERS := {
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

var samples := {}
var voices: Array[AudioStreamPlayer] = []
var muted := false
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
	for i in 8:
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


func set_muted(value: bool) -> void:
	if muted == value:
		return
	muted = value
	if muted:
		requested.clear()
		for voice in voices:
			if voice.playing:
				var fade := voice.create_tween()
				fade.tween_property(voice, "volume_db", -65.0, 0.032)
				fade.tween_callback(voice.stop)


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
	var foot := key == "stone" or key == "wood"
	for voice in voices:
		if voice.playing:
			continue
		voice.stream = samples[key]
		voice.volume_db = -16.5 if foot else -11.0
		voice.pitch_scale = pitch_rng.randf_range(0.90,1.08) if foot else 1.0
		voice.play()
		return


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
