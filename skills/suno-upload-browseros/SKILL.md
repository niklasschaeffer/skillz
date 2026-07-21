---
name: suno-upload-browseros
description: "Upload a Suno prompt.md to suno.com/create via browseros MCP tools — fills all form fields including React sliders using coordinate-based dragging, with German UI label mapping, language switching guidance, auto-trash prevention, and slider failure handling"
---

# Suno Upload via BrowserOS MCP

Upload a `prompt.md` file to suno.com/create using the browseros MCP tools (not Chrome MCP).

## When to Use
- After creating a Suno prompt with the suno-song-creator skill
- User says "upload to Suno", "submit to Suno", "create on Suno"
- Requires: browseros MCP server connected, user logged into suno.com

## Prerequisites
- browseros MCP tools available (list_pages, new_page, take_snapshot, click, fill, evaluate_script, drag_at, etc.)
- User must be logged into suno.com in the browser
- User must have Suno credits

## ⚠️ CRITICAL: Auto-Trash Prevention

**Suno automatically moves previous song generations to trash when you submit a new song with the same title.** This includes unrelated songs that happen to share a title pattern. The trash notification appears with an "Undo" button but expires after ~30 seconds. Once expired, recovery requires contacting Suno support — there is no trash section in the Library or History tabs.

**Prevention strategies:**
1. **Use unique titles for each submission** — e.g. "While the Machines Learn v2", "v3" instead of reusing the same title
2. **Click Undo immediately** on any "moved to trash" notifications if you want to keep the previous version
3. **Rename previous songs** before submitting a new version with the same title
4. **Warn the user** before re-submitting with the same title that previous generations may be auto-trashed

## Switching UI Language (Optional)

Suno's interface language can be switched to German (or other languages). This changes UI labels but does NOT change the singing language — that's determined by the lyrics text and the "German language vocals" descriptor in the structured prompt.

**To switch to German:**
1. Click the profile menu button (top-left, shows username/avatar)
2. Click "Language" menuitem in the dropdown
3. Search DOM for "Deutsch" and click it (it's a menuitemradio element)
4. UI labels change immediately: Songtext, Stile, Weitere Optionen, Song erstellen, etc.

**English → German UI label mapping:**
| English | German | Notes |
|---------|--------|-------|
| Lyrics | Songtext | Textarea placeholder changes to "Strophe" |
| Styles | Stile | Textarea placeholder changes to German style suggestions |
| More Options | Weitere Optionen | Expands Exclude/Gender/Sliders |
| Exclude styles | Stile ausschließen | Same field, German label |
| Male / Female | Männlich / Weiblich | Gender buttons |
| Weirdness | Seltsamkeit | Slider aria-label changes |
| Style Influence | Stileinfluss | Slider aria-label changes |
| Song Title | Song-Titel | Placeholder text changes |
| Create song | Song erstellen | Submit button |
| Clear all | Alle Formular-Eingaben leeren | Clear button |
| Credits remaining | Verbleibende Credits | Credits display |
| Simple / Advanced | Einfach / Erweitert | Mode tabs |

**IMPORTANT for slider queries on German UI:**
The slider aria-labels change when the UI language switches. Use the German labels:
- `document.querySelector('[role="slider"][aria-label="Seltsamkeit"]')` for Weirdness
- `document.querySelector('[role="slider"][aria-label="Stileinfluss"]')` for Style Influence

**IMPORTANT for textarea finding on German UI:**
The lyrics textarea placeholder changes from "Verse" to "Strophe". When writing language-agnostic JavaScript, check for both:
```javascript
const lyricsTextarea = Array.from(document.querySelectorAll('textarea'))
  .find(t => t.placeholder.includes('Strophe') || t.placeholder.includes('Verse'));
```

**Forcing German singing language:**
Adding "German language vocals" to the vocal descriptor in the structured prompt helps Suno's style-mesh align with German pronunciation. This is separate from the UI language setting — the structured prompt should always stay in English (it's Suno metadata), but the "German language vocals" prefix signals the target singing language.

## Workflow

### 1. Parse the prompt.md file
Extract from the markdown:
- **Title**: from YAML frontmatter `title:` field
- **Model**: from `**Model:**` line (e.g., "v4.5+", "v5", "v5.5")
- **Weirdness**: from parameters section (use midpoint if range, e.g., "55-65%" → 60)
- **Style Influence**: same approach as Weirdness
- **Vocal Gender**: from parameters (Female or Male)
- **Exclude Styles**: comma-separated list from parameters
- **Structured Prompt**: the 5-line block under `### Structured Prompt` (genre/vocal/instrumentation/production/mood)
- **Lyrics**: everything under `## Lyrics` — REMOVE the `///*****///` divider line, KEEP all meta tags and blank lines

### 2. Open the Create page
```
mcp__browseros_new_page(url: "https://suno.com/create")
```
Take a snapshot to confirm it loaded in Advanced (Erweitert) mode.

