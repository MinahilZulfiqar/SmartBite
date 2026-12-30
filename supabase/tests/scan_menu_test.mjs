// Tests the menu function with a fake Supabase and fake AIs, so it needs no
// keys and no internet. Run it with: node --test supabase/tests/scan_menu_test.mjs
import assert from "node:assert/strict";
import { beforeEach, test } from "node:test";

const ID = "11111111-2222-3333-4444-555555555555";
const PATH = `${ID}/menu-1.jpg`;
const keys = {
  SUPABASE_URL: "https://db.test", SUPABASE_ANON_KEY: "public-key",
  GEMINI_API_KEY: "fake-1", GROQ_API_KEY: "fake-2",
};
globalThis.Deno = { env: { get: (name) => keys[name] } };
console.error = () => {};

const json = (body, status = 200) => Response.json(body, { status });
const dish = {
  section: "BBQ", name: "Seekh Kabab", description: "", portion: "full", price: 480,
};
const fromGroq = (value) =>
  json({ choices: [{ message: { content: JSON.stringify(value) } }] });
const fromGemini = (value) =>
  json({ candidates: [{ content: { parts: [{ text: JSON.stringify(value) }] } }] });

let calls, user, profile, photo, save, groq, gemini;
beforeEach(() => {
  calls = [];
  user = () => json({ id: "admin-1" });
  profile = () => json([{ role: "admin" }]);
  photo = () => new Response("photo bytes");
  save = () => json([{ id: "draft-1" }], 201);
  groq = () => fromGroq({ dishes: [dish] });
  gemini = () => fromGemini({ dishes: [dish] });
});

globalThis.fetch = async (url, options) => {
  const kinds = {
    "/auth/v1/user": ["user", () => user()],
    "/rest/v1/profiles": ["profile", () => profile()],
    "/storage/": ["photo", () => photo()],
    "/rest/v1/ocr_extractions": ["save", () => save()],
    "api.groq.com": ["groq", () => groq()],
    "googleapis.com": ["gemini", () => gemini()],
  };
  const [, [kind, reply]] = Object.entries(kinds).find(([part]) => url.includes(part));
  calls.push({ kind, url, headers: options.headers, body: options.body && JSON.parse(options.body) });
  return reply();
};

const { default: scan } = await import("../functions/scan-menu/index.ts");
const good = { restaurant_id: ID, image_path: PATH, raw_text: "Seekh Kabab 480" };

async function send(body = good, headers = { Authorization: "Bearer me" }) {
  const response = await scan.fetch(
    new Request("http://x/scan-menu", { method: "POST", headers, body: JSON.stringify(body) }),
  );
  return { status: response.status, body: await response.json() };
}
const kinds = () => calls.map((call) => call.kind);
const call = (kind) => calls.find((one) => one.kind === kind);

test("Groq gets the photo and the text, and the draft is saved", async () => {
  const { status, body } = await send();
  assert.equal(status, 200);
  assert.deepEqual(body, { id: "draft-1", dishes: [dish], ai: "groq" });
  assert.deepEqual(kinds(), ["user", "profile", "photo", "groq", "save"]);

  const { model, messages, response_format } = call("groq").body;
  assert.equal(model, "qwen/qwen3.8-27b");
  const [text, image] = messages[1].content;
  assert.match(text.text, /Seekh Kabab 480/);
  const base64 = Buffer.from("photo bytes").toString("base64");
  assert.equal(image.image_url.url, `data:image/jpeg;base64,${base64}`);
  assert.equal(response_format.json_schema.strict, true);

  assert.deepEqual(call("save").body, {
    restaurant_id: ID, image_path: PATH, raw_text: "Seekh Kabab 480", draft_items: [dish],
  });
});

test("The photo and the draft use the login of the admin", async () => {
  await send();
  for (const kind of ["user", "profile", "photo", "save"]) {
    assert.equal(call(kind).headers.Authorization, "Bearer me", kind);
    assert.equal(call(kind).headers.apikey, "public-key", kind);
  }
  assert.match(call("profile").url, /id=eq\.admin-1$/);
});

test("Other people cost no AI request", async () => {
  assert.equal((await send(good, {})).status, 401);
  user = () => json({}, 401); // a fake or old login, or only the public key
  assert.equal((await send()).status, 401);
  user = () => json({ id: "someone" });
  for (const rows of [[{ role: "user" }], []]) {
    profile = () => json(rows);
    const { status, body } = await send();
    assert.equal(status, 403);
    assert.deepEqual(body, { error: "admins_only" });
  }
  profile = () => json({}, 500); // could not check, so no
  assert.equal((await send()).status, 500);
  assert.ok(!kinds().some((kind) => ["photo", "groq", "gemini", "save"].includes(kind)));
});

