extends Node
class_name VehicleSoundsManager
@onready var master_vehicle_audio_manager: AudioStreamPlayer3D = $MasterVehicleAudioManager
@export var vehicleSoundLibrary: Array[VehicleSoundEffect]
var poly_voice: AudioStreamPlaybackPolyphonic
func _initialize_audio_player():
	master_vehicle_audio_manager.play()
	master_vehicle_audio_manager.max_db = 2.0
	poly_voice = master_vehicle_audio_manager.get_stream_playback()
	for sound: VehicleSoundEffect in vehicleSoundLibrary:
		sound.sound_id = -1
func intitialize_audio_file(stream_name: VehicleSoundEffect, volume_db: float, pitch: float = 1.0):
	if stream_name == null: return
	if not poly_voice.is_stream_playing(stream_name.sound_id) or stream_name.sound_id == -1:
		stream_name.sound_id = poly_voice.play_stream(stream_name.sound_file, 0.0, volume_db, pitch)
func set_looping_audio_volume(stream_name: VehicleSoundEffect, volume_db: float, initial_pitch: float = 1.0):
	if stream_name == null: return
	intitialize_audio_file(stream_name, volume_db, initial_pitch)
	poly_voice.set_stream_volume(stream_name.sound_id, volume_db)
	pass
func set_looping_audio_pitch(stream_name: VehicleSoundEffect, pitch: float, initial_volume_db: float = 0.0):
	if stream_name == null: return
	intitialize_audio_file(stream_name, initial_volume_db, pitch)
	poly_voice.set_stream_pitch_scale(stream_name.sound_id, pitch)
	pass
func play_one_shot_audio(stream_name: VehicleSoundEffect, volume_db: float, pitch: float):
	if stream_name == null: return
	if poly_voice.is_stream_playing(stream_name.sound_id):
		return
	stream_name.sound_id = poly_voice.play_stream(stream_name.sound_file, 0.0, volume_db, pitch)
func toggle_intermittent_looping_audio(active: bool, stream_name: VehicleSoundEffect, volume_db: float, pitch: float):
	if stream_name == null: return
	if active and (not poly_voice.is_stream_playing(stream_name.sound_id) or stream_name.sound_id == -1):
		stream_name.sound_id = poly_voice.play_stream(stream_name.sound_file, 0.0, volume_db, pitch)
	elif not active and (poly_voice.is_stream_playing(stream_name.sound_id) or stream_name.sound_id != -1):
		poly_voice.stop_stream(stream_name.sound_id)
		stream_name.sound_id = -1
	pass
func get_audio_file_from_library(key: String) -> VehicleSoundEffect:
	var index: int = -1
	if key:
		for sound_effect: VehicleSoundEffect in vehicleSoundLibrary:
			index += 1
			if sound_effect.sound_name == key:
				return vehicleSoundLibrary[index]
		print("the request sound ID %s does not exist in sound manager, please add it manually" % [key, name])
		return null
	else:
		print("no valid sound ID key provided for vehicle sound manager %s " %name)
		return null
