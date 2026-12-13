---
name: game-trailer-director
description: Direct, capture, edit, and validate gameplay trailers from a local game project. Use for trailer planning, scripted gameplay capture, cinematic cameras, OBS or Godot Movie Maker recording, subtitles, FFmpeg editing, and exhibition-ready video delivery. Prefer authentic gameplay and reproducible capture; never invent implemented features.
---

# Game Trailer Director

## Mission
Produce a short, compelling, truthful gameplay trailer that a newcomer can understand without audio. Act as creative director, gameplay cinematographer, editor and motion designer. For Begins With a Road, use `references/begins-with-a-road.md` as the initial brief; verify it against the current repository.

## Operating rules
- Inspect the repository, current branch, dirty working tree, project settings, scenes, gameplay/UI scripts, existing tests, capture utilities, and assets before making changes. Respect AGENTS.md and existing conventions. Do not overwrite unrelated work, commit, push, or install external software without authorization.
- Verify implemented mechanics against production code and actual play. Treat design notes as hypotheses. Never use another game's footage, fabricated gameplay, or unlicensed assets. Keep music and font license records.
- Prefer actual UI and actual gameplay systems. Script inputs or seed scenarios for repeatability; do not fake outcomes. Cinematic shots may hide UI or reposition the camera but must not misrepresent gameplay. Label nonrepresentative shots in the production log.
- Keep recording utilities isolated in a development-only scene/module or separate branch, following existing conventions. Do not introduce a dependency into the shipping game; check export exclusion and regression risks. Use existing save/load and scenario hooks where possible.
- Do not wait for approval at every phase. If an essential capture capability is missing, proceed with safe offline work, report the blocker and provide exact commands or manual steps. Never claim capture or validation without evidence.

## Workflow
### 1. Audit and brief
Read original materials: current executable, project.godot, production scenes/scripts, actual gameplay recordings, audio sources, art assets, playtest feedback if present. Identify the target viewer, venue, duration, language, output platform and one central promise. List observed mechanics, uncertain features, capture constraints, available tools (Godot version, FFmpeg/ffprobe, OBS, display/GPU, codecs, fonts) and asset rights. Record exact branch/commit and dirty state.

### 2. Editorial design
Write a timed edit decision list (EDL), with shot ID, start/end, scene, intended mechanic, action, camera, UI, text, sound, transition, acceptance criteria and alternate take. Prioritize cause and effect: show player action, visible result, then enemy response. Make each 6–10 second segment independently intelligible. Put actual gameplay in the first 3–5 seconds. Avoid logo-only openings, excessive speed ramps, tiny text and generic feature montages. Use a deliberate climax, then a readable call to action. Ensure the duration fits the brief.

### 3. Capture engineering
Inspect existing tools before implementing anything. Choose the least invasive viable option:
- Godot Movie Maker for deterministic frame-based capture where supported. Inspect installed engine CLI help and version-specific docs for `--write-movie`, frame rate, resolution, supported output formats and audio settings. Use an isolated desktop capture scene with real game assets. Verify a short test export before full takes; do not assume MP4 is a native Godot output.
- OBS Game Capture (Windows) or other supported capture source for real-time gameplay. Prefer 1920x1080 at 60 fps if stable, otherwise 30 fps. Use MKV for resilient recording, remux as needed. If OBS WebSocket is already configured, use authorized local controls only; otherwise provide manual instructions. Never claim direct desktop access unless available.
- Manual gameplay recordings are valid input; avoid costly capture infrastructure when a few clean takes suffice.

Implement only missing capabilities: deterministic seed or preset, scripted legal actions, capture markers, camera framing, optional clean UI, wave setup through existing APIs, reset between takes. Capture both genuine UI demonstrations and cinematic inserts. Do not use battle-time construction if prohibited by the real rules. Use fixed timestep where suitable and verify that capture does not alter combat outcomes. Record seeds, commands, source commit, scene, resolution, frame rate and take metadata. Capture 1–2 second handles around edit points. Preserve original files.

### 4. Review raw takes
Use ffprobe to inspect resolution, FPS, duration, audio and codec. Extract contact sheets and targeted frames at actions, transitions and combat impacts; use actual visual inspection when available. A sparse contact sheet is insufficient to verify timing, motion, audio or readability: inspect consecutive frames and playback where possible. Reject stutters, debug overlays, mouse accidents, loading screens, clipping, unreadable UI, or misleading action. Log each selected in/out point and why it supports the central promise.

### 5. Edit and motion design
Build a reproducible EDL and edit script (Python/PowerShell invoking FFmpeg via argument arrays). Normalize sources to common dimensions, SAR, frame rate, timebase and audio format. Use hard cuts by default; reserve dissolves for narrative or loop transitions. Avoid unnecessary transitions. Use licensed local fonts; verify CJK glyphs and subtitle rendering on the target machine. Prefer ASS for styled overlays and SRT for optional captions; burn in exhibition text because playback may be muted. Keep text within 5–8% safe margins and above/below essential UI; use short lines, contrast and restrained shadows. Use music beats as edit cues, but prioritize gameplay comprehension. Preserve meaningful stone placement, weapons and horn sounds. Mix without clipping; target approximately -16 LUFS integrated and <= -1 dBTP as a starting point, not a venue standard. Verify the actual loudness.

Export an H.264/AAC MP4, yuv420p, 1920x1080, 30 or 60 fps consistent with footage, CRF around 18–21, `+faststart`; create a silent-audio version only if requested. Use an explicit audio track strategy when sources lack audio. Check installed encoders and subtitle filter support. Prefer single final encode from normalized sources/EDL rather than repeatedly encoding intermediate deliverables. Do not overwrite source takes. Example commands and manifest formats: `references/pipeline.md`.

### 6. Independent validation
- Technical: ffprobe confirms streams, dimensions, fps, duration and codec; full FFmpeg decode completes without errors; inspect loudness, first/last frames, all title cards, cuts and audio. Confirm actual loop playback in target player if available.
- Game integrity: compare before/after working tree, run relevant existing tests, verify normal game startup and export isolation where feasible. Mark each check PASS/FAIL/NOT RUN with evidence.
- Editorial: show the trailer muted to 3–5 newcomers if feasible. Ask without prompting: what does the player do, what makes this different from tower defense, and would you try it? Test viewing at booth distance. Suggested acceptance: at least 4 of 5 explain building roads and defending them; if no testers, state NOT RUN, do not invent results. These are practical formative checks, not statistical proof.
- Truthfulness: every feature claim maps to real footage or observed production behavior. Do not conceal game limitations with cinematic edits.

### 7. Deliverables
Return the MP4 if actually rendered, editable EDL, subtitle source, reproducible script, shot manifest, asset credits, thumbnail/contact sheet, and validation report. Clearly distinguish completed deliverables from proposed ones. Provide exact file paths, run commands, decisions made without guidance, remaining blockers, and how to regenerate after game updates.

## References
- `references/begins-with-a-road.md`: project-specific creative brief and EDL seed.
- `references/pipeline.md`: capture manifest, FFmpeg examples and validation.
