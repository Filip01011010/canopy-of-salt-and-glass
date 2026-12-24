class_name AcousticChimeSynth
extends Node
## Zero-Asset Procedural Bronze Chime & Archive Whale Hydrophone Synthesizer.
## Uses Godot's native `AudioStreamGenerator` to synthesize warm salt-patinated bronze
## bell harmonics (`C5`, `G4`, `E4`, etc.) and resonant whale-song chords at runtime.
## Automatically degrades safely when running under `--headless` dummy audio drivers.

const SAMPLE_RATE := 22050.0

const NOTE_FREQS := {
	"spire_high_c": 523.25,  # C5
	"spire_low_g": 392.00,   # G4
	"spire_note_e": 329.63,  # E4
	"C5": 523.25,
	"G4": 392.00,
	"E4": 329.63,
	"F4": 349.23,
	"D4": 293.66,
	"A3": 220.00,
	"B4": 493.88,
	"Bb4": 466.16,
	"C3": 130.81,
	"E3": 164.81,
	"D2": 73.42,
}

var _player: AudioStreamPlayer
var _generator: AudioStreamGenerator
var _active_voices: Array[Dictionary] = []
var last_played_frequency: float = 0.0


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "BronzeChimeAudioPlayer"
	_generator = AudioStreamGenerator.new()
	_generator.mix_rate = SAMPLE_RATE
	_generator.buffer_length = 0.15
	_player.stream = _generator
	_player.volume_db = -6.0
	add_child(_player)
	if DisplayServer.get_name() != "headless":
		_player.play()


func play_chime_note(note_or_target: String, duration_sec: float = 1.6) -> float:
	var freq := float(NOTE_FREQS.get(note_or_target, 440.0))
	last_played_frequency = freq
	_active_voices.append({
		"freq": freq,
		"phase": 0.0,
		"overtone_phase": 0.0,
		"age": 0.0,
		"duration": duration_sec,
		"gain": 0.32,
		"kind": "chime",
	})
	return freq


func play_whale_song() -> void:
	# Deep resonant C2 + G2 + E3 Archive Whale harmonic breach chord
	for f in [65.41, 98.00, 164.81]:
		_active_voices.append({
			"freq": f,
			"phase": 0.0,
			"overtone_phase": 0.0,
			"age": 0.0,
			"duration": 3.4,
			"gain": 0.22,
			"kind": "whale",
		})
	last_played_frequency = 65.41


func play_lore_awakened() -> void:
	for f in [523.25, 659.25, 783.99]:
		_active_voices.append({
			"freq": f,
			"phase": 0.0,
			"overtone_phase": 0.0,
			"age": 0.0,
			"duration": 1.4,
			"gain": 0.16,
			"kind": "chime",
		})
	last_played_frequency = 783.99


func _process(_delta: float) -> void:
	if _active_voices.is_empty():
		return
	if _player == null or not _player.playing:
		# Clear voice queue cleanly when running headless
		_active_voices.clear()
		return
	var pb := _player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return

	var frames := pb.get_frames_available()
	if frames <= 0:
		return

	var inv_sr := 1.0 / SAMPLE_RATE
	for _i in range(frames):
		var sample := 0.0
		var idx := _active_voices.size() - 1
		while idx >= 0:
			var v: Dictionary = _active_voices[idx]
			var age := float(v["age"])
			var dur := float(v["duration"])
			if age >= dur:
				_active_voices.remove_at(idx)
				idx -= 1
				continue

			var freq := float(v["freq"])
			var phase := float(v["phase"])
			var ophase := float(v["overtone_phase"])
			var env: float
			if str(v["kind"]) == "whale":
				var attack := clampf(age / 0.65, 0.0, 1.0)
				var release := clampf((dur - age) / 1.1, 0.0, 1.0)
				env = attack * release
				freq *= 1.0 + sin(age * 2.2) * 0.015
			else:
				env = exp(-age * 2.6)

			var bell := sin(phase * TAU) * 0.72 + sin(ophase * TAU) * 0.28
			sample += bell * env * float(v["gain"])

			v["phase"] = fmod(phase + freq * inv_sr, 1.0)
			v["overtone_phase"] = fmod(ophase + (freq * 2.756) * inv_sr, 1.0)
			v["age"] = age + inv_sr
			idx -= 1

		sample = clampf(sample, -0.95, 0.95)
		pb.push_frame(Vector2(sample, sample))
