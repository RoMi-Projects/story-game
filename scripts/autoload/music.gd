extends AudioStreamPlayer
## The looping soundtrack. As an autoload this single player persists across scene
## changes and switches theme by context: the map theme while the player roams the
## world (house, garden, bedroom, basement, road) and the battle theme during the
## creature fights (CombatScene asks for it on enter and restores the map theme on
## exit). Both are hand-supplied MP3s — the lone exception to the "all assets are
## generated procedurally" rule.

const MAP_TRACK := preload("res://assets/music_map.mp3")
const BATTLE_TRACK := preload("res://assets/music_battle.mp3")
const VOLUME_DB := -10.0

var _map: AudioStreamMP3
var _battle: AudioStreamMP3


func _ready() -> void:
	_map = _looping(MAP_TRACK)
	_battle = _looping(BATTLE_TRACK)
	volume_db = VOLUME_DB
	play_map()


func play_map() -> void:
	_switch_to(_map)


func play_battle() -> void:
	_switch_to(_battle)


## Swap in a theme and start it, unless it is already the one playing (so re-asking
## for the current theme doesn't restart it).
func _switch_to(track: AudioStreamMP3) -> void:
	if stream == track and playing:
		return
	stream = track
	play()


## A copy of a track set to loop. Duplicated so we never mutate the shared cached
## resource; separated out so the looping can be checked without an audio device.
func _looping(source: AudioStreamMP3) -> AudioStreamMP3:
	var track: AudioStreamMP3 = source.duplicate()
	track.loop = true
	return track
