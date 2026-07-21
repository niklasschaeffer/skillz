---
name: omp-built-in-extension
description: Add a built-in feature extension to oh-my-pi (can1357/oh-my-pi) gated on a TUI setting
---

# Add a Built-in Extension to oh-my-pi

Use when integrating a feature as a first-party built-in (not a plugin) into `@oh-my-pi/pi-coding-agent`, gated on a TUI setting.

## Architecture (verified 2026-06-28)

The live runtime uses `ExtensionRunner` from `extensibility/extensions/`, NOT the legacy `HookRunner` from `extensibility/hooks/` (orphaned).

## Steps

1. **Create `src/<feature>/` module** with an `index.ts` exporting `create<Feature>Extension: ExtensionFactory`. The factory receives `ExtensionAPI` — use `api.on("tool_result", ...)`, `api.on("session_start", ...)`, `api.registerCommand(...)`, `api.setWidget`, `api.sendMessage`, `api.appendEntry`. Template: `src/autoresearch/index.ts`.

2. **Register in `sdk.ts`** (~line 1816, inside the `inlineExtensions` block):
```ts
if (settings.get("<feature>.enabled")) {
  inlineExtensions.push((await import("./<feature>")).create<Feature>Extension);
}
```
Lazy-load via `await import()` — same pattern as autoresearch.

3. **Add settings** in `src/config/settings-schema.ts` (before the closing `} as const;`):
```ts
"<feature>.enabled": { type: "boolean", default: false, ui: { tab: "tools", group: "<Feature>", label: "...", description: "..." } },
"<feature>.subOption": { type: "string", default: undefined, ui: { ..., condition: "<feature>Active" } },
```

4. **Add tab group** to `TAB_GROUPS` in the same file — add your group name to the `tools` array (alphabetical-ish, before "Developer").

5. **Add condition** in `src/modes/components/settings-defs.ts` `CONDITIONS` map:
```ts
<feature>Active: () => { try { return Settings.instance.get("<feature>.enabled") === true; } catch { return false; } },
```

6. **Add dependency** to `packages/coding-agent/package.json` `optionalDependencies` as `"<pkg>": "catalog:"` and add the version to the root `package.json` `catalog` block.

7. **Verify**: `bun install`, `bun run check:types` (tsgo), `bunx biome check src/<feature> ...`, `bun test test/<feature>/...`.

## Key types
- `ExtensionFactory = (pi: ExtensionAPI) => void | Promise<void>`
- `ExtensionHandler<E, R> = (event: E, ctx: ExtensionContext) => Promise<R | void> | R | void`
- `ToolResultEventResult`: `{ content?, details?, isError? }` — return from tool_result handler to modify result
- `ExtensionContext`: `{ ui, cwd, sessionManager, hasUI, ... }`
- `CustomMessage.sendMessage` requires `display: boolean` field

## Gotchas
- `sendMessage` Pick requires `display` (and optionally `attribution`) — omitting it is a type error.
- Biome enforces `useLiteralKeys` — use `obj.key` not `obj["key"]` for string-literal keys on records.
- Biome enforces `Promise.withResolvers()` over `new Promise((resolve) => ...)`.
- Don't guard `clearTimeout`/`clearInterval` with truthiness checks — they're no-ops on null/undefined.
- `await import()` is allowed here (matches the established autoresearch lazy-load pattern) despite the no-dynamic-import rule.
- Tests live in `packages/coding-agent/test/<feature>/` and import from `../../src/<feature>/...`.
