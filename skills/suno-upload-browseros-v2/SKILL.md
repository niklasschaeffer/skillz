---
name: suno-upload-browseros-v2
description: Upload a prompt.md to Suno Create using Browseros MCP tools instead of Chrome puppeteer
---

# Upload Suno Prompts via Browseros MCP

Use Browseros MCP tools to automate uploading a prompt.md file to Suno's Create interface. This is an alternative to the Chrome/puppeteer-based suno-upload skills, using the browseros MCP server (snapshot/act/navigate/evaluate/screenshot/grep/wait).

## Prerequisites

- Browseros MCP server connected with a logged-in Suno session
- A prompt.md file with structured prompt sections (genre, vocal, instrumentation, production, mood) and lyrics with meta tags

## Workflow

### 1. Open Suno Create

```
mcp__browseros_navigate(page, action="url", url="https://suno.com/create")
```

Wait for the form to load — look for the "Advanced" tab and textareas.

### 2. Identify Form Fields

The Create page has 4 textareas (in order):
1. **Lyrics** — placeholder starts with `[Verse]`
2. **Styles** — placeholder contains random style suggestions (e.g. "belebend, akkordeon...")
3. **Song Title** — placeholder "Song Title (Optional)" (may be a regular textbox, not textarea)
4. **Enhance lyrics** — placeholder "Enhance lyrics..."

Use `mcp__browseros_evaluate` to find them:
```javascript
const allTextareas = Array.from(document.querySelectorAll('textarea'));
return allTextareas.map(t => ({ placeholder: t.placeholder?.substring(0,80), value: t.value?.substring(0,50) }));
```

### 3. Fill Styles and Lyrics (React Native Value Setter)

Suno uses React — standard `type` or `fill` actions may not register. Use the React native value setter:

```javascript
function setReactValue(el, value) {
  const nativeInputValueSetter = Object.getOwnPropertyDescriptor(window.HTMLTextAreaElement.prototype, 'value').set;
  nativeInputValueSetter.call(el, value);
  el.dispatchEvent(new Event('input', { bubbles: true }));
  el.dispatchEvent(new Event('change', { bubbles: true }));
}

const allTextareas = Array.from(document.querySelectorAll('textarea'));
const stylesTA = allTextareas.find(t => t.placeholder && t.placeholder.includes('belebend')); // adjust placeholder match
const lyricsTA = allTextareas.find(t => t.placeholder && t.placeholder.includes('[Verse]'));

setReactValue(stylesTA, yourStylesText);
setReactValue(lyricsTA, yourLyricsText);
```

### 4. Fill Title

Use `mcp__browseros_act` with `kind="fill"` on the title textbox (ref from snapshot).

### 5. Expand More Options

Click the "More Options" button to reveal:
- Exclude styles textbox
- Male/Female vocal gender buttons
- Weirdness slider
- Style Influence slider

### 6. Set Exclude Styles

Use `mcp__browseros_act` with `kind="fill"` on the exclude styles textbox.

### 7. Set Vocal Gender

Click "Female" or "Male" button. Verify selection by checking button class — selected button has `variant-standard`, unselected has `variant-tertiary`.

### 8. Set Sliders (Coordinate-Based Drag)

Suno sliders are custom DIVs, not range inputs. Use `mcp__browseros_evaluate` to get slider bounding rects:

```javascript
const sliders = Array.from(document.querySelectorAll('[role="slider"]'));
return sliders.map(s => ({
  ariaLabel: s.getAttribute('aria-label'),
  rect: { x: s.getBoundingClientRect().x, y: s.getBoundingClientRect().y, width: s.getBoundingClientRect().width }
}));
```

Calculate target coordinates:
- targetX = rect.x + (rect.width * percentage)
- targetY = rect.y + (rect.height / 2)

Use `mcp__browseros_act` with `kind="drag_at"`:
```
mcp__browseros_act(page, kind="drag_at", startX=sliderX, startY=sliderY, endX=targetX, endY=sliderY)
```

**Important:** Dragging from the left edge may overshoot to 100%. If so, drag back from the right edge to the target position.

Verify slider values by checking the thumb element's `left` style:
```javascript
const sliders = Array.from(document.querySelectorAll('[role="slider"]'));
return sliders.map(s => {
  const thumb = s.querySelector('.css-1pp82ot'); // thumb class may vary
  return { ariaLabel: s.getAttribute('aria-label'), thumbLeft: thumb?.getAttribute('style') };
});
```

### 9. Verify Model

Check that the model button shows the correct version (e.g. "v5.5"). If wrong, click it to cycle.

### 10. Submit

Click the "Create song" button. Verify submission by:
- Credits decreasing (check the credits button text)
- Song title appearing in the playbar
- "Loading song" / "Loading waveform" statuses appearing

Wait 1-2 minutes for generation to complete. Like/Dislike buttons becoming enabled indicates clips have finished generating.

### 11. Get Song URL

```javascript
const playbarLinks = Array.from(document.querySelectorAll('a[href*="/song/"]'))
  .filter(a => a.getAttribute('aria-label')?.includes(songTitle))
  .map(a => ({ href: a.getAttribute('href') }));
return playbarLinks;
```

## Extracting Styles from Existing Songs

To copy the exact style prompt from an existing Suno song:

1. Navigate to the song page: `https://suno.com/song/{songId}`
2. Click the "Toggle song details panel" button
3. Find and click the "Copy styles to clipboard" button
4. Read the clipboard:
```javascript
const text = await navigator.clipboard.readText();
return text;
```

## Auto-Trash Warning

Suno automatically deletes prior song generations when a new song with the same title is submitted. If re-generating with the same title, previous versions will be moved to trash. There is no trash UI — recovery requires contacting Suno support.

## Slider Precision Notes

Coordinate-based dragging is imprecise — expect ±2-5% variance from target. This is acceptable for Weirdness and Style Influence parameters. If exact values are critical, multiple drag attempts may be needed.
