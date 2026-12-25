extends Node
## Autoload "Settings". Placeholder values; the full version adds rebinding and storage.

signal changed

var data := {
	"toggle_grab": false, "toggle_run": false, "toggle_sneak": false, "shake": 1.0, "flash": 1.0,
	"captions": true, "sound_icons": true, "vol_master": 0.8, "vol_music": 0.9, "vol_sfx": 0.9, "vol_ambient": 0.8, "vol_voice": 0.9,
}


func num(k: String) -> float:
	return float(data.get(k, 0.0))


func on(k: String) -> bool:
	return bool(data.get(k, false))
