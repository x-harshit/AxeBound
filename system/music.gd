extends AudioStreamPlayer


signal music_stopped

const VOLUME_MIN = -60.0
const VOLUME_NORMAL = 0.0

var fade: Tween
var next_stream: AudioStream


func change_music(audio_stream: AudioStream) -> void:
	if audio_stream == stream:
		cancel_fade()
		volume_db = VOLUME_NORMAL
		return
	if fade and next_stream == audio_stream:
		return
	if not playing:
		play_music(audio_stream)
		return
	next_stream = audio_stream
	begin_fade(1.0)


func play_music(audio_stream: AudioStream) -> void:
	cancel_fade()
	stream = audio_stream
	volume_db = VOLUME_NORMAL
	if stream:
		play()


func stop_music(time := 1.0) -> void:
	if fade and not next_stream and time > 0.0:
		return
	next_stream = null
	if playing and time > 0.0:
		begin_fade(time)
	else:
		finish_fade()


func begin_fade(time: float) -> void:
	if fade:
		fade.kill()
	fade = create_tween()
	fade.tween_property(self, "volume_db", VOLUME_MIN, time)
	fade.tween_callback(finish_fade)


func finish_fade() -> void:
	# play_music wipes the fade vars, so grab what we need first
	var replacement = next_stream
	var was_playing = playing
	play_music(replacement)
	if was_playing:
		music_stopped.emit()


func cancel_fade() -> void:
	if fade:
		fade.kill()
		fade = null
	next_stream = null


func _exit_tree():
	cancel_fade()
	stop()
	stream = null