**Note:** The model selection persists from the previous session. If you already used v4.5+ in a prior submission, navigating to a fresh /create URL will still show v4.5+ — no need to re-select it.

### 3. Select the model (if needed)
The model button is at the top (e.g., `[38] button "v5.5"`). Click it to open the dropdown.
- Take a snapshot after clicking to see all model options
- Find the target model button (e.g., `[2752] button "v4.5+ Pro..."`)
- Click it
- Verify the model button text changed to the target model

### 4. Fill lyrics textarea
The lyrics textarea has a placeholder containing "Verse" (English) or "Strophe" (German). Character-by-character typing times out for long lyrics. Use the React native value setter via JavaScript:

```javascript
(() => {
  const textarea = Array.from(document.querySelectorAll('textarea'))
    .find(t => t.placeholder.includes('Strophe') || t.placeholder.includes('Verse'));
  const nativeInputValueSetter = Object.getOwnPropertyDescriptor(window.HTMLTextAreaElement.prototype, 'value').set;
  nativeInputValueSetter.call(textarea, LYRICS_TEXT_HERE);
  textarea.dispatchEvent(new Event('input', { bubbles: true }));
  textarea.dispatchEvent(new Event('change', { bubbles: true }));
  return 'SET: ' + textarea.value.length + ' chars';
})()
```

### 5. Fill Styles field
The Styles textbox has a placeholder with style suggestions (varies by UI language). Use the same React native value setter approach with the structured prompt block (all 5 lines, no blank lines between them).

**Tip:** You can batch-set lyrics, styles, and title in a single `evaluate_script` call to save round-trips.

### 6. Fill Song Title
The title input has placeholder "Song Title (Optional)" (English) or "Song-Titel (optional)" (German). Use React native value setter with language-agnostic search:

```javascript
const titleInput = Array.from(document.querySelectorAll('input'))
  .find(i => i.placeholder && (i.placeholder.includes('Song-Titel') || i.placeholder.includes('Song Title')));
```

### 7. Expand More Options (Weitere Optionen)
Click the "More Options" / "Weitere Optionen" button to reveal Exclude Styles, Vocal Gender, Weirdness, and Style Influence.

### 8. Fill Exclude Styles (Stile ausschließen)
Use `mcp__browseros_fill` with `clear: true` — this field is short enough for character typing.

### 9. Select Vocal Gender
Click "Female" / "Weiblich" or "Male" / "Männlich" button.

### 10. Set sliders (Weirdness/Seltsamkeit and Style Influence/Stileinfluss)
Suno sliders are React components — standard input methods fail. Use coordinate-based dragging:

**Step A**: Calculate coordinates with JavaScript (use language-appropriate aria-label):
```javascript
// English UI:
const slider = document.querySelector('[role="slider"][aria-label="Weirdness"]');
// German UI:
const slider = document.querySelector('[role="slider"][aria-label="Seltsamkeit"]');

// Language-agnostic:
const slider = document.querySelector('[role="slider"][aria-label="Weirdness"]') || 
               document.querySelector('[role="slider"][aria-label="Seltsamkeit"]');

const thumb = slider.children[slider.children.length - 1];
const sRect = slider.getBoundingClientRect();
const tRect = thumb.getBoundingClientRect();
return JSON.stringify({
  thumbStartX: tRect.x + tRect.width/2,
  thumbStartY: tRect.y + tRect.height/2,
  targetX: sRect.x + (sRect.width * TARGET_PERCENT / 100),
  targetY: sRect.y + sRect.height/2
});
```

**Step B**: Drag using `mcp__browseros_drag_at` with the calculated start/target coordinates.

**Step C**: Verify the percentage changed in the snapshot (look for `clickable "60%"` entries).

Repeat for Style Influence / Stileinfluss slider.

**⚠️ CRITICAL: Slider overshoot can happen!**
The drag may overshoot the target (e.g., dragging to 60% lands at 100%). This happens when the drag velocity or the React slider's snap behavior causes the thumb to jump past the target. 

**Fix:** Re-calculate the thumb position (it will now be at the overshoot location), then drag BACK to the correct target coordinate. The correction drag is reliable — overshooting only happens on the initial drag from 50% to a higher value, not on correction drags.

**⚠️ CRITICAL: Slider may not register at all (complete failure mode)!**
In some page loads, neither `drag_at` nor `click_at` will register on the slider — the value stays at 50% regardless of drag distance or direction. This is a React state synchronization issue that appears intermittent. When this happens:
1. Try `mcp__browseros_drag` with `sourceElement` instead of `drag_at` with coordinates
2. Try dragging far past the target (to 100%) then back — sometimes the large distance forces React to register
3. If all attempts fail, **submit with the slider at 50%** — the structured prompt and lyrics carry most of the creative direction. A 10-15% deviation in Weirdness or Style Influence won't significantly affect the output.
4. Do NOT spend more than 3-4 attempts on sliders — the opportunity cost of wasted time exceeds the marginal creative impact of precise slider values.

