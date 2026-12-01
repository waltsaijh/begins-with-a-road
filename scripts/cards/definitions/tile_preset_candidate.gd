@tool
class_name TilePresetCandidate
extends Resource
## Per-tower weight. A file reference lets removed presets be skipped safely.
@export_file("*.tres") var preset_path := ""
@export_range(0.0, 1000.0, 0.1, "or_greater") var weight := 1.0

func is_enabled() -> bool:
	return is_finite(weight) and weight > 0.0 and not preset_path.is_empty()

## Paths already confirmed to exist while the game runs. Listing a directory
## costs ~0.4 ms+; shop deals resolve every candidate, which caused ~23 ms
## wave-end spikes. Presets are archived, never deleted, at runtime; the
## editor and test fixtures keep the full deleted-file check.
static var _present := {}
const SHIPPED := "res://assets/data/"

## Only shipped data at runtime; the editor and test folders keep the full check.
func _cacheable() -> bool:
	return not Engine.is_editor_hint() and preset_path.begins_with(SHIPPED)

func resolve_preset() -> TilePreset:
	if not is_enabled(): return null
	# Holding the Resource also stops it being freed and re-parsed on every load.
	if _cacheable() and _present.has(preset_path): return _present[preset_path]
	var directory := preset_path.get_base_dir()
	if not DirAccess.dir_exists_absolute(directory): return null
	# A cached resource may outlive its file; the pool must reflect deletions.
	if not ResourceLoader.list_directory(directory).has(preset_path.get_file()): return null
	var preset := ResourceLoader.load(preset_path) as TilePreset
	if preset != null and _cacheable(): _present[preset_path] = preset
	return preset
