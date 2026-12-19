class_name StaticMusicCuer
extends Node
@export var music_player: MusicPlayer
@export var cue_interval:= 150 as int
@export var autostart:= true
@export var start_offset:= 0 as float
var _interval_timer:= Timer.new()
func _ready():
	if autostart:
		start()
func start():
	await get_tree().create_timer(start_offset).timeout
	_set_up_interval_timer()
	_set_up_music_player()
func _set_up_interval_timer() -> void:
	_interval_timer.connect("timeout", Callable(self, "_on_MusicIntervalTimer_timeout"))
	_interval_timer.name = "MusicIntervalTimer"
	add_child(_interval_timer)
func _set_up_music_player() -> void:
	if not music_player:
		assert(get_parent() as MusicPlayer, "music_player is empty and StaticMusicCuer's parent is not " + "of type MusicPlayer")
		music_player = get_parent()
	while music_player._music_sources.is_empty():
		await get_tree().create_timer(0.1).timeout
	_give_cue()
func _give_cue():
	music_player.play(music_player._music_sources.keys()[0])
	_interval_timer.start(cue_interval)
func _on_MusicIntervalTimer_timeout() -> void:
	_give_cue()
