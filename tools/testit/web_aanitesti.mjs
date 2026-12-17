// Web-version äänitesti: avaa julkaistun (tai paikallisen) pelin Chromium-selaimessa ilman ikkunaa ja mittaa,
// tuleeko Godotin ääniulostulosta oikeasti signaalia. Vertailuna soitetaan sama mittaus omalla testiäänellä:
// jos vertailu kuuluu mutta peli ei, vika on pelissä; jos kumpikaan ei kuulu, selainympäristö ei kelpaa mittariksi.
//
//   node tools/testit/web_aanitesti.mjs [url]
//
// Oletus-url on GitHub Pages -julkaisu. Selain etsitään koneelta (Chrome, Brave, Edge, Chromium) ja ajetaan omassa
// tilapäisprofiilissa, joten käyttäjän oma selain ei häiriinny. Vaatii vain Nodea (CDP WebSocketin yli).
import { spawn } from "node:child_process";
import { mkdtemp, rm, writeFile } from "node:fs/promises";
import { existsSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const URL_OLETUS = "https://santtu-seppanen.github.io/kranaatinheitin/";
const url = process.argv[2] || URL_OLETUS;
const PORTTI = 9333;
const KUVA = process.env.KRH_KUVA || join(tmpdir(), "krh-web-aanitesti.png");

const SELAIMET = [
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
  "/Applications/Chromium.app/Contents/MacOS/Chromium",
  "/Applications/Brave Browser.app/Contents/MacOS/Brave Browser",
  "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge",
  "/usr/bin/google-chrome",
  "/usr/bin/chromium",
];

// Mittari ajetaan ennen sivun omia skriptejä: jokainen ääniulostuloon menevä solmu saa rinnalleen analysaattorin.
const MITTARI = `
window.__m = {mittarit: [], puhe: [], virheet: []};
(() => {
  const alkup = AudioNode.prototype.connect;
  AudioNode.prototype.connect = function (kohde, ...muut) {
    const tulos = alkup.call(this, kohde, ...muut);
    try {
      if (kohde instanceof AudioDestinationNode) {
        const ctx = kohde.context;
        window.__ctx = ctx;
        const an = ctx.createAnalyser();
        an.fftSize = 2048;
        alkup.call(this, an);
        const tila = {nimi: this.constructor.name, huippu: 0, naytteita: 0, sampleRate: ctx.sampleRate};
        window.__m.mittarit.push(tila);
        const buf = new Float32Array(an.fftSize);
        setInterval(() => {
          an.getFloatTimeDomainData(buf);
          let max = 0;
          for (const v of buf) max = Math.max(max, Math.abs(v));
          tila.huippu = Math.max(tila.huippu, max);
          tila.naytteita++;
          tila.tila = ctx.state;
        }, 25);
      }
    } catch (e) { window.__m.virheet.push(String(e)); }
    return tulos;
  };
  if (window.speechSynthesis) {
    const sp = speechSynthesis.speak.bind(speechSynthesis);
    speechSynthesis.speak = (u) => { window.__m.puhe.push(u && u.text); return sp(u); };
  }
})();
`;

// Vertailu: oma oskillaattori samaan ääniulostuloon, mitattuna samalla tavalla.
const VERTAILU = `
(async () => {
  const ctx = window.__ctx || new AudioContext();
  if (ctx.state !== "running") { try { await ctx.resume(); } catch (e) {} }
  const osc = ctx.createOscillator();
  const gain = ctx.createGain();
  gain.gain.value = 0.2;
  const an = ctx.createAnalyser();
  an.fftSize = 2048;
  osc.connect(gain); gain.connect(an); gain.connect(ctx.destination);
  osc.start();
  const buf = new Float32Array(an.fftSize);
  let huippu = 0;
  for (let i = 0; i < 20; i++) {
    await new Promise(r => setTimeout(r, 25));
    an.getFloatTimeDomainData(buf);
    for (const v of buf) huippu = Math.max(huippu, Math.abs(v));
  }
  osc.stop();
  return JSON.stringify({huippu, tila: ctx.state, sampleRate: ctx.sampleRate});
})()
`;

const odota = (ms) => new Promise((r) => setTimeout(r, ms));

async function haeWs() {
  for (let i = 0; i < 60; i++) {
    try {
      const v = await fetch(`http://127.0.0.1:${PORTTI}/json/version`).then((r) => r.json());
      if (v.webSocketDebuggerUrl) return v.webSocketDebuggerUrl;
    } catch {}
    await odota(250);
  }
  throw new Error("selaimen debug-rajapinta ei vastannut");
}

class Cdp {
  constructor(ws) {
    this.ws = ws;
    this.id = 0;
    this.odottavat = new Map();
    ws.addEventListener("message", (ev) => {
      const v = JSON.parse(ev.data);
      const o = this.odottavat.get(v.id);
      if (o) { this.odottavat.delete(v.id); v.error ? o.rej(new Error(JSON.stringify(v.error))) : o.res(v.result); }
    });
  }
  laheta(method, params = {}, sessionId) {
    const id = ++this.id;
    return new Promise((res, rej) => {
      this.odottavat.set(id, { res, rej });
      this.ws.send(JSON.stringify({ id, method, params, sessionId }));
    });
  }
}

async function main() {
  const selain = SELAIMET.find((p) => existsSync(p));
  if (!selain) { console.log("TESTI VIKA: Chromium-pohjaista selainta ei löytynyt"); process.exit(1); }
  const profiili = await mkdtemp(join(tmpdir(), "krh-web-"));
  const proc = spawn(selain, [
    "--headless=new", `--remote-debugging-port=${PORTTI}`, `--user-data-dir=${profiili}`,
    "--autoplay-policy=no-user-gesture-required", "--no-first-run", "--no-default-browser-check",
    "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "about:blank",
  ], { stdio: "ignore" });

  let koodi = 0;
  try {
    const wsUrl = await haeWs();
    const ws = new WebSocket(wsUrl);
    await new Promise((r, j) => { ws.addEventListener("open", r); ws.addEventListener("error", j); });
    const cdp = new Cdp(ws);
    const { targetId } = await cdp.laheta("Target.createTarget", { url: "about:blank" });
    const { sessionId } = await cdp.laheta("Target.attachToTarget", { targetId, flatten: true });
    const S = sessionId;
    await cdp.laheta("Page.enable", {}, S);
    await cdp.laheta("Runtime.enable", {}, S);
    await cdp.laheta("Page.addScriptToEvaluateOnNewDocument", { source: MITTARI }, S);
    await cdp.laheta("Page.navigate", { url }, S);

    const lue = async (expr) => {
      const r = await cdp.laheta("Runtime.evaluate", { expression: expr, returnByValue: true, awaitPromise: true }, S);
      return r.result.value;
    };
    // Odota, että peli käynnistyy ja Godotin ääniulostulo syntyy; vasta sitten aloitetaan pelaaminen, jotta
    // mittausikkuna kattaa koko ammunnan (SwiftShader-renderöinti on hidas, joten aikaa annetaan reilusti).
    let valmis = false;
    for (let i = 0; i < 180; i++) {
      await odota(1000);
      if (await lue("window.__m ? window.__m.mittarit.length > 0 : false")) { valmis = true; break; }
    }
    console.log("TESTI ääniulostulo " + (valmis ? "syntyi" : "EI syntynyt") + " ennen pelaamista");
    await lue("window.__m.mittarit.forEach(t => { t.huippu = 0; t.naytteita = 0; }), 1");
    // Klikkaus ja Enter-painallukset: peli etenee valikoista ammuntaan.
    const klikkaa = async () => {
      for (const type of ["mousePressed", "mouseReleased"]) {
        await cdp.laheta("Input.dispatchMouseEvent", { type, x: 640, y: 360, button: "left", clickCount: 1 }, S);
      }
    };
    const enter = async () => {
      for (const type of ["keyDown", "keyUp"]) {
        await cdp.laheta("Input.dispatchKeyEvent", { type, windowsVirtualKeyCode: 13, nativeVirtualKeyCode: 13, key: "Enter", code: "Enter" }, S);
      }
    };
    await klikkaa();
    for (let i = 0; i < 26; i++) { await enter(); await odota(1500); }
    await odota(6000);
    // Kuvakaappaus todisteeksi siitä, mihin vaiheeseen peli ehti mittauksen aikana.
    const kuva = await cdp.laheta("Page.captureScreenshot", { format: "png" }, S);
    await writeFile(KUVA, Buffer.from(kuva.data, "base64"));
    console.log("TESTI kuva: " + KUVA);

    const m = JSON.parse(await lue("JSON.stringify(window.__m)"));
    const vertailu = JSON.parse(await lue(VERTAILU));
    const peli = m.mittarit.reduce((a, b) => (a && a.huippu > b.huippu ? a : b), null);
    console.log("TESTI peli:     " + JSON.stringify(peli));
    console.log("TESTI vertailu: " + JSON.stringify(vertailu));
    console.log("TESTI puhe:     " + JSON.stringify(m.puhe));
    if (!peli) { console.log("TESTI VIKA: pelin ääniulostuloa ei löytynyt (peli ei käynnistynyt?)"); koodi = 1; }
    else if (vertailu.huippu < 0.01) { console.log("TESTI EPÄVARMA: vertailuäänikään ei kuulu, selainympäristö ei kelpaa mittariksi"); koodi = 2; }
    else if (peli.huippu < 0.001) { console.log("TESTI VIKA: pelin äänistä ei tule signaalia, vaikka vertailuääni kuuluu"); koodi = 1; }
    else { console.log("TESTI OK: pelin äänet kuuluvat selaimessa (huippu " + peli.huippu.toFixed(3) + ")"); }
    ws.close();
  } catch (e) {
    console.log("TESTI VIKA: " + e.message);
    koodi = 1;
  } finally {
    proc.kill();
    await rm(profiili, { recursive: true, force: true }).catch(() => {});
  }
  process.exit(koodi);
}

main();
