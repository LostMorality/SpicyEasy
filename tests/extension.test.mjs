import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import vm from "node:vm";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const code = readFileSync(join(root, "extension", "adfree.js"), "utf8");
const patchesPath = process.env.SPOTX_PATCHES;
const livePatches = patchesPath ? JSON.parse(readFileSync(patchesPath, "utf8")) : null;

function makeEnv({ version, fetchOk = true, props = null, settings = null }) {
  const calls = [];
  const log = (name) => (...args) => {
    calls.push([name, args]);
    return Promise.resolve();
  };
  const store = new Map();
  if (settings) store.set("adfree:settings", JSON.stringify(settings));
  const localStorage = {
    getItem: (k) => (store.has(k) ? store.get(k) : null),
    setItem: (k, v) => store.set(k, String(v)),
  };
  const head = [];
  const document = {
    getElementById: (id) => head.find((n) => n.id === id) || null,
    createElement: () => ({ id: "", textContent: "" }),
    head: { appendChild: (n) => head.push(n) },
  };
  const manager = (name) => ({ disable: log(`${name}.disable`) });
  const subscribers = [];
  class Slots {
    static SERVICE_ID = "spotify.ads.esperanto.slots.proto.Slots";
    getSlots() {
      calls.push(["getSlots", []]);
      return Promise.resolve({ adSlots: [{ slotId: "stream" }, { slotId: "mobile-screensaver" }] });
    }
    clearAllAds(a) {
      return log("clearAllAds")(a);
    }
  }
  class Testing {
    static SERVICE_ID = "spotify.ads.esperanto.testing.proto.Testing";
    addPlaytime(a) {
      return log("addPlaytime")(a);
    }
  }
  class Settings {
    static SERVICE_ID = "spotify.ads.esperanto.settings.proto.Settings";
    updateAdServerEndpoint(a) {
      return log("updateAdServerEndpoint")(a);
    }
    updateStreamTimeInterval(a) {
      return log("updateStreamTimeInterval")(a);
    }
    updateSlotEnabled(a) {
      return log("updateSlotEnabled")(a);
    }
    updateDisplayTimeInterval(a) {
      return log("updateDisplayTimeInterval")(a);
    }
  }
  const modules = { 1: () => ({ Slots, Testing }), 2: () => ({ nested: { Settings } }) };
  const req = (id) => modules[id]();
  req.m = modules;
  const chunk = { push: ([, , run]) => run(req) };
  const overrides = [];
  const properties = props || [];
  const menus = [];
  const Spicetify = {
    Platform: {
      version,
      AdManagers: {
        audio: { ...manager("audio"), inStreamApi: { adsCoreConnector: { clearSlot: log("clearSlot"), subscribeToSlot: (id, cb) => subscribers.push([id, cb]) } } },
        billboard: manager("billboard"),
        leaderboard: { disableLeaderboard: log("leaderboard.disable") },
        sponsoredPlaylist: manager("sponsoredPlaylist"),
        inStreamApi: manager("inStreamApi"),
        vto: { manager: manager("vto") },
        embeddedAd: { embeddedAdManager: manager("embeddedAd") },
      },
      UserAPI: {
        _product_state_service: {
          transport: {},
          putOverridesValues: log("putOverridesValues"),
          subValues: (q, cb) => calls.push(["subValues", [q]]),
        },
      },
      RemoteConfigDebugAPI: {
        getProperties: () => Promise.resolve(properties),
        setOverride: (a, b) => {
          overrides.push(a);
          return Promise.resolve();
        },
      },
    },
    Menu: {
      Item: class {
        constructor(label, on, cb) {
          Object.assign(this, { label, on, cb });
        }
        setState(v) {
          this.on = v;
        }
      },
      SubMenu: class {
        constructor(label, items) {
          Object.assign(this, { label, items });
        }
        register() {
          menus.push(this);
        }
      },
    },
    CosmosAsync: { get: log("cosmos.get"), post: log("cosmos.post") },
    Locale: { get: () => "Upgrade to Premium" },
    showNotification: log("notify"),
  };
  const fetch = async (url) => {
    calls.push(["fetch", [url]]);
    if (!fetchOk || !livePatches) throw new Error("offline");
    return { ok: true, json: async () => livePatches };
  };
  const timers = [];
  const context = {
    Spicetify,
    localStorage,
    document,
    fetch,
    AbortController,
    CSS: { escape: (s) => s.replace(/"/g, '\\"') },
    setTimeout: (fn, ms) => {
      if (ms >= 1000) timers.push(fn);
      else setImmediate(fn);
      return 0;
    },
    clearTimeout: () => {},
    console,
    Symbol,
    Promise,
  };
  context.window = context;
  context.rspackChunk = chunk;
  return { context, calls, overrides, menus, head, store, timers, subscribers };
}

async function run(env) {
  const p = vm.runInNewContext(code, env.context);
  await p;
  for (const t of env.timers.splice(0)) await t();
  await new Promise((r) => setTimeout(r, 20));
  return env.context.Adfree.status();
}

function propsFor(patches, ver) {
  const out = [];
  for (const g of ["DisableExp", "EnableExp", "CustomExp"]) {
    for (const e of Object.values(patches.others[g])) {
      const type = g === "CustomExp" ? (/^\d+$/.test(String(e.value)) ? "number" : "enum") : "boolean";
      out.push({ name: e.name, source: "web", type, localValue: undefined });
    }
  }
  return out;
}

test("core ad blocking calls run on a current client", async () => {
  const env = makeEnv({ version: "1.2.82.428.g0ac8be2b" });
  const st = await run(env);
  const names = env.calls.map((c) => c[0]);
  assert.equal(st.steps.core, "ok");
  assert.equal(st.steps.productState, "ok");
  assert.equal(st.steps.adManagers, "ok");
  const pso = env.calls.find((c) => c[0] === "putOverridesValues")[1][0];
  assert.deepEqual(JSON.parse(JSON.stringify(pso)), { pairs: { ads: "0", catalogue: "premium", product: "premium", type: "premium" } });
  for (const m of ["audio.disable", "billboard.disable", "leaderboard.disable", "sponsoredPlaylist.disable", "inStreamApi.disable", "vto.disable", "embeddedAd.disable", "addPlaytime"]) {
    assert.ok(names.includes(m), m);
  }
  assert.deepEqual([...st.slots], ["stream", "mobile-screensaver"]);
  const interval = env.calls.find((c) => c[0] === "updateStreamTimeInterval")[1][0];
  assert.equal(typeof interval.timeInterval, "bigint");
  assert.equal(env.subscribers.length, 2);
  assert.equal(env.menus[0].label, "Adfree");
  assert.match(env.head[0].textContent, /Upgrade to Premium/);
});

test("older clients get string intervals", async () => {
  const env = makeEnv({ version: "1.2.41.434" });
  await run(env);
  const interval = env.calls.find((c) => c[0] === "updateStreamTimeInterval")[1][0];
  assert.equal(interval.timeInterval, "0");
});

test("disabled in settings does nothing but the menu", async () => {
  const env = makeEnv({ version: "1.3.14.1", settings: { enabled: false } });
  await run(env);
  assert.equal(env.calls.filter((c) => c[0] === "putOverridesValues").length, 0);
  assert.equal(env.menus.length, 1);
  assert.equal(env.head.length, 0);
});

test("offline falls back to the bundled SpotX list", async () => {
  const bundled = JSON.parse(code.match(/const FALLBACK = (\{.*?\});\n/s)[1]);
  const env = makeEnv({ version: "1.3.14.1", fetchOk: false, props: propsFor(bundled, "1.3.14") });
  const st = await run(env);
  assert.equal(st.experiments.source, "bundled");
  assert.ok(st.experiments.wanted > 0);
  assert.equal(st.experiments.applied.length, st.experiments.wanted);
  for (const o of env.overrides) assert.ok(/ad|hpto|sponsor|leaderboard|billboard|upsell|leavebehind|inappmessaging|survey|gabito|betamax/i.test(o.ref.name), o.ref.name);
});

test("live SpotX list is fetched, cached and filtered by version", { skip: !livePatches }, async () => {
  const counts = {};
  for (const v of ["1.2.41.434", "1.2.70.409", "1.3.14.1"]) {
    const env = makeEnv({ version: v, props: propsFor(livePatches, v) });
    const st = await run(env);
    assert.ok(["spotx", "cache"].includes(st.experiments.source));
    assert.equal(env.calls.filter((c) => c[0] === "fetch").length, 1);
    assert.ok(env.store.has("adfree:spotx-exp"));
    counts[v] = st.experiments.wanted;
    for (const o of env.overrides) {
      const entry = ["DisableExp", "EnableExp", "CustomExp"].flatMap((g) => Object.values(livePatches.others[g])).find((e) => e.name === o.ref.name);
      const [a, b, c] = v.split(".").map(Number);
      const ver = [a, b, c];
      const pv = (s) => s.split(".").slice(0, 3).map(Number);
      const le = (x, y) => x[0] < y[0] || (x[0] === y[0] && (x[1] < y[1] || (x[1] === y[1] && x[2] <= y[2])));
      assert.ok(le(pv(entry.version.fr), ver), `${o.ref.name} fr`);
      if (entry.version.to) assert.ok(le(ver, pv(entry.version.to)), `${o.ref.name} to`);
    }
  }
  console.log("experiments per version", counts);
});

test("type coercion follows the client's property types", async () => {
  const bundled = JSON.parse(code.match(/const FALLBACK = (\{.*?\});\n/s)[1]);
  const env = makeEnv({ version: "1.3.14.1", fetchOk: false, props: propsFor(bundled, "1.3.14") });
  await run(env);
  for (const o of env.overrides) {
    if (o.ref.type === "boolean") assert.equal(typeof o.value, "boolean");
    if (o.ref.type === "number") assert.equal(typeof o.value, "number");
  }
});

for (const [kind, hasProps] of [["listed", true], ["unlisted", false]]) {
  test(`settings Spotify refuses are counted and reported (${kind})`, { skip: !livePatches }, async () => {
    const env = makeEnv({ version: "1.3.14.1", props: propsFor(livePatches, "1.3.14") });
    const api = env.context.Spicetify.Platform.RemoteConfigDebugAPI;
    if (!hasProps) delete api.getProperties;
    let refused = null;
    let refusing = true;
    api.setOverride = (a) => {
      const name = a.ref?.name ?? a.name;
      refused ??= name;
      return refusing && name === refused ? Promise.reject(new Error("refused")) : Promise.resolve();
    };
    const st = await run(env);
    assert.equal(st.experiments.failed.length, 1);
    assert.equal(st.experiments.applied.length, st.experiments.wanted - 1);
    assert.notEqual(st.steps.experiments, "ok");
    const item = env.menus[0].items.find((i) => i.label === "Update SpotX list now");
    await item.cb();
    const said = env.calls.filter((c) => c[0] === "notify").at(-1)[1];
    assert.match(said[0], /Spotify refused 1 of/);
    assert.equal(said[1], true);
    refusing = false;
    await item.cb();
    assert.match(env.calls.filter((c) => c[0] === "notify").at(-1)[1][0], /up to date/);
    assert.equal(env.context.Adfree.status().steps.experiments, "ok");
  });
}
