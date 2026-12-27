#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
: "${BLOODSHOT:?Set BLOODSHOT to a configured Bloodshot source checkout}"
cp muzzle.blood "$BLOODSHOT/src/examples/flagship/"
(cd "$BLOODSHOT" && ./scripts/bloodshot verify muzzle && ./scripts/bloodshot render muzzle target/muzzle.mp4 --no-audio)
cp "$BLOODSHOT/target/muzzle.mp4" fold.mp4
ffmpeg -v error -y -i "$BLOODSHOT/target/muzzle.wav" -c:a flac fold.flac
