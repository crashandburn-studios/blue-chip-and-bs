class_name BarkKeyList
extends RefCounted
## Typed-array wrapper so bark keys can live as a typed [Dictionary] value.
##
## Godot does not support nested typed collections (e.g.
## [code]Dictionary[String, Array[String]][/code]) — see
## godot-proposals#12224. Wrapping [code]Array[String][/code] in an object
## lets [member SceneActManager._bark_keys] stay a fully typed
## [code]Dictionary[String, BarkKeyList][/code].
##
## Usage example:
##   [codeblock]
##   var list := BarkKeyList.new(["bark_a", "bark_b"])
##   print(list.keys[0])  # "bark_a"
##   [/codeblock]

var keys: Array[String] = []

func _init(initial_keys: Array[String] = []) -> void:
	keys = initial_keys
