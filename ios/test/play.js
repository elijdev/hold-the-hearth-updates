// Runs inside the app on the start screen: waits a moment for the pictures, starts a night, walks about and reports.
const wait = s => new Promise(r => setTimeout(r, s * 1000)), $ = q => document.querySelector(q), faults = [];
addEventListener('error', e => faults.push(e.message)); addEventListener('unhandledrejection', e => faults.push(String(e.reason)));
const css = getComputedStyle(document.documentElement), save = () => JSON.parse(localStorage.getItem('hold-the-hearth.v1') || '{}');
const out = { app: window.HTH_APP, size: `${innerWidth}x${innerHeight}@${devicePixelRatio}`, agent: navigator.userAgent, runs: save().runs, embers: save().embers };
const probe = document.createElement('div'); probe.style.cssText = 'position:fixed;padding:var(--st) var(--sr) var(--sb) var(--sl)'; document.body.append(probe); out.safe = getComputedStyle(probe).padding; probe.remove();
const gl = document.createElement('canvas').getContext('webgl2'); out.gl = gl ? gl.getParameter(gl.VERSION) : 'none';
out.fonts = [...document.fonts].filter(f => f.status === 'loaded').map(f => f.family).join(); out.buzz = navigator.vibrate(30);
const a = new AudioContext(); await wait(1); out.audio = a.state; a.close();
out.ads = window.hthAds ? await Promise.race([window.hthAds.init().catch(String), wait(20).then(() => 'no answer')]) : 'none';
out.board = await (async () => { try { if (!crypto.subtle) return 'no crypto'; const { HOST } = await import('fires://game/js/board.js'); return (await fetch(HOST + '/board?day=' + new Date().toISOString().slice(0, 10))).status; } catch (e) { return String(e); } })();
await wait(6);
$('#free').click(); await wait(1.5); $('#go')?.click(); await wait(4);
out.playing = !$('#hud').hidden;
let n = 0, on = true; const t0 = performance.now(); requestAnimationFrame(function f() { n++; if (on) requestAnimationFrame(f); });
for (let i = 0; i < 10; i++) { const k = ['w', 'd', 's', 'a'][i % 4]; dispatchEvent(new KeyboardEvent('keydown', { key: k })); await wait(1.2); dispatchEvent(new KeyboardEvent('keyup', { key: k })); await wait(1.3); $('#ui .card')?.click(); }
on = false; out.fps = +(n / (performance.now() - t0) * 1000).toFixed(1); out.clock = $('#clock').textContent; out.faults = faults;
window.hthAds?.show('rewarded'); // the test takes a picture of it
return JSON.stringify(out);
