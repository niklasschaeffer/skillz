---
name: suno-album-overture
description: Create a short instrumental album intro/overture for Suno that uses Inspire by Song to inherit chords from existing album tracks
---

# Suno Album Overture Creation

## When to Use
When the user wants an instrumental intro/title track for a Suno album that:
- Is shorter than all other album tracks (~1:30–2:00 vs ~3:30–4:00)
- Is purely instrumental (no vocals)
- Uses Suno's "Inspire by Song" feature to inherit chords/harmonies from existing album songs

## Procedure

### 1. Catalog the album
Read all existing song prompts in the project directory. Extract from each:
- Title, genre, BPM, key/chord info (if available)
- Mood and emotional zone (dark / euphoric / bright)
- Instrumentation and production DNA

### 2. Categorize by emotional zone
Sort album songs into three zones:
- **Dark** (mind's depths): EBM, industrial, dark synthwave, brooding
- **Euphoric** (mind's energy): synthwave, progressive synth-pop, anthemic
- **Bright** (mind's surface): festival pop, upbeat, joyful

### 3. Build the structured prompt
- **Genre**: "instrumental electronic overture, evolving synthwave medley, [dark genre] through [euphoric genre] to [bright genre], [BPM range] BPM transitional, cinematic album opener"
- **Vocal**: "no vocals, fully instrumental, synth lead melodies as thematic voice, textural pads carry harmony, arpeggiated motifs, evolving synth textures"
- **Instrumentation**: combine elements from all album tracks (cold analog pads, FM/wavetable bass, arpeggiated leads, supersaw stabs, industrial percussion, etc.)
- **Production**: "wide stereo synth wall, sidechain compression, dark atmospheric reverb to bright festival polish, tape saturation, filter sweeps, cinematic dynamic range, evolving modulation"
- **Mood**: "journey into consciousness, atmospheric opening, dark introspection, building tension, euphoric breakthrough, cathartic resolution, cinematic overture"
- Verify character count with count-prompt.py (must be under 1000)

### 4. Write the lyrics box (meta tags only)
Use a condensed 6-section structure with `| no vocals` directives inside each meta tag:
```
///*****///
[Opening | dark atmospheric pads | sub-bass pulse | cinematic awakening | no vocals]

[Dark Movement | EBM bass sequences | industrial percussion | cold analog synths | no vocals]

[Build | rising arpeggios | filter sweeps opening | tension building | no vocals]

[Euphoric Movement | lush synthwave pads | sidechain pumping | anthemic neon leads | no vocals]

[Bright Movement | supersaw stabs | festival kick | cathartic resolution | no vocals]

[Outro | synth decay | reverb tail | fading to silence | no vocals]
```

**Critical:** Use `| no vocals` inside meta tags, NOT standalone `[no vocals]` lines. Standalone lines can be misread by Suno as vocalizable content.

### 5. Configure exclusions
Exclude both Male Vocal AND Female Vocal to force instrumental output. Also exclude: Pop, Schlager, Euro-Pop, Upbeat Pop, Acoustic, Folk, Country, Live Drums, Acoustic Guitar, Organ, Ballad, Singer-Songwriter, Choir, Jazz. Choir and Singer-Songwriter prevent vocal-pad textures.

### 6. Document Inspire by Song workflow
Include in the prompt file:
- Step-by-step Suno UI instructions for using Inspire by Song
- Prioritized list of all album songs as inspiration sources, ordered by emotional zone (dark → euphoric → bright)
- If Suno limits references to 1–5, recommend picking one from each zone tier
- Explain what Inspire by Song contributes (chord progressions, melodic contours, textural DNA, structural familiarity)

### 7. Save
Save to `{album-name}/intro/prompt.md` (not `{album-name}/{album-name}/prompt.md` — avoid double nesting).
