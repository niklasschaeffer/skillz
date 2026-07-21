---
name: personio-cdp-time-entry
description: "Type into Personio's React-controlled contenteditable spinbutton time fields using CDP Input.dispatchMouseEvent/dispatchKeyEvent instead of browseros act/fill/type which fail on these widgets"
---

## Problem
Personio's attendance day editor uses React-controlled `contenteditable` spinbutton widgets (role="spinbutton", contenteditable="true") for time entry (Stunden/Minuten). The standard browseros `act` tool approaches all fail:

- `fill` — sets DOM value but doesn't trigger React's `onInput` handler; React state stays at 0
- `type` — targets the currently focused element, not the specified ref; digits go to wrong field after auto-advance
- `execCommand('insertText')` — triggers React state but spinbutton auto-advances after first digit '0', so '08' becomes '0' in hours and '8' in minutes
- Calling React's `onInput` handler directly — crashes (expects native InputEvent with `data` property)

## Solution: CDP Input Events

Use `browser.cdp()` to send real browser-level input events that React must process. This works because CDP `Input.dispatchMouseEvent` and `Input.dispatchKeyEvent` simulate actual user input at the browser level.

### Prerequisites
- An expanded Personio row editor (click the row ref to open it)
- The CDP session attached to the Personio page target

### Step 1: Find the Personio CDP target

```js
const result = await browser.cdp('Target.getTargets');
const target = result.targetInfos.find(t => t.url?.includes('personio') && t.type === 'page');
const targetId = target.targetId;
```

### Step 2: Attach to the target

```js
const attachResult = await browser.cdp('Target.attachToTarget', { targetId, flatten: true });
const sessionId = attachResult.sessionId;
```

### Step 3: Get spinbutton coordinates

```js
const evalResult = await browser.cdp('Runtime.evaluate', {
  expression: `(() => {
    const row = document.querySelector('[role="row"][aria-expanded="true"]');
    if (!row) return JSON.stringify({error: 'no expanded row'});
    const spinbuttons = row.querySelectorAll('[role="spinbutton"]');
    const boxes = [];
    for (const sb of spinbuttons) {
      const rect = sb.getBoundingClientRect();
      boxes.push({
        label: sb.getAttribute('aria-label'),
        x: Math.round(rect.x + rect.width / 2),
        y: Math.round(rect.y + rect.height / 2)
      });
    }
    return JSON.stringify(boxes);
  })()`
}, sessionId);
const coords = JSON.parse(evalResult.result.value);
```

### Step 4: Type time values via CDP input events

The spinbutton auto-advances after 2 digits (hours→minutes). So type all 4 digits of a time value (e.g. "0830" for 08:30) into the first spinbutton — the widget auto-distributes them.

```js
async function clickAt(x, y) {
  await browser.cdp('Input.dispatchMouseEvent', {
    type: 'mousePressed', x, y, button: 'left', clickCount: 1, buttons: 1
  }, sessionId);
  await browser.cdp('Input.dispatchMouseEvent', {
    type: 'mouseReleased', x, y, button: 'left', clickCount: 1, buttons: 0
  }, sessionId);
}

async function typeChar(char) {
  await browser.cdp('Input.dispatchKeyEvent', {
    type: 'keyDown', key: char, code: `Digit${char}`
  }, sessionId);
  await browser.cdp('Input.dispatchKeyEvent', {
    type: 'char', key: char, code: `Digit${char}`, text: char, unmodifiedText: char
  }, sessionId);
  await browser.cdp('Input.dispatchKeyEvent', {
    type: 'keyUp', key: char, code: `Digit${char}`
  }, sessionId);
}

async function typeTime(x, y, digits) {
  await clickAt(x, y);
  await new Promise(r => setTimeout(r, 100));
  for (const char of digits) {
    await typeChar(char);
    await new Promise(r => setTimeout(r, 50));
  }
}

// Work start: 08:30 → click first hours field, type "0830"
await typeTime(coords[0].x, coords[0].y, '0830');
// Work end: 17:00 → click end hours field (3rd spinbutton), type "1700"
await typeTime(coords[2].x, coords[2].y, '1700');
// Break start: 13:00 → click break start hours (5th spinbutton), type "1300"
await typeTime(coords[4].x, coords[4].y, '1300');
// Break end: 13:30 → click break end hours (7th spinbutton), type "1330"
await typeTime(coords[6].x, coords[6].y, '1330');
```

