# Reproducible capture and edit pipeline

Suggested output directory (outside shipping assets, adapt to repository conventions): `trailer_output/` with `raw/`, `review/`, `edit/`, `final/`. Keep generated video out of Git unless explicitly requested.

## Manifest schema
Use JSON or CSV with `shot_id`, `take_id`, `source_path`, `commit`, `seed`, `scenario`, `capture_command`, `fps`, `width`, `height`, `in_seconds`, `out_seconds`, `ui_mode`, `mechanic_evidence`, `subtitle`, `audio_cue`, `license`, `review_status`. EDL must specify final timeline order, transitions and overlays. Paths must resolve locally. Keep time in seconds or integer frames consistently.

## Tool checks (PowerShell)
```powershell
Get-Command ffmpeg,ffprobe -ErrorAction SilentlyContinue
ffmpeg -version
ffmpeg -filters | Select-String 'subtitles|ass|loudnorm'
ffmpeg -encoders | Select-String 'libx264|aac'
# Replace executable path with the installed Godot binary.
& $GodotExe --version
& $GodotExe --help
```
Godot Movie Maker command template, only after verifying supported flags and output format:
```powershell
& $GodotExe --path $ProjectPath --write-movie $CaptureAvi --fixed-fps 60 $CaptureScene
```
Implement a bounded timeline that quits cleanly at shot end. Test actual capture including audio; Movie Maker output can be large. Do not use `--headless` for visual capture unless verified to render correctly in the chosen environment.

## Review commands
```powershell
ffprobe -v error -show_format -show_streams -of json input.mp4
ffmpeg -i input.mp4 -vf 'fps=1/2,scale=320:-2,tile=5x4' -frames:v 1 contact.png
```
The sheet samples at 2-second intervals, limited to the first 20 frames. Generate more sheets or use explicit timestamp extracts for longer takes. Use different filenames to avoid overwriting. A sheet is not playback verification.

## Export example
Run from an edit directory with simple relative paths to avoid Windows filter path escaping. `assembled.mkv` is the already assembled timeline with mixed audio; `titles.ass` is a validated UTF-8 styled subtitle file. If missing audio, handle explicitly in the edit script rather than pretending it exists.
```powershell
ffmpeg -i assembled.mkv -vf "subtitles=titles.ass,format=yuv420p" -c:v libx264 -preset medium -crf 19 -c:a aac -b:a 192k -movflags +faststart trailer.mp4
ffprobe -v error -show_format -show_streams -of json trailer.mp4
ffmpeg -v error -xerror -i trailer.mp4 -f null -
ffmpeg -i trailer.mp4 -af loudnorm=I=-16:TP=-1:LRA=11:print_format=json -f null -
```
For actual loudness normalization, measure the assembled mix, use a two-pass loudnorm process if needed, and measure the final encoded result. Keep original audio. Validate CJK rendering from exported frames. Adjust target specs to actual playback device.

## Validation report
Document environment and commit; list each test with PASS/FAIL/NOT RUN and file/log evidence. Include duration, source rights, real gameplay claims, mute comprehension, text legibility, target-player loop, normal game startup and export isolation. Provide known limitations and exact regeneration commands. Never report tests based on assumptions.
