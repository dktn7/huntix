class_name Decoy
extends Node3D

## Shadow Clone body: a violet copy of Dabik's current sprite frame that stands
## still and draws enemy attention until its time runs out. It copies the
## portrait sheet, frame, offset and pixel size of the source sprite, so the
## clone keeps Dabik's proportions without new art. It has no `Health`, so
## enemy swings and bolts aimed at it do nothing.

## True while enemies may target the clone. Enemies check `target.alive`.
var alive := true

var _sprite: Sprite3D


## Builds the copy from `source` (the player's Sprite3D).
func setup(source: Sprite3D) -> void:
	if source == null:
		return
	_sprite = Sprite3D.new()
	_sprite.texture = source.texture
	_sprite.hframes = source.hframes
	_sprite.vframes = source.vframes
	_sprite.frame = source.frame
	_sprite.flip_h = source.flip_h
	_sprite.pixel_size = source.pixel_size
	_sprite.offset = source.offset
	_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sprite.modulate = Color(0.58, 0.28, 1.0, 0.72)
	add_child(_sprite)


## Ends the clone: it stops being a target, then fades out and frees itself.
func dismiss() -> void:
	if not alive:
		return
	alive = false
	if _sprite == null:
		queue_free()
		return
	var fade := create_tween()
	fade.tween_property(_sprite, "modulate:a", 0.0, 0.2)
	fade.tween_callback(queue_free)
