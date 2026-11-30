// Renders docs/astrodither.gif and docs/astrodither-stills.png.
// Headless Chrome, built-in tone, no microphone.
//   node weblabs/astro-dither-field/capture.mjs
import { createServer } from "node:http";
import { copyFileSync, existsSync, mkdirSync, readFileSync } from "node:fs";
import { extname, join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { spawn, execFileSync } from "node:child_process";
import { createRequire } from "node:module";

const localPkg = fileURLToPath(new URL("../../node_modules/puppeteer-core/package.json", import.meta.url));
const requireFrom = createRequire(existsSync(localPkg) ? localPkg : "/tmp/node-tools/package.json");
const puppeteer = requireFrom("puppeteer-core");

const root = join(dirname(fileURLToPath(import.meta.url)), "../..");
const chrome = process.env.CHROME || "/usr/bin/google-chrome";
const types = {
  ".html": "text/html",
  ".js": "text/javascript",
  ".mjs": "text/javascript",
  ".css": "text/css",
  ".png": "image/png",
};

function fontFile() {
  const listed = execFileSync("fc-list", ["JetBrains Mono:style=Regular", "file"], { encoding: "utf8" });
  const line = listed.split("\n").find((entry) => entry.includes(".ttf") || entry.includes(".otf"));
  if (!line) throw new Error("JetBrains Mono was not found");
  return line.split(":")[0];
}

function run(cmd, args) {
  return new Promise((resolve, reject) => {
    const child = spawn(cmd, args, { stdio: ["ignore", "inherit", "inherit"] });
    child.on("exit", (code) => (code === 0 ? resolve() : reject(new Error(`${cmd} ${code}`))));
  });
}

const server = createServer((req, res) => {
  const url = new URL(req.url, "http://127.0.0.1");
  const path = join(root, decodeURIComponent(url.pathname));
  if (!path.startsWith(root)) {
    res.writeHead(403);
    res.end("no");
    return;
  }
  try {
    const body = readFileSync(path);
    res.writeHead(200, { "content-type": types[extname(path)] || "application/octet-stream" });
    res.end(body);
  } catch {
    res.writeHead(404);
    res.end("missing");
  }
});

await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
const port = server.address().port;
const browser = await puppeteer.launch({
  executablePath: chrome,
  headless: true,
  args: [
    "--no-sandbox",
    "--disable-dev-shm-usage",
    "--font-render-hinting=none",
    "--enable-unsafe-swiftshader",
    "--use-gl=angle",
    "--use-angle=swiftshader",
    "--autoplay-policy=no-user-gesture-required",
  ],
});

const base = `http://127.0.0.1:${port}/weblabs/astro-dither-field/index.html?capture=1&backend=webgl2`;
const dir = "/tmp/astrodither-frames";
await run("rm", ["-rf", dir]);
await run("mkdir", ["-p", dir]);

async function openPage(viewport, { reduced = false } = {}) {
  const page = await browser.newPage();
  page.on("pageerror", (error) => {
    throw new Error(error.message);
  });
  if (reduced) {
    await page.emulateMediaFeatures([{ name: "prefers-reduced-motion", value: "reduce" }]);
  }
  await page.setViewport({ width: viewport.w, height: viewport.h, deviceScaleFactor: 1 });
  const query = reduced ? "&reduced=1" : "";
  await page.goto(`${base}${query}`, { waitUntil: "networkidle0", timeout: 30000 });
  await page.waitForFunction(() => window.__ready === true, { timeout: 25000 });
  await page.evaluate(() => document.fonts.ready);
  const info = await page.evaluate(() => window.__lab);
  if (!info || info.error || info.backend !== "webgl2") {
    throw new Error(`field did not start: ${info?.error || info?.backend}`);
  }
  return page;
}

async function shot(page, path) {
  await page.screenshot({ path, captureBeyondViewport: false });
}

const phone = { w: 390, h: 844, tag: "390" };
const desk = { w: 1280, h: 800, tag: "1280" };
const stills = [];

for (const viewport of [phone, desk]) {
  const page = await openPage(viewport);
  const overlay = `${dir}/overlay-${viewport.tag}.png`;
  await shot(page, overlay);
  stills.push([overlay, `Enter ${viewport.tag}`, viewport]);

  await page.click("#enter-tone");
  const entered = await page.evaluate(() => ({
    gate: document.getElementById("gate").hidden,
    audio: window.__lab.audio,
    tone: document.getElementById("enter-tone").textContent,
    mic: document.getElementById("enter-mic").textContent,
  }));
  if (!entered.gate || entered.audio !== "tone") {
    throw new Error(`tone entry failed: ${JSON.stringify(entered)}`);
  }
  if (!/tone/i.test(entered.tone) || !/microphone/i.test(entered.mic)) {
    throw new Error("overlay buttons are missing their labels");
  }
  await page.evaluate(() => {
    for (let i = 0; i < 8; i += 1) window.__lab.frame(1 / 12);
  });
  const idle = `${dir}/idle-${viewport.tag}.png`;
  await shot(page, idle);
  stills.push([idle, `Idle ${viewport.tag}`, viewport]);

  const startX = Math.round(viewport.w * 0.16);
  const startY = Math.round(viewport.h * 0.34);
  await page.mouse.move(startX, startY);
  await page.mouse.down();
  for (let i = 0; i < 16; i += 1) {
    await page.mouse.move(
      startX + i * Math.round(viewport.w * 0.04),
      startY + i * Math.round(viewport.h * 0.028),
    );
    await page.evaluate(() => window.__lab.frame(1 / 12));
  }
  const stir = `${dir}/stir-${viewport.tag}.png`;
  await shot(page, stir);
  const holding = await page.evaluate(() => document.body.classList.contains("is-holding"));
  if (!holding) throw new Error("holding the pointer did not rush the field");
  await page.mouse.up();
  stills.push([stir, `Stir ${viewport.tag}`, viewport]);

  await page.evaluate(() => {
    for (let i = 0; i < 10; i += 1) {
      window.__lab.frame(1 / 12, { bands: { low: 1, mid: 0.85, high: 0.72 } });
    }
  });
  const burst = `${dir}/burst-${viewport.tag}.png`;
  await shot(page, burst);
  stills.push([burst, `Burst ${viewport.tag}`, viewport]);

  await page.click("#palette-btn");
  await page.evaluate(() => window.__lab.frame(1 / 30));
  const palette = await page.evaluate(() => ({
    index: window.__lab.palette,
    label: document.getElementById("palette-btn").textContent,
    live: document.getElementById("live").textContent,
  }));
  if (palette.index !== 1 || !/Ion/.test(palette.label) || !/Ion/.test(palette.live)) {
    throw new Error(`palette button failed: ${JSON.stringify(palette)}`);
  }
  const swapped = `${dir}/palette-${viewport.tag}.png`;
  await shot(page, swapped);
  stills.push([swapped, `Palette ${viewport.tag}`, viewport]);

  await page.keyboard.press("p");
  const wired = await page.evaluate(() => window.__lab.palette);
  if (wired !== 2) throw new Error(`P did not reach the Wire palette (${wired})`);
  await page.close();

  const quiet = await openPage(viewport, { reduced: true });
  const flags = await quiet.evaluate(() => ({
    reduced: window.__lab.reduced,
    media: window.matchMedia("(prefers-reduced-motion: reduce)").matches,
  }));
  if (!flags.reduced || !flags.media) throw new Error(`reduced motion was not applied: ${JSON.stringify(flags)}`);
  await quiet.click("#enter-tone");
  await quiet.evaluate(() => window.__lab.frame(0.1));
  const heldA = await quiet.screenshot({ encoding: "base64" });
  await quiet.evaluate(() => window.__lab.frame(0.1));
  const heldB = await quiet.screenshot({ encoding: "base64" });
  if (heldA !== heldB) throw new Error("reduced motion changed the frame before its slow update");
  const reduced = `${dir}/reduced-${viewport.tag}.png`;
  await quiet.screenshot({ path: reduced });
  const hint = await quiet.evaluate(() => document.getElementById("hint").textContent);
  if (!/no glitch/i.test(hint)) throw new Error("reduced-motion hint is missing");
  stills.push([reduced, `Reduced ${viewport.tag}`, viewport]);
  await quiet.close();
}

const gifPage = await openPage(phone);
await gifPage.click("#enter-tone");
const fps = 12;
const frames = 48;
await gifPage.mouse.move(70, 300);
for (let i = 0; i < frames; i += 1) {
  if (i === 12) await gifPage.mouse.down();
  if (i >= 12 && i < 28) {
    await gifPage.mouse.move(70 + (i - 12) * 16, 300 + Math.sin(i * 0.7) * 70 + (i - 12) * 12);
    await gifPage.evaluate(() => window.__lab.frame(1 / 12));
  } else if (i >= 28 && i < 40) {
    if (i === 28) await gifPage.mouse.up();
    await gifPage.evaluate(() => window.__lab.frame(1 / 12, { bands: { low: 1, mid: 0.8, high: 0.66 } }));
  } else if (i === 40) {
    await gifPage.click("#palette-btn");
    await gifPage.evaluate(() => window.__lab.frame(1 / 12));
  } else {
    await gifPage.evaluate(() => window.__lab.frame(1 / 12));
  }
  await shot(gifPage, `${dir}/frame_${String(i).padStart(4, "0")}.png`);
}
await gifPage.close();

const gif = join(root, "docs/astrodither.gif");
await run("ffmpeg", [
  "-y",
  "-framerate", String(fps),
  "-i", `${dir}/frame_%04d.png`,
  "-vf", "fps=12,scale=390:-1:flags=lanczos,split[s0][s1];[s0]palettegen=stats_mode=full:max_colors=128[p];[s1][p]paletteuse=dither=none",
  gif,
]);

const font = fontFile();
const phoneW = 390;
const phoneH = 844;
const deskW = Math.round(1280 * phoneH / 800);
const deskH = phoneH;
const labeled = [];
for (let i = 0; i < stills.length; i += 1) {
  const [src, label, viewport] = stills[i];
  const out = `${dir}/label_${String(i).padStart(2, "0")}.png`;
  const width = viewport.tag === "390" ? phoneW : deskW;
  const height = viewport.tag === "390" ? phoneH : deskH;
  await run("ffmpeg", [
    "-y", "-i", src,
    "-vf", `scale=${width}:${height}:flags=lanczos,pad=${width}:${height + 36}:0:36:color=black,drawtext=fontfile=${font}:text='${label}':x=14:y=9:fontsize=18:fontcolor=white`,
    "-update", "1",
    out,
  ]);
  labeled.push(out);
}

const rows = [];
for (let i = 0; i < 6; i += 1) {
  const row = `${dir}/row_${i}.png`;
  await run("ffmpeg", [
    "-y", "-i", labeled[i], "-i", labeled[i + 6],
    "-filter_complex", "[0][1]hstack=inputs=2",
    "-update", "1",
    row,
  ]);
  rows.push(row);
}
const sheet = join(root, "docs/astrodither-stills.png");
await run("ffmpeg", [
  "-y",
  ...rows.flatMap((row) => ["-i", row]),
  "-filter_complex", `${rows.map((_, i) => `[${i}]`).join("")}vstack=inputs=${rows.length}`,
  "-update", "1",
  sheet,
]);

const artifacts = process.env.ARTIFACTS || "/opt/cursor/artifacts";
mkdirSync(artifacts, { recursive: true });
copyFileSync(gif, join(artifacts, "astrodither.gif"));
copyFileSync(sheet, join(artifacts, "astrodither-stills.png"));
console.log(`gif ${gif}`);
console.log(`stills ${sheet}`);
await browser.close();
server.close();
