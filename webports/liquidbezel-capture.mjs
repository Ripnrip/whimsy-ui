// Renders docs/liquidbezel.gif and docs/liquidbezel-stills.png from the canvas port.
// Requires puppeteer-core and a system Chrome. Serves the repo so the module script loads.
//   NODE_PATH=/tmp/node-tools/node_modules node webports/liquidbezel-capture.mjs
import { createServer } from "node:http";
import { readFileSync, mkdirSync, copyFileSync, statSync } from "node:fs";
import { extname, join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { spawn } from "node:child_process";
import { createRequire } from "node:module";
const require = createRequire("/tmp/node-tools/package.json");
const puppeteer = require("puppeteer-core");

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const chrome = process.env.CHROME || "/usr/local/bin/google-chrome";
const types = { ".html": "text/html", ".mjs": "text/javascript", ".js": "text/javascript", ".png": "image/png" };

const server = createServer((req, res) => {
  const url = new URL(req.url, "http://127.0.0.1");
  const path = join(root, decodeURIComponent(url.pathname));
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
  args: ["--no-sandbox", "--disable-dev-shm-usage", "--font-render-hinting=none"],
});
const page = await browser.newPage();
await page.setViewport({ width: 390, height: 844, deviceScaleFactor: 1 });
await page.goto(`http://127.0.0.1:${port}/webports/liquidbezel.html?drive=1`, { waitUntil: "networkidle0" });
await page.waitForFunction(() => window.__ready === true);

const duration = await page.evaluate(() => window.__demoDuration);
const fps = 30;
const frames = Math.round(duration * fps);
const dir = "/tmp/liquidbezel-frames";
mkdirSync(dir, { recursive: true });

let written = 0;
async function grab(time) {
  await page.evaluate((t) => window.renderAt(t), time);
  const canvas = await page.$("#stage");
  await canvas.screenshot({ path: `${dir}/frame_${String(written).padStart(4, "0")}.png` });
  written += 1;
}

for (let i = 0; i < frames; i += 1) {
  await grab(i / fps);
}
// Slow-motion replay of the first stretch, half speed.
for (let i = 0; i < 48; i += 1) {
  await grab(0.30 + (i / 48) * 0.70);
}

const gif = join(root, "docs/liquidbezel.gif");
await new Promise((resolve, reject) => {
  const child = spawn("ffmpeg", [
    "-y", "-framerate", String(fps), "-i", `${dir}/frame_%04d.png`,
    "-vf", "fps=30,scale=390:-1:flags=lanczos,split[s0][s1];[s0]palettegen=stats_mode=diff:max_colors=160[p];[s1][p]paletteuse=dither=bayer:bayer_scale=3",
    gif,
  ], { stdio: "inherit" });
  child.on("exit", (code) => (code === 0 ? resolve() : reject(new Error(`ffmpeg ${code}`))));
});

const sheet = await page.evaluate(() => window.renderSheet());
await page.setViewport({ width: Math.ceil(sheet.width) + 40, height: Math.ceil(sheet.height) + 40, deviceScaleFactor: 2 });
const sheetCanvas = await page.$("#sheet");
const stills = join(root, "docs/liquidbezel-stills.png");
await sheetCanvas.screenshot({ path: stills });

const artifacts = "/opt/cursor/artifacts";
mkdirSync(artifacts, { recursive: true });
copyFileSync(gif, join(artifacts, "liquidbezel.gif"));
copyFileSync(stills, join(artifacts, "liquidbezel-stills.png"));

console.log(`gif ${gif} ${statSync(gif).size} bytes`);
console.log(`stills ${stills} ${sheet.width}x${sheet.height}`);
await browser.close();
server.close();
