class_name LlmProvider
extends Node
## The one seam between the game and a language model (DIALOGUE_DESIGN.md §3). A
## request is provider-neutral: {model, effort, max_tokens, system: [stable layers],
## history: [{who: "player"|"npc", text}], message, context, schema}. An adapter
## turns it into its own API's format; nothing else in the game knows which one it is.

## More of the raw reply arrived (streaming).
signal delta(more: String)
## The reply is complete: {raw, stop, usage: {in, cached, wrote, out}}.
signal done(result: Dictionary)
## It did not work: "key", "credit", "busy", "offline", "bad".
signal failed(kind: String)

func send(_request: Dictionary) -> void:
	pass

func cancel() -> void:
	pass

func is_available() -> bool:
	return false