test("Wrong requests cost no AI request", async () => {
  const wrong = [
    null, {}, { ...good, restaurant_id: "x" }, { ...good, image_path: 5 },
    { ...good, image_path: "other/menu.jpg" }, { ...good, image_path: `${ID}/../x.jpg` },
    { ...good, image_path: `${ID}/menu.pdf` }, { ...good, raw_text: 5 },
    { ...good, raw_text: "x".repeat(20_001) },
  ];
  for (const body of wrong) assert.equal((await send(body)).status, 400);
  photo = () => json({}, 400);
  assert.deepEqual((await send()).body, { error: "photo_not_found" });
  assert.ok(!kinds().some((kind) => ["groq", "gemini", "save"].includes(kind)));
});

test("Gemini gets the same when Groq fails, also when the answer was cut off", async () => {
  const cutOff = () => json({ choices: [{ message: { content: '{"dishes":[{"na' } }] });
  for (const failure of [() => json({}, 429), () => json({}, 413), cutOff]) {
    calls = [];
    groq = failure;
    const { status, body } = await send();
    assert.equal(status, 200);
    assert.equal(body.ai, "gemini");
    assert.deepEqual(kinds().slice(3), ["groq", "gemini", "save"]);
  }
  assert.match(call("gemini").url, /gemini-3\.5-flash-lite:generateContent$/);
  const [image, text] = call("gemini").body.contents[0].parts;
  assert.deepEqual(image.inlineData, {
    mimeType: "image/jpeg", data: Buffer.from("photo bytes").toString("base64"),
  });
  assert.match(text.text, /Seekh Kabab 480/);
});

test("Each AI gets 40 seconds", async () => {
  const waits = [];
  const realTimeout = AbortSignal.timeout;
  AbortSignal.timeout = (ms) => (waits.push(ms), realTimeout(ms));
  groq = () => { throw new DOMException("Signal timed out.", "TimeoutError"); };
  assert.equal((await send()).body.ai, "gemini");
  AbortSignal.timeout = realTimeout;
  assert.deepEqual(waits.filter((ms) => ms === 40_000).length, 2);
});

test("Nothing is saved when both fail or no dish is found", async () => {
  groq = gemini = () => json({ error: "secret details" }, 500);
  assert.deepEqual(await send(), { status: 503, body: { error: "ai_unavailable" } });
  groq = () => fromGroq({ dishes: [] });
  assert.deepEqual(await send(), { status: 422, body: { error: "no_dishes" } });
  assert.ok(!kinds().includes("save"));
});

test("A draft that was not saved is an error, not a success", async () => {
  save = () => json({ message: "details" }, 403);
  assert.deepEqual(await send(), { status: 500, body: { error: "server_error" } });
});

test("Strange values from the AI are cleaned", async () => {
  groq = () => fromGroq({
    dishes: [
      { section: 5, name: " Naan ", description: null, portion: "huge", price: 0 },
      { ...dish, price: 12.5 },
      { ...dish, name: "  " },
      null,
    ],
  });
  assert.deepEqual((await send()).body.dishes, [
    { section: "", name: "Naan", description: "", portion: "", price: null },
    { ...dish, price: null },
  ]);
});

test("Broken letters are never saved, real special letters are", async () => {
  const spicy = { ...dish, description: "Jalapeños \u2014 very\nhot" };
  groq = () => fromGroq({ dishes: [{ ...dish, description: "jalape\u0011os" }] });
  gemini = () => fromGemini({ dishes: [spicy] });
  const { body } = await send();
  assert.equal(body.ai, "gemini");
  assert.equal(body.dishes[0].description, "Jalapeños \u2014 very hot");
  assert.deepEqual(call("save").body.draft_items, body.dishes);
});

test("Phone numbers in the text do not reach the AI, prices do", async () => {
  const raw_text = "Karahi 2350\nOrder: 0300 1234567";
  await send({ ...good, raw_text });
  const sent = call("groq").body.messages[1].content[0].text;
  assert.match(sent, /Karahi 2350/);
  assert.doesNotMatch(sent, /1234567/);
  assert.equal(call("save").body.raw_text, raw_text); // our own copy stays complete
});
