import { createCanvas, loadImage } from "@napi-rs/canvas";
import { once } from "node:events";
import { writeFileSync } from "node:fs";
import { logo } from "./brand.mjs";
import proof from "./proof.json" with { type: "json" };
const result = JSON.parse(proof.summary);
const hero = await loadImage("hero.webp");
const canvas = createCanvas(1920, 1080),
  c = canvas.getContext("2d");
const bg = "#fff",
  fg = "#000",
  gray = "#444",
  dim = "#ccc";
const clamp = (x) => Math.max(0, Math.min(1, x)),
  ease = (x) => 1 - (1 - clamp(x)) ** 4;
// The website artwork stays still as the ink appears from right to left.
const print = createCanvas(1920, 1080);
const ctx = print.getContext("2d");
ctx.drawImage(hero, 0, 0, 1920, 1080);
const dots = ctx.getImageData(0, 0, 1920, 1080);
const buckets = Array.from({ length: 30 }, () => []);
for (let i = 0; i < dots.data.length; i += 4) {
  const x = (i / 4) % 1920,
    y = Math.floor(i / 7680);
  const noise = (Math.imul(i, 2654435761) >>> 0) / 4294967296;
  const ink = dots.data[i] < 150 && x > 900 + noise * 155;
  dots.data[i] = dots.data[i + 1] = dots.data[i + 2] = ink ? 0 : 255;
  dots.data[i + 3] = 0;
  if (ink)
    buckets[
      Math.floor(
        29 *
          clamp((1920 - x) / 1350 + noise * 0.19 + 0.035 * Math.sin(y * 0.025)),
      )
    ].push(i);
}
let shown = 0;
function artwork(q) {
  const amount = Math.round(30 * clamp(q * 1.15));
  if (amount !== shown) {
    for (let k = Math.min(shown, amount); k < Math.max(shown, amount); k++)
      for (const offset of buckets[k])
        dots.data[offset + 3] = amount > shown ? 255 : 0;
    ctx.putImageData(dots, 0, 0);
    shown = amount;
  }
  c.drawImage(print, 0, 0);
}
function box(x, y, w, h, color) {
  c.fillStyle = color;
  c.fillRect(x, y, w, h);
}
function txt(s, x, y, size, color = fg, align = "left") {
  c.font = size + "px 'Departure Mono'";
  c.textAlign = align;
  c.textBaseline = "middle";
  c.fillStyle = color;
  const width = c.measureText(s).width;
  if (
    (align === "left" && x + width > 1910) ||
    (align === "center" && width > 1880)
  )
    throw Error(s);
  c.fillText(s, x, y);
  return width;
}
function tag(s, y, color = fg) {
  const w = s.length * 21 + 44;
  box(108, y - 32, w, 64, color);
  txt(s, 130, y, 31, bg);
}
function header(label, color = fg) {
  logo(c, 110, 79, 48);
  txt("KUJO   /   MUZZLE", 183, 104, 30);
  txt(label, 1812, 104, 29, color, "right");
  box(108, 162, 1704, 2, fg);
}
function command(s, y, q) {
  const n = Math.floor(clamp(q) * s.length);
  txt("$", 110, y, 54, fg);
  let w = txt(s.slice(0, n), 175, y, 54);
  if (q < 1.4) box(178 + w, y - 32, 24, 64, fg);
}
function field(q, y) {
  for (let j = 0; j < 145; j++) {
    const h =
      10 +
      Math.pow(Math.sin(j * 0.064 + q * 3), 4) *
        Math.pow(Math.cos(j * 0.027 + q), 2) *
        102;
    box(110 + j * 11.7, y - h / 2, 6, h, fg);
  }
}
async function draw(i) {
  const t = i / 24;
  box(0, 0, 1920, 1080, bg);
  if (t < 7) {
    c.drawImage(await loadImage("frames/" + i + ".png"), 0, 60, 1920, 1020);
    const k = t >= 3.5,
      color = fg;
    header("SYNTHETIC BENCHMARK   /   o200k_base", color);
    tag(k ? "MUZZLE JSON" : "RAW OUTPUT", 301, color);
    const roll = clamp((t - 2.55) / 0.95);
    const number = Math.round(
      proof.rawTokens + (proof.summaryTokens - proof.rawTokens) * roll ** 3,
    );
    txt(number.toLocaleString("en-US"), 94, 513, k ? 250 : 206, color);
    txt("tokens", 108, 707, 79);
    txt(
      k ? "Full log saved locally." : "50,000 lines of output.",
      108,
      877,
      47,
      fg,
    );
  } else if (t < 12) {
    const q = t - 7;
    artwork(q);
    tag("KUJO   /   LOCAL WORKFLOW RUNNER", 201);
    txt("Muzzle", 92, 380 + 42 * (1 - ease(q * 2)), 193);
    txt("Keep every line.", 110, 611, 68);
    box(106, 703, 786 * ease((q - 0.5) * 1.8), 110, fg);
    if (q > 0.9) txt("Send the summary.", 129, 758, 64, bg);
    txt("BUILT WITH KUJO   /   v1.2.0", 110, 925, 32, gray);
  } else if (t < 18) {
    const q = t - 12;
    header("ONE LOCAL RUN   /   50,000 LINES");
    command("muzzle run benchmark-output --json", 285, q * 0.95);
    c.save();
    c.beginPath();
    c.rect(106, 391, 1708, 494);
    c.clip();
    const offset = 49988 * (1 - (1 - clamp((q - 0.65) / 4.4)) ** 2);
    for (let j = 0; j < 13; j++) {
      const n = Math.floor(offset) + j + 1;
      const line = proof.firstLine.replace(
        "00000001",
        String(n).padStart(8, "0"),
      );
      if (n <= 50000)
        txt(
          line,
          110,
          409 + j * 41 - (offset % 1) * 41,
          31,
          n === 50000 ? fg : gray,
        );
    }
    c.restore();
    box(106, 914, 1708, 2, dim);
    txt(
      "LOCAL LOG   /   " + proof.rawBytes.toLocaleString("en-US") + " BYTES",
      110,
      961,
      30,
      fg,
    );
  } else if (t < 23) {
    const q = t - 18;
    header("JSON   /   SELECTED FIELDS");
    tag("WORKFLOW RESULT", 278);
    const rows = [
      ["status", result.status, 0],
      ["exit_code", String(result.exit_code), 1.02],
      ["log_path", result.log_path.slice(0, 30) + "….log", 2.05],
      ["report_path", result.report_path.slice(0, 33) + "….md", 2.65],
    ];
    rows.forEach(([label, value, at], j) => {
      const v = ease((q - at) * 2.5),
        y = 427 + j * 126;
      if (!v) return;
      box(110, y + 56, 1690 * v, 2, dim);
      txt(label, 110, y, 48, gray);
      txt(
        value.slice(0, Math.ceil(value.length * v)),
        587,
        y,
        j < 2 ? 65 : 48,
        fg,
      );
    });
  } else if (t < 27) {
    const q = t - 23;
    header("FAILURE DEMO   /   FIXTURE", fg);
    txt("A test breaks.", 106, 351, 146);
    command("muzzle run test", 581, (q - 0.55) * 1.2);
    for (let j = 0; j < 50; j++) {
      const v = clamp((q - 1.4) * 32 - j);
      box(
        110 + j * 34,
        777,
        26,
        v * (j === 43 ? 105 : 48),
        j === 43 ? fg : dim,
      );
    }
  } else if (t < 32) {
    const q = t - 27;
    header("FAILURE DEMO   /   EXCERPT", fg);
    tag("EXIT CODE  1", 286, fg);
    const [test, failure] = proof.failure
      .split("Error excerpt:\n")[1]
      .split("\n");
    txt(test, 103, 450, 85);
    txt(failure, 104, 634, 80, fg);
    for (const [n, start] of [
      ["200", 1.55],
      ["500", 3.06],
    ]) {
      const x = 104 + c.measureText(failure.slice(0, failure.indexOf(n))).width;
      box(x, 705, c.measureText(n).width * ease((q - start) * 2.5), 8, fg);
    }
    txt("Full details in .muzzle/logs/", 110, 887, 45, gray);
  } else if (t < 38) {
    const q = t - 32;
    header("ONE BENCHMARK RUN   /   o200k_base");
    txt("Keep the log.", 106, 314, 101);
    txt("Keep room for the fix.", 106, 478, 101, fg);
    field(q, 683);
    txt("550,000 raw tokens   /   181 summary tokens", 110, 870, 49);
    txt("Output counts only. Savings vary by workflow.", 110, 955, 32, gray);
  } else {
    const q = t - 38;
    artwork(q);
    logo(c, 110, 356, 158);
    txt("Muzzle", 312, 430, 142);
    box(110, 615, 790 * ease(q * 2.4), 98, fg);
    if (q > 0.34) txt("github.com/kujolang/muzzle", 505, 664, 44, bg, "center");
    txt("BUILT WITH KUJO", 110, 822, 37);
  }
  for (const cut of [7, 12, 18, 23, 27, 32, 38]) {
    const v = (t - cut) * 5 + 0.5;
    if (v > 0 && v < 1)
      for (let j = 0; j < 12; j++) {
        const p = clamp((v - j * 0.012) * 1.16);
        box(
          1920 * clamp(2 * p - 1),
          90 * j,
          1920 * (1 - Math.abs(2 * p - 1)),
          91,
          fg,
        );
      }
  }
}
if (process.argv.includes("--preview")) {
  for (const i of [40, 121, 206, 392, 536, 618, 750, 850, 962]) {
    await draw(i);
    writeFileSync("preview" + i + ".png", canvas.toBuffer("image/png"));
  }
} else
  for (let i = 0; i < 1008; i++) {
    await draw(i);
    if (!process.stdout.write(Buffer.from(canvas.data())))
      await once(process.stdout, "drain");
  }
