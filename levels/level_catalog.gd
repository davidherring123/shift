class_name LevelCatalog
extends Resource
## Ordered list of playable levels. The array order is the menu order; add
## LevelDefinition resources in the order they should be presented.

@export var definitions: Array[LevelDefinition] = []


func get_definition(id: String) -> LevelDefinition:
	for definition in definitions:
		if definition and definition.id == id:
			return definition
	return null


func has_definition(id: String) -> bool:
	return get_definition(id) != null


func get_scene(id: String) -> PackedScene:
	var definition := get_definition(id)
	if definition:
		return definition.scene
	return null


func get_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for definition in definitions:
		if definition and not definition.id.is_empty():
			ids.append(definition.id)
	return ids


func get_size() -> int:
	return definitions.size()


## Returns human-readable problems without mutating the catalog. An empty array
## means every entry has a unique, non-empty id and a scene.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	var seen: Dictionary = {}
	for index in definitions.size():
		var definition := definitions[index]
		if definition == null:
			errors.append("Definition %d is null." % index)
			continue
		if definition.id.is_empty():
			errors.append("Definition %d has an empty id." % index)
		elif seen.has(definition.id):
			errors.append("Duplicate level id: %s" % definition.id)
		else:
			seen[definition.id] = true
		if definition.scene == null:
			errors.append("Level %s has no scene." % definition.id)
	return errors
