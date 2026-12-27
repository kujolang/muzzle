# Muzzle · Keep the log. Send the summary.

[Film](Muzzle.mp4) · [Transcript](transcript.txt) · [English subtitles](captions.srt) · [Muzzle quick start](../../../README.md#quick-start)

## What the numbers measure

On December 27, 2026, Muzzle 1.2.0 (6f7ce73) with Kujo 1.11.0 ran the [benchmark workload](../../../scripts/benchmark.sh) in a fresh project. We counted the tokens in the complete stdout and in the complete JSON returned by the same workflow using js-tiktoken 1.0.21 with o200k_base.

| Input to the tokenizer | Bytes | Tokens |
|---|---:|---:|
| 50,000 synthetic lines | 4,000,000 | 550,000 |
| Muzzle success JSON, including paths | 531 | 181 |

Muzzle kept all 50,000 lines in its local log. The comparison assumes the alternative would send every line into context. Agent truncation, other tokenizers, different workflows and subsequent reads can change the result. These figures measure output text only. They exclude tool wrappers, prompts and billing.

Run `npm ci` followed by `bash measure.sh > /tmp/muzzle-result.json` in this directory with Node 26 and Kujo on PATH. The script prints a temporary directory for inspecting the raw files. Compare with [proof.json](proof.json). Run `node check.mjs` to independently reconstruct the token counts and check subtitle timing. Filenames and timing change each run and can affect the summary count. The separate failure example uses a staged checkout error and exit code 1 to demonstrate Muzzle's real excerpt handling. The film abbreviates paths and animates the captured output.

## Production

Bloodshot a08a238 and Blood 0.0.23 render the seven-second opening compression graphic and its synchronized sound. Set BLOODSHOT to a configured source checkout and run `bash bloodshot.sh` to regenerate the included fold.mp4 and fold.flac. The 960 × 540 point scene renders at 2×. Node Canvas composites the measured figures, CLI walkthrough and closing mark using Kujo’s K.svg and Departure Mono. The original Sound score repeats a 16-second phrase with a beat-aligned crossfade. It rises between lines and drops 7 dB under speech. ElevenLabs v4 Siren reads nine cues.

Run `bash render.sh preview` to check the layout. Copy script.json to voice.json for narration. Use the local take cache when available. Generating missing speech with `node narrate.mjs --allow-tts` consumes ElevenLabs credits and requires authorization. Keep credentials and raw takes local. Move any existing Muzzle.mp4 aside before `bash render.sh`. The final SRT uses the measured take durations. The share directory contains the Cloudflare Workers player.

The monochrome cut uses Kujo’s original K, Departure Mono and the site’s [dither hero](https://kujolang.ai/assets/images/ecosystem/muzzle-bounded-workflow.webp). The opener was graded from the original Bloodshot animation. Its source palette is also monochrome.
