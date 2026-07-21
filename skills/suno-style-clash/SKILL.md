---
name: suno-style-clash
description: "Create a new Suno song by deliberately clashing two existing songs' styles from the user's library — merge their genres, instrumentation, exclusions, and vocal approaches into a rare genre pairing"
---

# Suno Style Clash

Create a new Suno song by deliberately clashing two existing songs' styles from the user's library. This produces a rare genre pairing that forces Suno into a creative corner where neither style's defaults dominate.

## When to Use

- User wants a "style clash" or "style mix" between two existing songs
- User references two songs/styles they want combined
- User wants to escape genre gravity by pairing genres that don't normally co-occur

## Procedure

### 1. Locate Both Source Songs

Find both prompt files in the user's song library:
```
find ~/.songs -name "prompt.md" -path "*{song-name-slug}*"
```
Read both files to extract:
- Structured prompt (genre, vocal, instrumentation, production, mood)
- Exclude styles list
- Model and parameters
- Vocal persona and lyric style

### 2. Identify Each Style's DNA

Split each song's contributions into categories:

**Genre/Instrumentation contributions:**
- What synths, bass, percussion, and production techniques does each style bring?
- Which elements are unique to each style vs. shared?

**Example (synthwave × EBM):**
- Synthwave contributes: uplifting arpeggios, analog synth pads, euphoric build, reverb-drenched vocals, dramatic dynamic contrast
- EBM/industrial contributes: four-on-the-floor kick, TB-303 acid bass, metallic clank percussion, power chord stabs, gang-vocal chants, tape saturation, punchy low-end

### 3. Merge Exclusion Lists

Combine both songs' exclusion lists, deduplicate:
```
Song A exclusions: Pop, Schlager, Euro-Pop, Acoustic, Folk...
Song B exclusions: Acoustic, Live Drums, Acoustic Guitar, Organic, Soft...
Merged: Pop, Schlager, Euro-Pop, Acoustic, Folk, Live Drums, Acoustic Guitar, Organ, Soft, Organic...
```

### 4. Build the Clash Prompt

Write a new structured prompt that fuses both styles. Key phrasing: "X meets Y" or "X with Y energy."

**Template:**
```
genre: "{styleA} meets {styleB}, {shared_descriptors}, {styleA_element}, {styleB_element}, {arc_descriptor}"
vocal: "{base_persona}, {styleA_vocal_technique}, {styleB_vocal_technique}, {emotional_arc}"
instrumentation: "{styleA_instruments}, {styleB_instruments}, {shared_elements}"
production: "{styleA_production}, {styleB_production}, {clash_dynamic}"
mood: "{styleA_mood}, {styleB_mood}, {thematic_arc}"
```

**Critical:** Verify character count with `count-prompt.py` — must be ≤1000. The merged prompt is typically 1100-1200 chars initially. Trim by:
1. Removing redundant adjectives
2. Condensing "meets" phrases
3. Dropping least essential mood descriptors
4. Using commas not "and"

### 5. Update Lyrics for Both Styles

Incorporate elements from both styles:
- Gang-vocal chants from EBM/industrial side
- Reverb-drenched melodic hooks from synthwave side
- Meta tags referencing both production styles
- Keep the narrative arc cohesive — the clash is sonic, not thematic

### 6. Model Selection

Ask the user which model (v5.5 for synthwave-side lead, v4.5 for industrial-side reliability, v4.5+ for experimental clashes).

### 7. Document the Clash

In the prompt file's Implementation Notes, add a **Style Clash DNA** section:
```
**Style Clash DNA:** {StyleA} contributes: {list}. {StyleB} contributes: {list}. The clash creates {effect}.
```

## Verification Checklist

- [ ] Both source songs read and DNA extracted
- [ ] Exclusion lists merged and deduplicated
- [ ] Structured prompt ≤1000 chars (verified with count-prompt.py)
- [ ] Lyrics incorporate both styles' vocal techniques
- [ ] Model selected by user
- [ ] Style Clash DNA documented in implementation notes
- [ ] File saved to `{project}/{song-slug}/prompt.md`
