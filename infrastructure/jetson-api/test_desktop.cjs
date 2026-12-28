// Run via test_stack.py with loopback fixtures, never with a production token.
const assert = require("node:assert/strict");
const path = require("node:path");
const root = path.resolve(__dirname, "../../clients/desktop/electron");
const load = (name) => require(path.join(root, name + ".cjs"));
async function test() {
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
