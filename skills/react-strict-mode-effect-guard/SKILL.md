---
name: react-strict-mode-effect-guard
description: "Fix React effects that silently skip execution because a useRef 'run once' guard survives Strict Mode's double mount."
---

# React Strict Mode Effect-Guard Hazard

## When to use
An effect is supposed to run exactly once after mount, but it never fires despite all dependency conditions being met. Common in Next.js with `reactStrictMode: true`.

## Root cause
Placing a `useRef` guard inside the effect body means the ref flips to `true` on Strict Mode's first effect invocation. Strict Mode then unmounts and remounts the component; the `useRef` object persists, so the second effect sees `ref.current === true` and returns early. The guarded action never runs.

## Bad pattern
```tsx
const startedRef = useRef(false)
useEffect(() => {
  if (startedRef.current) return
  startedRef.current = true
  // one-time action
}, [])
```

## Good pattern
Replace the ref guard with React state so the flag is part of render state and re-initialized correctly on remount:

```tsx
const [hasStarted, setHasStarted] = useState(false)
useEffect(() => {
  if (hasStarted) return
  setHasStarted(true)
  // one-time action
}, [hasStarted])
```

Alternatively, if the action is idempotent, remove the guard and let it run; if not, use state.

## Verification
- Rebuild if the app runs in Docker; HMR/bind mounts may not pick up client-only changes.
- Use BrowserOS/eval to confirm the guarded action actually executed (DOM changes, network calls, etc.).

## Related smell
A parent component that gates a child mount behind a "modal dismissed" flag but never flips the flag when the modal decides not to render. Fix: expose a callback and call it from all "no-show" branches (already dismissed, Pro user, org access, still loading, etc.).
