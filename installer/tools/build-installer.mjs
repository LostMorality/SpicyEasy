import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { createHash, createPrivateKey, createPublicKey, generateKeyPairSync, sign } from "node:crypto";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..", "..");
const read = (...p) => readFileSync(join(root, ...p), "utf8").replace(/^\uFEFF/, "").replace(/\r\n/g, "\n").replace(/\n+$/, "");
const problems = [];
const arg = (name) => {
  const i = process.argv.indexOf(name);
  return i > 0 ? process.argv[i + 1] : "";
};
const updateUrl = arg("--update-url");
const downloadUrl = arg("--download-url");
const urlOk = (u) => /^https:\/\/[A-Za-z0-9.\-]+(:\d+)?\/[A-Za-z0-9._~\/\-+=?]*$/.test(u);
const wantsUpdates = ["--update-url", "--download-url"].some((n) => process.argv.some((a) => a === n || a.startsWith(n + "=")));
if (wantsUpdates && !(urlOk(updateUrl) && urlOk(downloadUrl))) {
  console.error("--update-url and --download-url must both be given, as plain https addresses.");
  process.exit(1);
}
const keyDir = join(root, "installer", "keys");
const b64 = (s) => Buffer.from(s, "base64url").toString("base64");
let privateKey = null;
let publicXml = "";
if (updateUrl) {
  const pem = join(keyDir, "private.pem");
  if (!existsSync(pem)) {
    mkdirSync(keyDir, { recursive: true });
    const pair = generateKeyPairSync("rsa", { modulusLength: 3072 });
    writeFileSync(pem, pair.privateKey.export({ type: "pkcs8", format: "pem" }), { mode: 0o600 });
    writeFileSync(join(keyDir, ".gitignore"), "private.pem\n");
    console.log(`New update key made in ${keyDir}. Keep private.pem safe and never share or publish it.`);
  }
  privateKey = createPrivateKey(readFileSync(pem));
  const jwk = createPublicKey(privateKey).export({ format: "jwk" });
  publicXml = `<RSAKeyValue><Modulus>${b64(jwk.n)}</Modulus><Exponent>${b64(jwk.e)}</Exponent></RSAKeyValue>`;
}
const embeds = [
  ["PS", "engine", read("installer", "src", "engine.ps1")],
  ["FILE", "adfree.js", read("extension", "adfree.js")],
  ["FILE", "adfree-patch.ini", read("extension", "patches", "adfree-patch.ini")],
  ["FILE", "credits.txt", read("installer", "src", "credits.txt")],
];
if (publicXml) embeds.push(["FILE", "update-key.xml", publicXml]);
const check = (name, text) => {
  text.split("\n").forEach((line, i) => {
    const at = `${name}:${i + 1}`;
    if (/[^\x09\x20-\x7e]/.test(line)) problems.push(`${at} has a non-ASCII or control character`);
    if (line.length > 4000) problems.push(`${at} is ${line.length} characters long`);
  });
};
const checkEmbedded = (name, text) => {
  check(name, text);
  text.split("\n").forEach((line, i) => {
    const at = `${name}:${i + 1}`;
    if (/^[\s,;=]*:/.test(line)) problems.push(`${at} would read as a batch label`);
    if (/^#(END|PS:|FILE:)/.test(line)) problems.push(`${at} would end or start an embedded section`);
  });
};
let bat = read("installer", "src", "Spicetify_Installer.src.bat");
const build = (bat.match(/^set SPX_BUILD=(\d+)$/m) || [])[1];
const version = (bat.match(/^set "SPX_VERSION=([\d.]+)"$/m) || [])[1];
if (!build || !version) problems.push("the source needs set SPX_BUILD=<number> and set \"SPX_VERSION=<x.y.z>\" lines");
if (!/^set "SPX_UPDATE_URL="$/m.test(bat)) problems.push('the source needs an empty set "SPX_UPDATE_URL=" line');
bat = bat.replace(/^set "SPX_UPDATE_URL="$/m, `set "SPX_UPDATE_URL=${updateUrl}"`);
check("Spicetify_Installer.src.bat", bat);
const firstSection = bat.search(/^#(PS|FILE):/m);
if (firstSection < 0) problems.push("the source has no embedded sections");
const head = bat.slice(0, firstSection);
const tail = bat.slice(firstSection);
if (/^\s*rem\b|^::/im.test(head)) problems.push("the batch part has comment lines");
const sections = [...tail.matchAll(/^#(PS|FILE):([\w.\-]+)\n([\s\S]*?)\n#END$/gm)];
for (const [, kind, name, body] of sections) checkEmbedded(`${kind}:${name}`, body);
const names = new Set(sections.map((m) => `${m[1]}:${m[2]}`));
for (const [kind, name, body] of embeds) {
  if (names.has(`${kind}:${name}`)) problems.push(`${kind}:${name} is in the source already`);
  checkEmbedded(`${kind}:${name}`, body);
}
for (const [where, text] of [["adfree.js", embeds[1][2]], ["credits.txt", embeds.find((e) => e[1] === "credits.txt")[2]], ["the top of the .bat", head.slice(0, 2000)]])
  for (const line of ["Copyright (c) 2021-2023 CharlieS1103", "Copyright (c) 2024 ririxi", "Copyright (c) 2021-2026 amd64fox"])
    if (!text.includes(line)) problems.push(`${where} lost its credit: ${line}`);
const labels = new Set([...head.matchAll(/^:(\w+)/gm)].map((m) => m[1].toLowerCase()));
const jumps = [...head.matchAll(/\b(?:goto\s+:?|call\s+:)(\w+)(?![\w%])/gi)].map((m) => m[1].toLowerCase()).filter((l) => l !== "eof" && !l.includes("%"));
for (const j of new Set(jumps)) if (!labels.has(j)) problems.push(`goto or call to a missing label: ${j}`);
for (const ref of head.matchAll(/goto fix%pick%/g)) for (const k of "1234567") if (!labels.has(`fix${k}`)) problems.push(`missing label fix${k}`);
for (const m of head.matchAll(/call :ps (\w+)/g)) if (!names.has(`PS:${m[1]}`)) problems.push(`call :ps ${m[1]} has no #PS:${m[1]} section`);
// cmd ignores case in names, so a second "set n=" would replace the %N% colour code.
for (const c of "GRYCN") if ([...head.matchAll(new RegExp(`\\bset\\s+(?:/[ap]\\s+)?"?${c}=`, "gi"))].length !== 1) problems.push(`%${c}% is a colour code and must be set exactly once`);
if (problems.length) {
  console.error(problems.join("\n"));
  process.exit(1);
}
const out = [bat, ...embeds.map(([kind, name, body]) => `#${kind}:${name}\n${body}\n#END`)].join("\n\n") + "\n";
const bytes = Buffer.from(out.replace(/\n/g, "\r\n"), "ascii");
const target = join(root, "installer", "Spicetify_Installer.bat");
writeFileSync(target, bytes);
const sha256 = createHash("sha256").update(bytes).digest("hex");
console.log(`Spicetify_Installer.bat v${version} build ${build} written: ${out.split("\n").length - 1} lines, ${sections.length + embeds.length} embedded files, SHA-256 ${sha256}`);
if (privateKey) {
  const dist = join(root, "installer", "dist");
  mkdirSync(dist, { recursive: true });
  writeFileSync(join(dist, "Spicetify_Installer.bat"), bytes);
  const manifest = { version, build: Number(build), url: downloadUrl, sha256, signature: sign("sha256", bytes, privateKey).toString("base64") };
  writeFileSync(join(dist, "update.json"), JSON.stringify(manifest, null, 2) + "\n");
  console.log(`Update files written to ${dist}: upload Spicetify_Installer.bat to ${downloadUrl} and update.json to ${updateUrl}.`);
}
