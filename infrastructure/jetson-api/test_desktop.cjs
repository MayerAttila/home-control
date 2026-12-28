// Run via test_stack.py with loopback fixtures, never with a production token.
const assert = require("node:assert/strict");
const path = require("node:path");
const root = path.resolve(__dirname, "../../clients/desktop/electron");
const load = (name) => require(path.join(root, name + ".cjs"));
async function testJellyfin() {
  const jfRoot = path.resolve(__dirname, "../../services/media/jellyfin");
  const create = require(path.join(jfRoot, "service.cjs"));
  const dir = require("node:fs").mkdtempSync(
    path.join(require("node:os").tmpdir(), "hc-personal-"),
  );
  const fs = require("node:fs");
  const movies = path.join(dir, "Movies");
  fs.mkdirSync(movies);
  const instance = create({
    uploads: require(path.join(jfRoot, "uploads.cjs"))({
      HC_LIBRARY_MOVIES: movies,
    }),
    personal: require(path.join(jfRoot, "personal.cjs"))(dir, async () => ({})),
    initial: { id: "u1", name: "Test", device: "fake", token: "private-jf" },
    fetcher: async (url, opts) => {
      if (url.includes("/Users/Me?"))
        return Response.json({ Policy: { IsAdministrator: true } });
      if (url.includes("/Library/Refresh?"))
        return new Response(null, { status: 204 });
      assert.equal(opts.headers.range, "bytes=2-4");
      assert.equal(opts.headers["X-Emby-Token"], "private-jf");
      return new Response("abc", {
        status: 206,
        headers: { "Content-Range": "bytes 2-4/10", "X-Private": "secret" },
      });
    },
  });
  const empty = create({});
  const server = require(path.join(jfRoot, "http.cjs"))(
    process.env.HC_TEST_INTERNAL,
    (id) => (id === "a".repeat(64) ? instance : empty),
  );
  await new Promise((resolve, reject) =>
    server.once("error", reject).listen(8790, "127.0.0.1", resolve),
  );
  try {
    const jf = load("api-client").client.jellyfin("a".repeat(64));
    const other = load("api-client").client.jellyfin("b".repeat(64));
    const devices = require("../../services/devices/server.cjs").serve({
      key: process.env.HC_DEVICES_TOKEN,
      mediaKey: process.env.HC_TEST_INTERNAL,
      dir,
      handler: async (dir, action, ip) => ({ action, ip }),
    });
    await new Promise((ok, fail) =>
      devices.once("error", fail).listen(8791, "127.0.0.1", ok),
    );
    try {
      const payload = {
        action: { kind: "key", value: "HOME" },
        ip: "192.168.1.50",
      };
      assert.deepEqual(
        await load("api-client").client.tv("a".repeat(64), payload),
        payload,
      );
      await assert.rejects(
        load("api-client").client.tv("a".repeat(64), { action: "invalid" }),
      );
      console.log("Desktop -> API -> Devices OK");
    } finally {
      devices.close();
    }
    const info = await jf.call("profile", {});
    assert.equal(info.name, "Test");
    const input = {
      op: "migrate",
      owner: info.active,
      cards: [],
      seen: [],
      sent: [],
      enabled: false,
    };
    assert.equal((await jf.call("personal", input)).migrated, true);
    assert.equal(
      (await jf.call("personal", { owner: info.active, op: "get" })).enabled,
      false,
    );
    assert.ok((await other.call("personal", input)).error);
    assert.ok(!JSON.stringify(info).includes("private-jf"));
    assert.deepEqual((await other.call("profile", {})).profiles, []);
    const remote = load("media/upload-client")(
      { request: jf.call },
      require(path.join(jfRoot, "importer.cjs")),
    );
    const { folders } = await remote.storage();
    const sample = path.join(dir, "Example.2020.mp4");
    const bytes = Buffer.alloc(1100000, 23);
    fs.writeFileSync(sample, bytes);
    const { sources, choices } = await require(
      path.join(jfRoot, "batch.cjs"),
    ).collect([sample]);
    const rows = choices.map((r) => ({ ...r, location: folders[0].location }));
    const { paths } = await remote.transfer("preview", { rows }, sources);
    const result = await remote.transfer(
      "import",
      { rows, paths },
      sources,
      () => {},
      async () => ({ response: 1 }),
    );
    assert.equal(result.finished.length, 1, result.message);
    assert.deepEqual(fs.readFileSync(sample), bytes);
    assert.deepEqual(fs.readFileSync(paths[0].dest), bytes);
    assert.equal((await remote.storage()).folders[0].bytes, bytes.length);
    console.log(
      "Verified multipart Media import, storage and retained source OK",
    );
    const video = await jf.stream("/" + "f".repeat(32), "bytes=2-4");
    assert.equal(video.status, 206);
    assert.equal(video.headers.get("content-range"), "bytes 2-4/10");
    assert.equal(video.headers.get("x-private"), null);
    assert.equal(await video.text(), "abc");
    console.log("Jellyfin client isolation + video range OK");
  } finally {
    server.close();
    require("node:fs").rmSync(dir, { recursive: true, force: true });
  }
}
async function test() {
  await testJellyfin();
  const catalogServer = require("../../services/media/catalog/http.cjs")(
    { HC_MEDIA_TOKEN: process.env.HC_TEST_INTERNAL, HC_TMDB_TOKEN: "fixture" },
    async () => Response.json({ results: [{ id: 42, title: "Example" }] }),
  );
  delete process.env.HC_TEST_INTERNAL;
  await new Promise((resolve, reject) =>
    catalogServer.once("error", reject).listen(8789, "127.0.0.1", resolve),
  );
  try {
    const data = await load("api-client").client.request("media/catalog", {
      feed: "movie",
      query: "Example",
    });
    assert.equal(data.cards[0].id, "movie:42");
    assert.equal(data.configured, true);
  } finally {
    catalogServer.close();
  }
  const jetson = await load("jetson")();
  assert.equal(jetson.server.cpu, 1);
  const transfers = load("downloads")();
  const media = load("media-bridge")();
  const before = await transfers("list");
  assert.deepEqual(before.items, []);
  const bytes = Uint8Array.from(
    Buffer.from(process.env.HC_TEST_TORRENT, "base64"),
  ).buffer;
  assert.ok((await transfers("add", { folder: "movies", bytes })).ok);
  const { items } = await transfers("list");
  assert.equal(items.length, 1);
  assert.ok((await transfers("stop", { hash: items[0].hash })).ok);
  assert.ok((await transfers("start", { hash: items[0].hash })).ok);
  const result = await media({
    action: "search",
    input: { id: "movie:42", title: "Example", year: "2020" },
  });
  assert.equal(result.releases.length, 1);
  assert.ok(!result.demo);
  assert.equal((await media({ action: "targets" })).targets.length, 2);
  console.log("Desktop API client OK");
}
test().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
