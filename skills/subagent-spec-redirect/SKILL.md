---
name: subagent-spec-redirect
description: How to correct a spec for a running task subagent after dispatch (and when to respawn vs. fix in place).
---

# Redirecting a running subagent after a spec change

## Symptom
You dispatch a subagent with a spec, then realize mid-flight that a key implementation choice is wrong (e.g. user said "use the ollama library, not httpx" after the agent already started). The agent is `running` and not yet at a yield point.

## Pattern that works

1. `irc list` to confirm the agent is still running (not idle/parked).
2. `irc send` to the agent with the full correction — same detail level as the original spec.
3. The message is `injected` at the agent's next turn boundary. If the agent is in the middle of a long tool call, it picks it up as soon as that finishes.
4. **Do NOT** assume the agent will see the message in time. If the agent is already past the file it would have changed, you'll get a final result that didn't incorporate your fix.
5. After the agent yields, **verify** by reading the actual file (don't trust the self-reported summary). If the spec change wasn't applied, respawn with a fresh focused spec — don't try to patch around the existing work.

## When to respawn vs. when to fix in place
- Respawn if the change touches the implementation throughout (different library = different error model = different return types = different tests). Cheaper than re-reading the existing file to find every call site.
- Fix in place if the change is mechanical (rename a symbol, drop an unused import, swap a constant). Use `edit` directly.
- Always verify the result with a real test or a real call to the changed function.

## Anti-pattern
Sending the spec change to one agent and hoping the other 5 in-flight agents automatically pick it up. They won't — each is its own conversation. Message every agent that needs to know.
