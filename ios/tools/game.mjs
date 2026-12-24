// Puts the game into ios/game, ready to be built into the app.
//   node tools/game.mjs <folder with the published game>    takes the newest published version (latest.json and files/)
//   node tools/game.mjs <folder with the game's source>     takes the game as it is there
// Prints the version as name= and code= lines.
import { createHash, createPublicKey, verify } from 'node:crypto';
import { cpSync, existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const KEY = 'MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAE/IBu+1tikWtS1SH0n/ipVxhoTAQOGBJXtZmL4U9Hddraj3OHIgRDg7VUSX2T1I8lE3Y2aWalhw5f1Aqd2+WDhw=='; // android/update-key.pub
const GAME = ['index.html', 'style.css', 'studio.png', 'js', 'vendor', 'models', 'music', 'fonts']; // as in the Android build
const from = process.argv[2], to = join(dirname(fileURLToPath(import.meta.url)), '../game');
const need = (ok, why) => { if (!ok) { console.error(why); process.exit(1); } };
need(from, 'Give the folder to take the game from.');
rmSync(to, { recursive: true, force: true });

let name, code;
if (existsSync(join(from, 'latest.json'))) {
  const { list, signature } = JSON.parse(readFileSync(join(from, 'latest.json'), 'utf8')), raw = Buffer.from(list, 'base64');
  need(verify('sha256', raw, createPublicKey({ key: Buffer.from(KEY, 'base64'), type: 'spki', format: 'der' }), Buffer.from(signature, 'base64')), 'latest.json is not signed with our key.');
  const latest = JSON.parse(raw); ({ name, code } = latest);
  for (const [path, [hash, size]] of Object.entries(latest.files)) {
    need(!path.split('/').includes('..'), 'Bad path: ' + path);
    const b = readFileSync(join(from, 'files', hash));
    need(b.length === size && createHash('sha256').update(b).digest('hex') === hash, 'Damaged file: ' + path);
    mkdirSync(dirname(join(to, path)), { recursive: true }); writeFileSync(join(to, path), b);
  }
} else {
  for (const g of GAME) cpSync(join(from, g), join(to, g), { recursive: true });
  const props = readFileSync(join(from, 'android/version.properties'), 'utf8');
  name = props.match(/^name=(.*)$/m)[1].trim(); code = +props.match(/^code=(.*)$/m)[1];
}

// Apple turns down apps with placeholder ads. Games that know the provider 'app' (js/ads.js) show the ads built into this app
// (App/Ads.swift), older ones none.
const real = /^  app: /m.test(readFileSync(join(to, 'js/ads.js'), 'utf8')) ? 'app' : 'none';
const page = join(to, 'index.html'), html = readFileSync(page, 'utf8'), quiet = html.replace("provider: 'demo'", `provider: '${real}'`);
need(quiet !== html, 'index.html no longer names the demo ads. Check which ads this app would show.');
writeFileSync(page, quiet);
console.log(`name=${name}\ncode=${code}\nads=${real}`);
