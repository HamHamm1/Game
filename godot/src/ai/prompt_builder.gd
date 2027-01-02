class_name PromptBuilder
extends RefCounted
## Turns the layers (rules, policy, character, now, history, the player's words) into a
## provider-neutral request. Sends nothing. The player's words are only ever the
## player's message, never part of the instructions (DIALOGUE_DESIGN.md §6, §11).

static func build(config: AiConfig, profile: Dictionary, now: Array[String], history: Array, message: String) -> Dictionary:
	var d := config.defaults
	var info := config.model_info()
	return {
		"model": info["id"], "fallbacks": bool(info.get("fallbacks", false)),
		"effort": d["effort"], "max_tokens": d["max_tokens"],
		"system": ["\n".join(d["rules"] + d["policy"]), "\n".join(profile["character"])],
		"history": history,
		"message": message.left(int(d["message_limit"])),
		"context": "สถานการณ์ตอนนี้ (ข้อมูลจากเกม เชื่อถือได้):\n" + "\n".join(now),
		"schema": schema(Together.ids(String(profile["id"]))),
	}

## `ids`: every activity of this villager, so the schema (and the cache) stays the same;
## which of them are possible now is said in the context.
static func schema(ids: Array) -> Dictionary:
	return {"type": "object", "additionalProperties": false,
		"required": ["dialogue", "emotion", "relationship_event", "memory", "proposal"],
		"properties": {
			"dialogue": {"type": "string"},
			"emotion": {"type": "string", "enum": ReplyCheck.EMOTIONS.keys()},
			"relationship_event": {"type": "string", "enum": ReplyCheck.EVENTS},
			"memory": {"type": "string"},
			"proposal": {"type": "string", "enum": ["none"] + ids}}}
