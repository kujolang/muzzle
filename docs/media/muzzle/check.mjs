import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { getEncoding } from "js-tiktoken";
import proof from "./proof.json" with { type: "json" };
import script from "./script.json" with { type: "json" };

const enc = getEncoding(proof.encoding);
const result = JSON.parse(proof.summary);
assert.equal(result.status, "success");
assert.equal(result.exit_code, 0);
assert.equal(result.workflow, "benchmark-output");
assert.equal(proof.lines, 50000);
assert.equal(proof.rawBytes, 4000000);
assert.equal(proof.rawTokens, 550000);
assert.equal(proof.summaryTokens, 181);
assert.equal(enc.encode(proof.summary).length, proof.summaryTokens);
assert.equal(Buffer.byteLength(proof.summary), proof.summaryBytes);
assert.match(proof.failure, /Exit code:\s+1/);
assert.match(proof.failure, /Expected 200, received 500/);

// Re-create the benchmark input in line-aligned chunks without retaining logs.
let tokens = 0,
  bytes = 0;
for (let base = 0; base < proof.lines; base += 500) {
  let block = "";
  for (let i = 1; i <= 500; i++) {
    block +=
      proof.firstLine.replace("00000001", String(base + i).padStart(8, "0")) +
      "\n";
  }
  tokens += enc.encode(block).length;
  bytes += Buffer.byteLength(block);
}
assert.equal(tokens, proof.rawTokens);
assert.equal(bytes, proof.rawBytes);
const captions = readFileSync("captions.srt", "utf8").trim().split("\n\n");
assert.equal(captions.length, script.cues.length);
for (const [i, cap] of captions.entries()) {
  const [, time, ...lines] = cap.split("\n");
  assert.equal(lines.join(" "), script.cues[i].text);
  const [start, end] = time
    .split(" --> ")
    .map((s) => Date.parse("1970-01-01T" + s.replace(",", ".") + "Z") / 1000);
  assert.equal(start, script.cues[i].start);
  assert(end > start && end <= script.cues[i].end);
}
console.log("Verified benchmark counts and all nine subtitles.");
