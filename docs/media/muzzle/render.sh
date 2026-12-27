#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
test -s fold.mp4 && test -s fold.flac
mkdir -p frames
ffmpeg -v error -y -i fold.mp4 -start_number 0 frames/%d.png
if [[ ${1:-} == preview ]]; then node film.mjs --preview; exit; fi
ffmpeg -v error -y -i score.flac -i fold.flac -filter_complex '[1:a]volume=-6dB[fx];[0:a][fx]amix=inputs=2:duration=first:normalize=0,afade=t=out:st=41:d=1' -ar 48000 -c:a pcm_s24le bed.wav
node narrate.mjs --mix
if [[ ! -s picture.mp4 || hero.webp -nt picture.mp4 || brand.mjs -nt picture.mp4 || film.mjs -nt picture.mp4 || fold.mp4 -nt picture.mp4 || proof.json -nt picture.mp4 ]]; then
  node film.mjs | ffmpeg -v error -y -f rawvideo -pixel_format rgba -s 1920x1080 -r 24 -i - -c:v libx264 -vf hue=s=0 -crf 14 -preset veryfast -pix_fmt yuv420p picture.tmp.mp4
  mv picture.tmp.mp4 picture.mp4
fi
ffmpeg -v error -n -i picture.mp4 -i mix.wav -i captions.srt -map 0:v -map 1:a -map 2:s -c:v copy -af 'loudnorm=I=-16:TP=-2:LRA=8,aresample=48000' -c:a aac -b:a 256k -c:s mov_text -metadata:s:s:0 language=eng -metadata:s:a:0 language=eng -disposition:s:0 0 -movflags +faststart Muzzle.mp4
