#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
bin="$(cd ../../.. && pwd)/muzzle"
dir=$(mktemp -d /tmp/muzzle-film.XXXXXX)
echo "Local benchmark retained in $dir" >&2
(
cd "$dir"
"$bin" init >/dev/null
cat >.muzzle/workflows/benchmark-output.sh <<'SH'
#!/usr/bin/env bash
set -euo pipefail
for idx in $(seq 1 50000); do
  printf 'benchmark-output-%08d-abcdefghijklmnopqrstuvwxyz-abcdefghijklmnopqrstuvwxyz\n' "$idx"
done
SH
bash .muzzle/workflows/benchmark-output.sh > raw.txt
"$bin" run benchmark-output --json > summary.json
cat >.muzzle/workflows/test.sh <<'SH'
#!/usr/bin/env bash
printf 'FAIL checkout.test.js\nExpected 200, received 500\n' >&2
exit 1
SH
"$bin" run test >failure.txt 2>&1 || test "$?" = 1
)
node --input-type=module - "$dir" <<'JS'
import {readFileSync} from 'node:fs'
import {getEncoding} from 'js-tiktoken'
const read=f=>readFileSync(process.argv[2]+'/'+f,'utf8')
const raw=read('raw.txt'),summary=read('summary.json'),result=JSON.parse(summary)
const log=read(result.log_path)
if(!log.includes(raw)||raw.trimEnd().split('\n').length!==50000) throw Error('Check raw output')
const enc=getEncoding('o200k_base')
const count=s=>enc.encode(s).length
console.log(JSON.stringify({encoding:'o200k_base',lines:50000,rawTokens:count(raw),summaryTokens:count(summary),rawBytes:raw.length,summaryBytes:summary.length,firstLine:raw.split('\n')[0],summary,failure:read('failure.txt')},null,2))
JS
