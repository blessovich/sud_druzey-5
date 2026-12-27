class_name GooseEmotion
extends Resource
## Визуальное состояние лица. Новая эмоция = новый .tres.

@export var eyes: Texture2D
@export var pupils: Texture2D  ## Пусто, если глаза закрыты.
@export var brows: Texture2D
@export var beak: Texture2D
@export var show_cheeks := true
@export var show_tears := false
@export var show_anger := false