### 11. Verify all fields
Take a snapshot and confirm:
- Model button shows correct version
- Lyrics textarea has the full lyrics
- Styles textbox has the structured prompt
- Title has the song name
- Exclude Styles has the comma-separated list
- Vocal Gender button is selected
- Weirdness shows correct percentage (or 50% if sliders failed)
- Style Influence shows correct percentage (or 50% if sliders failed)

### 12. Get user confirmation
Ask the user before clicking Create (spends credits).

### 13. Submit
Click the "Create song" / "Song erstellen" button. After clicking:
- Check credits decreased (confirms submission accepted — 10 credits per generation = 2 songs)
- Wait ~5-10 seconds
- Take a snapshot to see new songs appearing in the library (status: "Loading song")

### 14. Extract song URLs
```javascript
(() => {
  const links = document.querySelectorAll('a[href*="/song/"]');
  const urls = [];
  links.forEach(link => {
    const href = link.getAttribute('href');
    if (href && href.includes('/song/') && !urls.includes(href)) urls.push(href);
  });
  return JSON.stringify(urls);
})()
```

Full URLs: `https://suno.com/song/{song-id}`

**Note:** Song URLs may not appear immediately for newly submitted songs while they're still rendering. Check https://suno.com/me if URLs aren't extractable yet.

## Key Learnings

1. **Long text fields**: Use React native value setter via `evaluate_script`, NOT `mcp__browseros_fill` — character-by-character typing times out for lyrics (>300 chars).

2. **Short text fields**: `mcp__browseros_fill` works fine for Exclude Styles (short text).

3. **Model dropdown**: Click the model button to open dropdown, then snapshot to see options, then click the target model option element. Model selection persists across navigations to /create within the same session.

4. **Sliders**: Must use coordinate-based dragging. Calculate thumb position and target position with `getBoundingClientRect()`, then `drag_at` from thumb center to target X. Standard ARIA/keyboard methods don't update React state. Slider aria-labels change with UI language (Weirdness→Seltsamkeit, Style Influence→Stileinfluss).

5. **Slider overshoot**: The initial drag from 50% to a higher value (e.g., 60%) can overshoot to 100%. Always verify the percentage after dragging. If overshoot occurs, re-calculate coordinates and drag back to the correct position — correction drags are reliable.

6. **Slider complete failure**: In some page loads, sliders won't register any drag or click input at all. After 3-4 failed attempts, submit with sliders at 50% — the structured prompt carries most of the creative direction.

7. **Form doesn't clear on submit**: Suno keeps form contents after clicking Create. Verify submission success by checking credits decreased.

8. **Songs appear immediately**: After clicking Create, two new clips appear in the library section within seconds, initially with "Loading song" status while waveforms render.

9. **Batch text field setting**: You can set lyrics, styles, and title in a single `evaluate_script` call by chaining the three native value setter operations. This saves round-trips and is more reliable than separate calls.

10. **Auto-trash on re-submission**: Suno auto-trashes previous generations when you submit a new song with the same title. Use unique titles (v2, v3) to prevent this. See the auto-trash prevention section above.

11. **UI language switching**: The Suno interface language can be switched via Profile menu → Language → Deutsch (or other language). This changes all UI labels and aria-labels but does NOT change the singing language. For German vocals, add "German language vocals" to the structured prompt's vocal descriptor. All JavaScript element queries must use language-appropriate labels after switching.

12. **Singing language vs UI language**: The UI language setting only changes interface labels. Suno determines the singing language from the lyrics text itself. Adding "German language vocals" to the vocal descriptor in the structured prompt reinforces the target singing language in Suno's style-mesh. The structured prompt should stay in English (it's Suno metadata), only the vocal language prefix changes.

## Error Handling

- **Model dropdown click misses**: The dropdown options appear below the button. Take a snapshot after opening to get element IDs for each model option.
- **Slider overshoot**: Re-calculate coordinates from the overshoot position and drag back. See Step 10 warning above.
- **Slider complete failure**: Try element-based drag, then large-distance drag, then submit at 50%. See Step 10 warning above.
- **No credits**: The Create button may be disabled or an error notification appears. Check credits button text.
- **Lyrics not set**: If the native value setter didn't work, try focusing the textarea first, then setting value.
- **Song URLs not extractable**: New songs may take 1-2 minutes before their URLs appear as links. Direct user to https://suno.com/me.
- **Language-specific element queries fail**: If you switched the UI to German, all aria-labels and placeholders change. Use language-agnostic JavaScript that checks for both English and German strings.
- **Previous songs auto-trashed**: If you see "moved to trash" notifications after submission, click "Undo" immediately. To prevent this, use unique titles for each submission.
