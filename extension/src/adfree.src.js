/*
 * Adfree, a Spicetify extension that turns off Spotify's ads.
 *
 * The way it blocks ads while Spotify runs is based on adblockify by rxri:
 *   https://github.com/rxri/spicetify-extensions
 *   Copyright (c) 2021-2023 CharlieS1103
 *   Copyright (c) 2024 ririxi
 * The list of ad switches comes from SpotX by amd64fox and contributors:
 *   https://github.com/SpotX-Official/SpotX
 *   Copyright (c) 2021-2026 amd64fox
 *
 * Both are under the MIT License:
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in all
 * copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
 * SOFTWARE.
 */
(async function adfree() {
  const NAME = "adfree";
  const VERSION = "1.0.0";
  const SETTINGS_KEY = "adfree:settings";
  const CACHE_KEY = "adfree:spotx-exp";
  const CACHE_TTL = 12 * 60 * 60 * 1000;
  const SOURCES = [
    "https://raw.githubusercontent.com/SpotX-Official/SpotX/main/patches/patches.json",
    "https://spotx-official.github.io/SpotX/patches/patches.json",
  ];
  const AD_EXP = /(^|[^a-z])ads?([^a-z]|$)|Ads|^Ad[A-Z]|Hpto|Sponsor|Leaderboard|Billboard|Upsell|Leavebehind|InAppMessaging|Survey|Gabito|betamax/;
  const FALLBACK = __FALLBACK__;
  const DEFAULTS = { enabled: true, hideUpsell: true, followSpotx: true };
  const PRODUCT_PAIRS = { ads: "0", catalogue: "premium", product: "premium", type: "premium" };
  const HIDE_CSS = [
    ".main-leaderboardComponent-container",
    ".sponsor-container",
    ".main-topBar-UpgradeButton",
    ".main-contextMenu-menuItem a[href^=\"https://www.spotify.com/premium/\"]",
    "#leaderboard-ad-element",
    "#view-billboard-ad",
    "div[data-testid*=\"hpto\"]",
    "[data-testid=\"billboard-minimized\"]",
    "[data-testid=\"billboard-image-link\"]",
    "[data-testid=\"home-ad-card\"]",
    "[data-testid=\"home-ads-container\"]",
    "[data-testid*=\"home-ad-\"]",
    "[data-testid=\"signup-bar\"]",
    "[data-testid=\"upgrade-button\"]",
    "[data-testid=\"sponsored-playlist\"]",
    "div:has(> .main-leaderboardComponent-container)",
  ];

  const state = { version: VERSION, steps: {}, errors: [], experiments: { source: "none", applied: [] } };
  window.Adfree = {
    status: () => JSON.parse(JSON.stringify(state)),
    settings: () => readSettings(),
    refresh: () => applyExperiments(true),
  };

  const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
  const note = (step, ok, detail) => {
    state.steps[step] = ok ? "ok" : "failed";
    if (!ok && detail) state.errors.push(`${step}: ${detail?.message ?? detail}`);
  };
  const waitFor = async (get, tries = 200, ms = 100) => {
    for (let i = 0; i < tries; i++) {
      try {
        const v = get();
        if (v) return v;
      } catch {}
      await sleep(ms);
    }
    return undefined;
  };

  function readSettings() {
    try {
      return { ...DEFAULTS, ...JSON.parse(localStorage.getItem(SETTINGS_KEY) || "{}") };
    } catch {
      return { ...DEFAULTS };
    }
  }
  function writeSettings(s) {
    localStorage.setItem(SETTINGS_KEY, JSON.stringify(s));
  }

  function parseVersion(v) {
    return String(v || "")
      .split(".")
      .slice(0, 3)
      .map((n) => Number.parseInt(n, 10) || 0);
  }
  function cmp(a, b) {
    for (let i = 0; i < 3; i++) {
      const d = (a[i] || 0) - (b[i] || 0);
      if (d) return d;
    }
    return 0;
  }
  function inRange(ver, fr, to) {
    if (!fr) return false;
    if (cmp(parseVersion(fr), ver) > 0) return false;
    if (to && cmp(parseVersion(to), ver) < 0) return false;
    return true;
  }

  function selectExperiments(patches, ver) {
    const o = patches?.others || {};
    const out = [];
    const pick = (group, kind) => {
      for (const [key, e] of Object.entries(o[group] || {})) {
        if (!e?.name || e.disable === true) continue;
        if (!AD_EXP.test(key) && !AD_EXP.test(e.name)) continue;
        if (!inRange(ver, e.version?.fr, e.version?.to)) continue;
        if (kind === "custom") out.push({ name: e.name, value: String(e.value ?? "") });
        else out.push({ name: e.name, value: kind === "enable" });
      }
    };
    pick("DisableExp", "disable");
    pick("EnableExp", "enable");
    pick("CustomExp", "custom");
    return out;
  }

  async function fetchPatches() {
    for (const url of SOURCES) {
      const ctl = new AbortController();
      const timer = setTimeout(() => ctl.abort(), 8000);
      try {
        const res = await fetch(url, { signal: ctl.signal, cache: "no-store" });
        if (!res.ok) continue;
        const json = await res.json();
        if (json?.others?.DisableExp) return json;
      } catch {
      } finally {
        clearTimeout(timer);
      }
    }
    return null;
  }

  function compact(patches) {
    const o = patches.others;
    const strip = (g) =>
      Object.fromEntries(
        Object.entries(o[g] || {}).map(([k, e]) => [k, { name: e.name, value: e.value, version: e.version, disable: e.disable }]),
      );
    return { others: { DisableExp: strip("DisableExp"), EnableExp: strip("EnableExp"), CustomExp: strip("CustomExp") } };
  }

  let latest = null;

  async function loadPatches(force) {
    let cached = latest;
    try {
      cached = cached || JSON.parse(localStorage.getItem(CACHE_KEY) || "null");
    } catch {}
    if (!force && cached?.data && cached.at && Date.now() - cached.at < CACHE_TTL) return { data: cached.data, source: "cache" };
    const fresh = await fetchPatches();
    if (fresh) {
      const data = compact(fresh);
      latest = { at: Date.now(), data };
      try {
        localStorage.setItem(CACHE_KEY, JSON.stringify(latest));
      } catch {}
      return { data, source: "spotx" };
    }
    if (cached?.data) return { data: cached.data, source: "stale-cache" };
    return { data: FALLBACK, source: "bundled" };
  }

  async function setRemoteConfig(list) {
    const api = Spicetify.Platform?.RemoteConfigDebugAPI;
    const applied = [];
    const failed = [];
    if (api?.getProperties && api?.setOverride) {
      const props = await api.getProperties();
      for (const exp of list) {
        const ref = props.find((p) => p?.name === exp.name && (p?.source === "web" || !p?.source));
        if (!ref) continue;
        let value = exp.value;
        if (ref.type === "number") value = Number(value);
        else if (ref.type === "boolean") value = value === true || value === "true";
        if (ref.localValue === value) continue;
        try {
          await api.setOverride({ ref, value }, { autoRunOverrideEffects: true });
          applied.push(exp.name);
        } catch {
          failed.push(exp.name);
        }
      }
      return { applied, failed };
    }
    if (api?.setOverride) {
      for (const exp of list) {
        const type = typeof exp.value === "boolean" ? "boolean" : /^\d+$/.test(exp.value) ? "number" : "enum";
        const value = type === "number" ? Number(exp.value) : exp.value;
        try {
          await api.setOverride({ source: "web", type, name: exp.name }, value);
          applied.push(exp.name);
        } catch {
          failed.push(exp.name);
        }
      }
      return { applied, failed };
    }
    if (Spicetify.RemoteConfigResolver?.value?.setOverrides && typeof Spicetify.createInternalMap === "function") {
      const map = Object.fromEntries(list.map((e) => [e.name, e.value]));
      Spicetify.RemoteConfigResolver.value.setOverrides(Spicetify.createInternalMap(map));
      return { applied: list.map((e) => e.name), failed };
    }
    throw new Error("no remote config API");
  }

  let queue = Promise.resolve();

  function applyExperiments(force = false) {
    queue = queue.then(() => applyNow(force));
    return queue;
  }

  async function applyNow(force) {
    try {
      const ver = parseVersion(Spicetify.Platform?.version);
      const { data, source } = await loadPatches(force);
      const list = selectExperiments(data, ver);
      const { applied, failed } = await setRemoteConfig(list);
      state.experiments = { source, wanted: list.length, applied, failed };
      note("experiments", !failed.length, failed.length ? new Error(`Spotify refused ${failed.length} of ${list.length}`) : undefined);
      return state.experiments;
    } catch (e) {
      note("experiments", false, e);
      return null;
    }
  }

  function injectCss() {
    if (document.getElementById("adfree-css")) return;
    const style = document.createElement("style");
    style.id = "adfree-css";
    const upgrade = Spicetify.Locale?.get?.("upgrade.tooltip.title");
    const extra = upgrade && typeof upgrade === "string" ? [`button[title="${CSS.escape(upgrade)}"]`, `button[aria-label="${CSS.escape(upgrade)}"]`] : [];
    style.textContent = `${[...HIDE_CSS, ...extra].join(",")}{display:none !important}`;
    document.head.appendChild(style);
  }

  async function loadModules() {
    const queue = await waitFor(() => window.rspackChunk || window.webpackChunkclient_web || window.rspackChunkclient_web, 100, 50);
    if (!queue) return { cache: [], fns: [] };
    const req = queue.push([[Symbol(NAME)], {}, (r) => r]);
    const factories = new Set(Object.values(req.m));
    const cache = [];
    for (const id of Object.keys(req.m)) {
      try {
        cache.push(req(id));
      } catch {}
    }
    const fns = [];
    for (const mod of cache) {
      if (!mod || typeof mod !== "object") continue;
      let values;
      try {
        values = Object.values(mod);
      } catch {
        continue;
      }
      for (const v of values) {
        if (typeof v === "function" && !factories.has(v)) fns.push(v);
        else if (v && typeof v === "object") {
          try {
            for (const w of Object.values(v)) if (typeof w === "function" && !factories.has(w)) fns.push(w);
          } catch {}
        }
      }
    }
    return { cache, fns };
  }

  function makeClient(fns, ids, transport) {
    const C = fns.find((f) => ids.includes(f?.SERVICE_ID));
    return C ? new C(transport) : null;
  }

  async function runSteps(steps) {
    let failed = null;
    for (const step of steps) {
      try {
        await step();
      } catch (e) {
        failed = failed || e || new Error("unknown error");
      }
    }
    return failed;
  }

  async function startCore() {
    const { Platform } = Spicetify;
    const managers = await waitFor(() => (Platform?.AdManagers?.audio ? Platform.AdManagers : undefined));
    if (!managers) throw new Error("AdManagers not found");
    const user = Platform.UserAPI;
    const productState = user?._product_state || user?._product_state_service || Platform.ProductStateAPI?.productStateApi;
    if (!productState?.putOverridesValues) throw new Error("ProductState API not found");
    const ver = parseVersion(Platform.version);
    const bigint = cmp(ver, [1, 2, 82]) >= 0;
    const { cache, fns } = await loadModules();
    const transport = productState.transport;
    const slotsClient = makeClient(fns, ["spotify.ads.esperanto.slots.proto.Slots", "spotify.ads.esperanto.proto.Slots"], transport);
    const testingClient = makeClient(fns, ["spotify.ads.esperanto.testing.proto.Testing", "spotify.ads.esperanto.proto.Testing"], transport);
    const settingsClient =
      cache.find((m) => m?.settingsClient)?.settingsClient ||
      makeClient(fns, ["spotify.ads.esperanto.settings.proto.Settings", "spotify.ads.esperanto.proto.Settings"], transport);

    const forcePremium = async () => {
      try {
        await productState.putOverridesValues({ pairs: PRODUCT_PAIRS });
        note("productState", true);
      } catch (e) {
        note("productState", false, e);
      }
    };

    const disableManagers = async () => {
      const m = Platform.AdManagers;
      const off = async (x) => {
        if (typeof x?.disable === "function") await x.disable();
      };
      try {
        if (testingClient?.addPlaytime) await testingClient.addPlaytime({ seconds: -100000000000 });
        else await Spicetify.CosmosAsync?.post("sp://ads/v1/testing/playtime", { value: -100000000000 });
      } catch {}
      const failed = await runSteps([
        () => off(m.audio),
        () => {
          if (m.audio) m.audio.isNewAdsNpvEnabled = false;
        },
        () => off(m.billboard),
        () => m.leaderboard?.disableLeaderboard?.(),
        () => off(m.sponsoredPlaylist),
        () => off(m.inStreamApi),
        () => off(m.vto?.manager),
        () => {
          if (m.vto) m.vto.isNewAdsNpvEnabled = false;
        },
        () => off(m.embeddedAd?.embeddedAdManager),
      ]);
      note("adManagers", !failed, failed);
    };

    const muteSlot = async (slotId) => {
      if (!slotId) return;
      const zero = bigint ? 0n : "0";
      const steps = [
        () => managers.audio?.inStreamApi?.adsCoreConnector?.clearSlot?.(slotId),
        () => slotsClient?.clearAllAds?.({ slotId }),
        () => settingsClient?.updateAdServerEndpoint?.({ slotIds: [slotId], url: "http://localhost/no/thanks" }),
        () => settingsClient?.updateStreamTimeInterval?.({ slotId, timeInterval: zero }),
        () => settingsClient?.updateSlotEnabled?.({ slotId, enabled: false }),
        () => settingsClient?.updateDisplayTimeInterval?.({ slotId, timeInterval: zero }),
      ];
      const failed = await runSteps(steps);
      note(`slot:${slotId}`, !failed, failed);
    };

    let slots = [];
    try {
      if (slotsClient?.getSlots) slots = (await slotsClient.getSlots()).adSlots || [];
      else slots = (await Spicetify.CosmosAsync.get("sp://ads/v1/slots")) || [];
      note("slots", true);
    } catch (e) {
      note("slots", false, e);
    }
    const ids = [...new Set(slots.map((s) => s.slotId || s.slot_id).filter(Boolean))];
    state.slots = ids;

    const onSlot = (data) => {
      muteSlot(data?.adSlotEvent?.slotId);
      disableManagers();
    };
    for (const id of ids) {
      try {
        managers.audio.inStreamApi.adsCoreConnector.subscribeToSlot(id, onSlot);
      } catch {}
      muteSlot(id);
    }

    await forcePremium();
    await disableManagers();
    try {
      productState.subValues({ keys: Object.keys(PRODUCT_PAIRS) }, () => {
        forcePremium();
        disableManagers();
      });
    } catch {}
    setTimeout(() => ids.forEach(muteSlot), 5000);
  }

  function buildMenu(settings) {
    const { Menu } = Spicetify;
    if (!Menu?.SubMenu || !Menu?.Item) return;
    const toggles = [
      ["enabled", "Block ads"],
      ["hideUpsell", "Hide upgrade buttons and banners"],
      ["followSpotx", "Follow SpotX ad experiment list"],
    ];
    const items = toggles.map(
      ([key, label]) =>
        new Menu.Item(label, settings[key], (self) => {
          const s = readSettings();
          s[key] = !s[key];
          writeSettings(s);
          self.setState(s[key]);
          Spicetify.showNotification?.("Adfree: restart Spotify to apply this change");
        }),
    );
    items.push(
      new Menu.Item("Update SpotX list now", false, async () => {
        const done = await applyExperiments(true);
        let text = "could not reach SpotX, so the saved list stays in use";
        if (!done) text = "the SpotX list could not be applied";
        else if (done.failed.length) text = `Spotify refused ${done.failed.length} of the ${done.wanted} settings in the SpotX list`;
        else if (done.source === "spotx") text = `SpotX list is up to date (${done.applied.length} changed)`;
        Spicetify.showNotification?.(`Adfree: ${text}`, !done || done.failed.length > 0);
      }),
    );
    new Menu.SubMenu("Adfree", items).register();
  }

  await waitFor(() => Spicetify?.Platform && Spicetify?.Menu && Spicetify?.CosmosAsync);
  const settings = readSettings();
  buildMenu(settings);
  if (!settings.enabled) return;
  if (settings.hideUpsell) injectCss();
  try {
    await startCore();
    note("core", true);
  } catch (e) {
    note("core", false, e);
  }
  if (settings.followSpotx) {
    await applyExperiments(false);
    setTimeout(() => applyExperiments(false), 3000);
  }
})();
