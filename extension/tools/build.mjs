import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const patchesPath = process.argv[2];
if (!patchesPath) {
  console.error("usage: node build.mjs <path-to-SpotX-patches.json>");
  process.exit(2);
}
const patches = JSON.parse(readFileSync(patchesPath, "utf8"));
const strip = (group) =>
  Object.fromEntries(
    Object.entries(patches.others?.[group] ?? {}).map(([k, e]) => [k, { name: e.name, value: e.value, version: e.version, disable: e.disable }]),
  );
const fallback = { others: { DisableExp: strip("DisableExp"), EnableExp: strip("EnableExp"), CustomExp: strip("CustomExp") } };
const src = readFileSync(join(here, "..", "src", "adfree.src.js"), "utf8");
if (!src.includes("__FALLBACK__")) throw new Error("placeholder missing");
const group = (g) =>
  "{\n" + Object.entries(g).map(([k, v]) => `    ${JSON.stringify(k)}: ${JSON.stringify(v)}`).join(",\n") + "\n  }";
const literal =
  "{ \"others\": {\n" + Object.entries(fallback.others).map(([k, g]) => `  ${JSON.stringify(k)}: ${group(g)}`).join(",\n") + "\n} }";
if (JSON.stringify(Function(`return ${literal}`)()) !== JSON.stringify(fallback)) throw new Error("fallback literal mismatch");
const out = src.replace("__FALLBACK__", literal);
writeFileSync(join(here, "..", "adfree.js"), out);
console.log(`adfree.js written (${out.length} bytes)`);
