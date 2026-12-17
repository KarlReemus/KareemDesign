class_name KillMessages
extends RefCounted
## ====================================================================
##  EDIT THE KILL MESSAGES AND THEIR SOUNDS HERE
## ====================================================================
## Each entry is   {"text": what flashes on screen,
##                  "sound": NAME of a sound file in assets/audio/sfx/,
##                  "color": optional hex colour of the text}
## The sound is looked up by name: "msg_stoned" plays assets/audio/sfx/msg_stoned.wav
## (or .ogg / .mp3). To attach your own sound, drop a file with that name into that folder,
## or change the "sound" name here to any other file name.

## Flashed now and then after a normal single kill: every PERIODIC_EVERY kills,
## one of these is picked at random (never the same one twice in a row).
const PERIODIC_EVERY := 3
const PERIODIC := [
	{"text": "Stoned!",      "sound": "msg_stoned", "color": "#ffffff"},
	{"text": "Chill out!",   "sound": "msg_chill",  "color": "#9be7ff"},
	{"text": "Cloud nine!",  "sound": "msg_cloud",  "color": "#e8e8ff"},
	{"text": "Smoked 'em!",  "sound": "msg_smoked", "color": "#ffd23f"},
	{"text": "Blazed!",      "sound": "msg_blazed", "color": "#ff9b54"},
]

## Several enemies killed by the SAME shot (one release of the trigger).
## The key is how many died in that shot. 4 or more uses the highest entry.
const MULTI := {
	2: {"text": "Double Stoned", "sound": "msg_double", "color": "#7dff6b"},
	3: {"text": "Triple Kill",   "sound": "msg_triple", "color": "#ff4d4d"},
}


## Returns the message to flash for this kill, or an empty Dictionary for none.
##   total_kills   : the score after this kill
##   kills_in_shot : how many enemies this one shot has killed so far (1 = just this one)
##   last_text     : the text shown last time (so the same line isn't repeated)
static func pick(total_kills: int, kills_in_shot: int, last_text := "") -> Dictionary:
	if kills_in_shot >= 2:
		var key := mini(kills_in_shot, MULTI.keys().max())
		return MULTI[key]
	if PERIODIC_EVERY > 0 and total_kills % PERIODIC_EVERY == 0:
		var options := PERIODIC.filter(func(m: Dictionary) -> bool: return m["text"] != last_text)
		if options.is_empty():
			options = PERIODIC
		return options[randi() % options.size()]
	return {}
