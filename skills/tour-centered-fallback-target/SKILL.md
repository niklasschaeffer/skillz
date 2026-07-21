---
name: tour-centered-fallback-target
description: Keep tour tooltips in the viewport for welcome/completion steps that have no specific DOM element to highlight.
---

# Centered Fallback Target for Tour Steps

## When to use
A tour library (e.g., react-tourlight, Driver.js, React Joyride) positions its tooltip relative to a `target` element. When a step has no real element to highlight (welcome, completion, route-level announcements), passing `body` or `undefined` often places the tooltip off-screen, usually above the viewport.

## Pattern
Render a tiny, invisible, centered anchor element and point empty-selector steps at it.

```tsx
const CENTER_TARGET_SELECTOR = '[data-tour-fallback-target]'

export function OnboardingTour() {
  const steps = tourConfig.map((step) => ({
    ...step,
    target: step.element_selector?.trim() || CENTER_TARGET_SELECTOR,
  }))

  if (steps.length === 0) return null

  return (
    <>
      <div
        data-tour-fallback-target
        aria-hidden="true"
        className="fixed top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-1 h-1 pointer-events-none opacity-0"
      />
      <SpotlightTour steps={steps} />
    </>
  )
}
```

## Why this works
- The anchor is centered in the viewport using `fixed` + `-translate-x-1/2 -translate-y-1/2`.
- The tour library computes the tooltip position relative to this element, so the popover stays in the viewport.
- The anchor has `pointer-events-none opacity-0`, so it is invisible and does not interfere with interaction.

## Verification
Check the tooltip bounding rect after the tour starts:
- `top`, `left`, `bottom`, `right` should all be within `window.innerWidth` / `window.innerHeight`.
- The user should see the step content without scrolling.

## Related fix
If the tour uses a `useRef` target, ensure the ref is attached to a rendered DOM node before `start()` is called. When in doubt, prefer a stable selector string so the library can retry resolution with its own `waitForElement` helper.
