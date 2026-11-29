extends SceneTree
## Rebuild short spell cues from the user-provided MP3 sources; no external codec tools.

func _initialize() -> void:
	_build.call_deferred()

func _build() -> void:
	var shooting := _cut("shooting", 0.96, 1.34)
	var thunder := _cut("thunderbolt", 0.11, 1.02)
	var cannon := _cut("cannon", 0.065, 1.60)
	if shooting.is_empty() or thunder.is_empty() or cannon.is_empty():
		quit(1)
		return
	var rate := int(AudioServer.get_mix_rate())
	var volley := PackedFloat32Array()
	volley.resize(shooting.size() + int(0.07 * rate))
	for layer in 3:
		var offset := int(float(layer) * 0.035 * rate)
		var gain: float = [1.0, 0.65, 0.4][layer]
		for i in shooting.size(): volley[i + offset] += shooting[i] * gain * 0.56
	for i in thunder.size(): thunder[i] *= 0.65
	for i in cannon.size(): cannon[i] *= 0.72
	var shot_error := _save("shooting", volley, rate)
	var thunder_error := _save("thunderbolt", thunder, rate)
	var cannon_error := _save("cannon", cannon, rate)
	var variants_ok := true
	for spec: Array in [["support",shooting,1.25,0.65,0.0],["volley",volley,0.93,0.65,0.085],["snipe",shooting,1.5,0.85,0.0],["double",cannon,0.95,0.72,0.0],["delayed",cannon,0.82,0.95,0.10]]:
		variants_ok = (_save(spec[0],_variant(spec[1],spec[2],spec[3],spec[4],rate),rate) == OK) and variants_ok
	for id in ["bind","fortify","rally","reinforce","last","charge"]:
		variants_ok = (_save(id,_synth(id,rate),rate) == OK) and variants_ok
	# Let the audio server retire decoder playback references before quitting.
	await process_frame
	await process_frame
	quit(0 if shot_error == OK and thunder_error == OK and cannon_error == OK and variants_ok else 1)

func _variant(source: PackedFloat32Array, speed: float, gain: float, echo: float, rate: int) -> PackedFloat32Array:
	var length := int(source.size()/speed)
	var delay := int(echo*rate)
	var result := PackedFloat32Array()
	result.resize(length+delay)
	for i in length:
		var at := float(i)*speed
		var index := int(at)
		var value := lerpf(source[index],source[mini(index+1,source.size()-1)],at-index)*gain
		result[i] += value
		if delay > 0: result[i+delay] += value*0.32
	return result

func _synth(kind: String, rate: int) -> PackedFloat32Array:
	var seconds: float = {"bind":0.65,"fortify":0.65,"rally":0.62,"reinforce":0.48,"last":0.85,"charge":0.28}[kind]
	var result := PackedFloat32Array()
	result.resize(int(seconds*rate))
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261129
	var phase := 0.0
	var noise := 0.0
	for i in result.size():
		var t := float(i)/rate
		var p := t/seconds
		noise = lerpf(noise,rng.randf_range(-1,1),0.12)
		var frequency := 440.0
		match kind:
			"bind": frequency = lerpf(880,260,p)
			"fortify": frequency = 220.0
			"rally": frequency = [392.0,523.25,659.25][mini(2,int(p*3))]
			"reinforce": frequency = 330.0 if p < 0.45 else 440.0
			"last": frequency = lerpf(140,65,minf(1,p*3))
			"charge": frequency = lerpf(180,720,p)
		phase += TAU*frequency/rate
		var value := sin(phase)*0.20 + sin(phase*2)*0.045
		match kind:
			"bind": value = value*(0.65+0.35*cos(TAU*18*t)) + noise*0.13
			"fortify": value += sin(TAU*277.18*t)*0.08 + sin(TAU*329.63*t)*0.08
			"rally": value *= 0.6+0.4*sin(PI*fmod(p*3,1.0))
			"reinforce": value += noise*0.5*(exp(-t/0.018)+exp(-absf(t-0.2)/0.018))
			"last": value += noise*exp(-t/0.07)*0.9 + sin(TAU*587.33*t)*0.07
			"charge": value *= 0.7
		result[i] = value * smoothstep(0.0,0.008,t) * (1.0-smoothstep(seconds*0.55,seconds,t))
	return result

func _cut(id: String, start: float, end: float) -> PackedFloat32Array:
	var stream := AudioStreamMP3.load_from_file("res://tools/assets/audio/spells/" + id + ".mp3")
	if stream == null: return PackedFloat32Array()
	var playback := stream.instantiate_playback()
	playback.start()
	var rate := int(AudioServer.get_mix_rate())
	var first := int(start * rate)
	var last := int(end * rate)
	var samples := PackedFloat32Array()
	samples.resize(last - first)
	var cursor := 0
	while cursor < last:
		var frames := playback.mix_audio(1.0, mini(4096, last - cursor))
		if frames.is_empty():
			playback.stop()
			return PackedFloat32Array()
		for frame in frames:
			if cursor >= first:
				var index := cursor - first
				var fade_in := minf(1.0, float(index) / maxf(1.0, 0.004 * rate - 1.0))
				var fade_out := minf(1.0, float(last - cursor - 1) / maxf(1.0, 0.06 * rate - 1.0))
				samples[index] = (frame.x + frame.y) * 0.5 * fade_in * fade_out
			cursor += 1
	playback.stop()
	playback = null
	stream = null
	return samples

func _save(id: String, samples: PackedFloat32Array, rate: int) -> Error:
	var pcm := PackedByteArray()
	pcm.resize(samples.size() * 2)
	var peak := 0.0
	for i in samples.size():
		peak = maxf(peak, absf(samples[i]))
		pcm.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = rate
	sound.stereo = false
	sound.data = pcm
	var error := sound.save_to_wav("res://assets/audio/spells/" + id + ".wav")
	print("SPELL_AUDIO_BUILD ", id, ": ", error_string(error), " seconds=", float(samples.size()) / rate, " peak=", peak)
	return error
