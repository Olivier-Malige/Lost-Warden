class_name EffectsQuality
extends RefCounted

# Effects read this flag when they spawn, and nodes in GROUP are told when it changes, so the menu
# option applies at once. A plain class keeps effect scripts free of autoload identifiers.
const GROUP := &"effects_quality"

static var reduced := false
