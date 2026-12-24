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

# Procedural Ambient Region Soundscape & Adaptive Music Stems State
var active_soundscape: String = "coastal_canopy"
var active_music_mood: String = "lydian_bright"
var chime_volume_linear: float = 0.85
var ambient_volume_linear: float = 0.70

var _ambient_root_hz: float = 130.81  # C3 coastal warmth
var _ambient_fifth_hz: float = 196.00 # G3
var _ambient_phase_a: float = 0.0
var _ambient_phase_b: float = 0.0
var _ambient_lfo_phase: float = 0.0
var _ambient_gain: float = 0.045
var _noise_seed: int = 1337

# Adaptive Pentatonic Marimba/Harp Stem
var _arp_notes: Array[float] = [261.63, 293.66, 369.99, 392.00, 493.88]  # Radiant Lydian
var _arp_timer: float = 0.0
var _arp_index: int = 0
var _arp_interval: float = 1.35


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


func set_volumes(chime_linear: float, ambient_linear: float) -> void:
	chime_volume_linear = clampf(chime_linear, 0.0, 1.5)
	ambient_volume_linear = clampf(ambient_linear, 0.0, 1.5)


func set_ecological_music_mood(reef_health: int, kelp_blight_active: bool) -> void:
	if kelp_blight_active:
		active_music_mood = "blight_tension"
		_arp_notes = [130.81, 138.59, 185.00, 196.00]
		_arp_interval = 1.65
	elif reef_health >= 65:
		active_music_mood = "lydian_bright"
		_arp_notes = [261.63, 293.66, 369.99, 392.00, 493.88, 523.25]
		_arp_interval = 1.25
	else:
		active_music_mood = "dorian_sea"
		_arp_notes = [220.00, 261.63, 293.66, 329.63, 392.00]
		_arp_interval = 1.45


func set_region_soundscape(region_id: String, elevation_m: int, time_slot: String) -> void:
	if elevation_m <= -25 or region_id == "abyssal_pelagia" or region_id == "drowned_transit_spine":
		active_soundscape = "abyssal_hydrophone"
		_ambient_root_hz = 65.41   # C2 deep pressure resonance
		_ambient_fifth_hz = 98.00  # G2
		_ambient_gain = 0.055
	elif elevation_m >= 120 or region_id == "sky_weave_atoll":
		active_soundscape = "sky_weave_wind_harp"
		_ambient_root_hz = 261.63  # C4 airy wind-harp
		_ambient_fifth_hz = 392.00 # G4
		_ambient_gain = 0.040
	elif region_id == "echo_sound_reaches" or region_id == "halite_caldera":
		active_soundscape = "crystalline_echo"
		_ambient_root_hz = 174.61  # F3 cavern fifth
		_ambient_fifth_hz = 261.63 # C4
		_ambient_gain = 0.048
	else:
		active_soundscape = "coastal_canopy"
		_ambient_root_hz = 130.81 if time_slot != "deep_night" else 110.00
		_ambient_fifth_hz = 196.00 if time_slot != "deep_night" else 164.81
		_ambient_gain = 0.045


func play_chime_note(note_or_target: String, duration_sec: float = 1.6) -> float:
	var freq := float(NOTE_FREQS.get(note_or_target, 440.0))
	last_played_frequency = freq
	_active_voices.append({
		"freq": freq,
		"phase": 0.0,
		"overtone_phase": 0.0,
		"age": 0.0,
		"duration": duration_sec,
		"gain": 0.32 * chime_volume_linear,
		"kind": "chime",
	})
	return freq


func play_social_chime(positive: bool) -> void:
	var chord := [392.00, 493.88, 587.33] if positive else [293.66, 261.63]
	for f in chord:
		_active_voices.append({
			"freq": f,
			"phase": 0.0,
			"overtone_phase": 0.0,
			"age": 0.0,
			"duration": 0.9,
			"gain": 0.14 * chime_volume_linear,
			"kind": "chime",
		})
	last_played_frequency = chord[0]


func play_wing_whoosh() -> void:
	_active_voices.append({
		"freq": 220.0,
		"phase": 0.0,
		"overtone_phase": 0.0,
		"age": 0.0,
		"duration": 0.45,
		"gain": 0.12 * chime_volume_linear,
		"kind": "whoosh",
	})


func play_whale_song() -> void:
	for f in [65.41, 98.00, 164.81]:
		_active_voices.append({
			"freq": f,
			"phase": 0.0,
			"overtone_phase": 0.0,
			"age": 0.0,
			"duration": 3.4,
			"gain": 0.22 * chime_volume_linear,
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
			"gain": 0.16 * chime_volume_linear,
			"kind": "chime",
		})
	last_played_frequency = 783.99


func _process(delta: float) -> void:
	if _player == null or not _player.playing:
		_active_voices.clear()
		return

	# Layered Adaptive Pentatonic Marimba/Harp Stem scheduler
	if ambient_volume_linear > 0.01 and not _arp_notes.is_empty():
		_arp_timer += delta
		if _arp_timer >= _arp_interval:
			_arp_timer = 0.0
			var note_f := _arp_notes[_arp_index % _arp_notes.size()]
			_arp_index = (_arp_index + 1) % _arp_notes.size()
			_active_voices.append({
				"freq": note_f,
				"phase": 0.0,
				"overtone_phase": 0.0,
				"age": 0.0,
				"duration": 1.1,
				"gain": 0.042 * ambient_volume_linear,
				"kind": "marimba",
			})

	var pb := _player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return

	var frames := pb.get_frames_available()
	if frames <= 0:
		return

	var inv_sr := 1.0 / SAMPLE_RATE
	for _i in range(frames):
		var lfo := 0.55 + 0.45 * sin(_ambient_lfo_phase * TAU)
		var pad := (sin(_ambient_phase_a * TAU) * 0.65 + sin(_ambient_phase_b * TAU) * 0.35) * lfo * _ambient_gain * ambient_volume_linear
		_ambient_phase_a = fmod(_ambient_phase_a + _ambient_root_hz * inv_sr, 1.0)
		_ambient_phase_b = fmod(_ambient_phase_b + _ambient_fifth_hz * inv_sr, 1.0)
		_ambient_lfo_phase = fmod(_ambient_lfo_phase + 0.14 * inv_sr, 1.0)

		var sample := pad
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
			var kind := str(v["kind"])
			var env: float
			if kind == "whale":
				var attack := clampf(age / 0.65, 0.0, 1.0)
				var release := clampf((dur - age) / 1.1, 0.0, 1.0)
				env = attack * release
				freq *= 1.0 + sin(age * 2.2) * 0.015
				var bell := sin(phase * TAU) * 0.72 + sin(ophase * TAU) * 0.28
				sample += bell * env * float(v["gain"])
			elif kind == "whoosh":
				_noise_seed = int((_noise_seed * 1103515245 + 12345) & 0x7fffffff)
				var white := (float(_noise_seed) / 1073741824.0) - 1.0
				env = sin(clampf(age / dur, 0.0, 1.0) * PI)
				sample += (white * 0.35 + sin(phase * TAU) * 0.25) * env * float(v["gain"])
			elif kind == "marimba":
				env = exp(-age * 4.2)
				sample += (sin(phase * TAU) * 0.85 + sin(ophase * TAU) * 0.15) * env * float(v["gain"])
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
