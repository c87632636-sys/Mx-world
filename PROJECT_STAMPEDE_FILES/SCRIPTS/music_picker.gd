extends Node2D
class_name MusicManager
@export var audio_player: AudioStreamPlayer
@export var audio_streams: Array[AudioStreamOggVorbis] = []
@export var music_off: bool
func play_random() -> void:
	if music_off: return
	if audio_player == null:
		push_warning("AudioStreamPlayer reference is null.")
		return
	if audio_streams.is_empty():
		push_warning("Audio stream array is empty.")
		return
	audio_player.stream_paused = false
	var index: int = randi_range(0, audio_streams.size() - 1)
	audio_player.stream = audio_streams[index]
	audio_player.play()
func stop_audio() -> void:
	if audio_player == null:
		push_warning("AudioStreamPlayer reference is null.")
		return
	audio_player.stop()
func get_audio_file_name() -> String:
	if music_off:
		return "MUSIC OFF"
	if audio_player.stream.resource_name.is_empty():
		return audio_player.stream.resource_path.get_file().get_basename()
	else:
		return audio_player.stream.resource_name