### Step 5: Verify the values

```js
const verify = await browser.cdp('Runtime.evaluate', {
  expression: `(() => {
    const row = document.querySelector('[role="row"][aria-expanded="true"]');
    const spinbuttons = row.querySelectorAll('[role="spinbutton"]');
    return JSON.stringify(Array.from(spinbuttons).map(sb => ({
      label: sb.getAttribute('aria-label'), text: sb.textContent.trim()
    })));
  })()`
}, sessionId);
```

### Step 6: Set project and comment (these work with standard browseros `act`)

Use `mcp__browseros_snapshot` to get fresh refs, then:
- `act(kind: "fill", ref: commentRef, value: "PRO-10323")` — works for the text input
- `act(kind: "click", ref: projectComboboxRef)` then `act(kind: "click", ref: p2OptionRef)` — works for the dropdown

### Step 7: Save

`act(kind: "click", ref: saveButtonRef)` — the button shows `loading` then the row collapses with status `Ausstehend`.

## Multi-day filling — reliable approach

When filling multiple days, do NOT use a reusable helper function with automated row-ref capture — the "capture after expanded row" pattern is fragile because the row header line itself contains the ref string, causing form-element searches to match the header instead of children.

Instead, use explicit per-step with fresh snapshots:

1. **Find row ref**: `snap.text.split('\n').find(l => l.includes('N. Juli') && l.includes('collapsed') && l.includes('row'))` → extract ref
2. **Click row**: `browser.input(page).click(rowRef)` → wait 2s
3. **CDP fill times**: attach CDP session, get spinbutton coords, typeTime for each field
4. **Find form refs**: fresh snapshot, search for lines AFTER the expanded row header line (skip the header itself). Look for `Wählen Sie ein Projekt`, `Kommentar hinzufügen`, and `Speichern` button refs
5. **Set project + comment**: click project combobox → find option ref → click → fill comment textbox
6. **Save**: find fresh Speichern ref → click → wait 3s
7. **Verify**: find the day's row in collapsed state showing `Ausstehend`

### Two-segment days (split by ticket)

For days with different projects in the morning vs afternoon:

1. Fill segment 1 times (08:30–13:00) and break (13:00–13:30) as above
2. Find the standalone `Arbeit` button (NOT the combobox) in the form elements and click it to add a second work segment
3. Re-query spinbutton coordinates via CDP — now 12 spinbuttons: work1(0-3), break(4-7), work2(8-11)
4. Fill segment 2 times (13:30–17:00) using coords[8] and coords[10]
5. Get fresh refs for BOTH project comboboxes and comment textboxes
6. Set project/comment on segment 1, then project/comment on segment 2
7. Save

### Key ref-finding pattern

```js
// After getting fresh snapshot, find form element refs by scanning AFTER the expanded row line
const lines = snap.text.split('\n');
let foundRow = false;
const formRefs = [];
for (let i = 0; i < lines.length; i++) {
  if (lines[i].includes(rowRefId) && lines[i].includes('expanded')) {
    foundRow = true;
    continue; // skip the header line itself
  }
  if (foundRow) {
    if (lines[i].includes('Wählen Sie ein Projekt')) formRefs.push({type: 'project', ref: lines[i].match(/ref=(e\d+)/)?.[1]});
    if (lines[i].includes('Kommentar hinzufügen') && lines[i].includes('ref=')) formRefs.push({type: 'comment', ref: lines[i].match(/ref=(e\d+)/)?.[1]});
    if (lines[i].includes('"Speichern"') && lines[i].includes('button')) { formRefs.push({type: 'save', ref: lines[i].match(/ref=(e\d+)/)?.[1]}); break; }
  }
}
```

## Key Notes
- The spinbutton coordinate order is: work start h, work start m, work end h, work end m, break start h, break start m, break end h, break end m
- Click the HOURS field (odd indices: 0, 2, 4, 6) and type all 4 digits; the widget auto-advances hours→minutes
- The `char` event type is critical — without it, React doesn't register the input
- Small delays (50-100ms) between events improve reliability
- Project combobox and comment textbox work fine with standard `act` fill/type — only the spinbuttons need CDP
- After saving, the row collapses and shows `Ausstehend` (pending approval)
- When adding a second Arbeit segment, the standalone "Arbeit" button is a `button` element (not the `combobox` with label "Arbeit")
- The expanded row header line contains the row ref — form element searches must skip it and only collect subsequent lines
