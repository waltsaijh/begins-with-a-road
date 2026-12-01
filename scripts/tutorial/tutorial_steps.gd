extends RefCounted
## Spoken transitions are data. Action steps advance only on successful game events.
const SPOKEN := {
	&"alarm": &"road", &"road": &"integrity", &"integrity": &"camera",
	&"shot_report": &"arrival", &"arrival": &"demo",
	&"upgrade_brief": &"upgrade",
	&"relic_brief": &"relic_wait", &"entry_brief": &"entry_wait", &"event_brief": &"event_wait",
	&"entry_done": &"free",
}
const TARGETS := {
	&"tower_upgrade": &"card",
	&"redeploy": &"card",
	&"start": &"start", &"buy_first": &"purchase", &"buy_second": &"purchase",
	&"place_first": &"card", &"replace": &"card",
	&"shot_aim": &"spell",
	&"integrity": &"integrity",
	&"undo": &"undo", &"reroll": &"reroll", &"upgrade": &"upgrade",
}
