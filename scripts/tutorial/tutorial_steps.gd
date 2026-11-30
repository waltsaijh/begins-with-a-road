extends RefCounted
## Spoken transitions are data. Action steps advance only on successful game events.
const SPOKEN := {
	&"alarm": &"road", &"road": &"integrity", &"integrity": &"camera",
	&"shot_brief": &"shot_aim", &"arrival": &"demo",
	&"upgrade_brief": &"upgrade", &"upgrade_done": &"free",
	&"new_spell_brief": &"new_spell_aim",
	&"relic_brief": &"relic_wait", &"entry_brief": &"entry_wait", &"event_brief": &"event_wait",
	&"entry_done": &"free",
}
const TARGETS := {
	&"alarm": &"base", &"road": &"entrance", &"integrity": &"integrity",
	&"start": &"start", &"buy_first": &"purchase", &"buy_second": &"purchase",
	&"place_first": &"card", &"replace": &"card", &"place_second": &"card",
	&"shot_brief": &"spell", &"shot_aim": &"spell",
	&"new_spell_brief": &"spell", &"new_spell_aim": &"spell",
	&"undo": &"undo", &"reroll": &"reroll", &"upgrade": &"upgrade",
}
