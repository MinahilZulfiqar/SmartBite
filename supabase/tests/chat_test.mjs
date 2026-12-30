// Tests the chat function with fake AI answers, so it needs no keys and no
// internet. Run it with: node --test supabase/tests/chat_test.mjs
import assert from "node:assert/strict";
import { beforeEach, test } from "node:test";

let keys, calls, gemini, groq;
globalThis.Deno = { env: { get: (name) => keys[name] } };
console.error = () => {}; // the function logs every failure

const good = {
  is_about_food: true,
  search: "karahi",
  category: "desi",
  area: "Gulberg",
  people: 4,
  budget: 3000,
  budget_is_per_person: false,
};
const json = (body, status = 200) => Response.json(body, { status });
const fromGemini = (value) =>
  json({
    candidates: [{
      content: {
        parts: [
          { text: "thinking", thought: true },
          { text: JSON.stringify(value) },
        ],
      },
    }],
  });
const fromGroq = (value) =>
  json({ choices: [{ message: { content: JSON.stringify(value) } }] });

globalThis.fetch = async (url, options) => {
  const ai = url.includes("googleapis.com") ? "gemini" : "groq";
  calls.push({ ai, url, headers: options.headers, body: JSON.parse(options.body) });
  return ai === "gemini" ? gemini() : groq();
};

// Every test starts an hour later, so a break from the last test is over
let hours = 0;
const realNow = Date.now;
const goTo = (hour, seconds = 0) => {
  Date.now = () => realNow() + (hour * 3600 + seconds) * 1000;
};

beforeEach(() => {
  goTo(++hours);
  keys = { GEMINI_API_KEY: "fake-1", GROQ_API_KEY: "fake-2" };
  calls = [];
  gemini = () => fromGemini(good);
  groq = () => fromGroq(good);
});

const { default: chat } = await import("../functions/chat/index.ts");

async function send(body, method = "POST") {
  const response = await chat.fetch(
    new Request("http://x/chat", {
      method,
      body: method === "POST"
        ? typeof body === "string" ? body : JSON.stringify(body)
        : undefined,
    }),
  );
  return { status: response.status, headers: response.headers, body: await response.json() };
}
const understand = (message, more = {}) =>
  send({ step: "understand", message, ...more });
const reply = (results, message = "dinner for 4") =>
  send({ step: "reply", message, results });

test("Gemini turns a message into filters", async () => {
  const { status, body } = await understand("karahi for 4 under 3k", {
    areas: ["Gulberg", "DHA Phase 5"],
  });
  assert.equal(status, 200);
  const { budget_is_per_person: _, ...filters } = good;
  // With a dish, the category is not used
  assert.deepEqual(body, { filters: { ...filters, category: "any", is_follow_up: false }, ai: "gemini" });
  assert.equal(calls.length, 1);
  assert.match(calls[0].url, /gemini-3\.5-flash-lite:generateContent$/);
  assert.equal(calls[0].headers["x-goog-api-key"], "fake-1");
  assert.match(calls[0].body.contents[0].parts[0].text, /DHA Phase 5/);
});

test("Groq is used for every kind of Gemini failure", async () => {
  const failures = {
    "limit reached": () => json({}, 429),
    "server error": () => json({}, 500),
    "no internet": () => { throw new Error("network"); },
    "empty answer": () => json({ candidates: [] }),
    "not JSON": () => json({ candidates: [{ content: { parts: [{ text: "Hi!" }] } }] }),
  };
  for (const [name, failure] of Object.entries(failures)) {
    calls = [];
    goTo(++hours);
    gemini = failure;
    const { status, body } = await understand("karahi");
    assert.equal(status, 200, name);
    assert.equal(body.ai, "groq", name);
    assert.deepEqual(calls.map((call) => call.ai), ["gemini", "groq"], name);
  }
  assert.equal(calls[1].body.model, "openai/gpt-oss-20b");
  assert.equal(calls[1].headers.Authorization, "Bearer fake-2");
  assert.equal(calls[1].body.response_format.json_schema.strict, true);
});

test("Gemini gets a one-minute break after it was too busy", async () => {
  gemini = () => json({}, 503);
  await understand("karahi");
  gemini = () => fromGemini(good);
  goTo(hours, 50);
  assert.equal((await understand("karahi")).body.ai, "groq");
  assert.deepEqual(calls.map((call) => call.ai), ["gemini", "groq", "groq"]);
  goTo(hours, 70);
  assert.equal((await understand("karahi")).body.ai, "gemini");
});

test("During the break, Gemini is still the last chance", async () => {
  gemini = () => json({}, 503);
  await understand("karahi");
  gemini = () => fromGemini(good);
  groq = () => json({}, 429); // the free limit for this minute
  assert.equal((await understand("karahi")).body.ai, "gemini");
});

test("A slow Gemini is stopped after 4 seconds", async () => {
  const waits = [];
  const realTimeout = AbortSignal.timeout;
  AbortSignal.timeout = (ms) => (waits.push(ms), realTimeout(ms));
  gemini = () => { throw new DOMException("Signal timed out.", "TimeoutError"); };
  assert.equal((await understand("karahi")).body.ai, "groq");
  AbortSignal.timeout = realTimeout;
  assert.deepEqual(waits, [4000, 8000]);
});

test("A missing Gemini key also uses Groq", async () => {
  delete keys.GEMINI_API_KEY;
  assert.equal((await understand("karahi")).body.ai, "groq");
});

test("Both fail: a clear error without details", async () => {
  gemini = groq = () => json({ error: "secret details" }, 500);
  const { status, body } = await understand("karahi");
  assert.equal(status, 503);
  assert.deepEqual(body, { error: "ai_unavailable" });
});

test("Strange values from the AI are cleaned", async () => {
  gemini = () => fromGemini({
    is_about_food: "yes",
    search: "x".repeat(500),
    category: "sushi",
    area: 5,
    people: -3,
    budget: 12.5,
  });
  assert.deepEqual((await understand("hi")).body.filters, {
    is_about_food: false,
    is_follow_up: false,
    search: "x".repeat(60),
    category: "any",
    area: "",
    people: 0,
    budget: 0,
  });
});

test("The category is used only without a dish", async () => {
  const category = async (search, category) => {
    gemini = () => fromGemini({ ...good, search, category });
    return (await understand("hi")).body.filters.category;
  };
  assert.equal(await category("bbq", "fast_food"), "any");
  assert.equal(await category("", "coffee_shop"), "coffee_shop");
  assert.equal(await category("", "sushi"), "any");
});

test("A budget for each person becomes one total", async () => {
  gemini = () => fromGemini({ ...good, budget: 500, budget_is_per_person: true });
  assert.equal((await understand("500 each, 4 people")).body.filters.budget, 2000);
  gemini = () =>
    fromGemini({ ...good, people: 0, budget: 500, budget_is_per_person: true });
  const { people, budget } = (await understand("500 per head")).body.filters;
  assert.deepEqual([people, budget], [0, 500]); // the app asks how many
});

test("A budget that the AI multiplied already is not multiplied again", async () => {
  const total = async (message, people, budget) => {
    gemini = () =>
      fromGemini({ ...good, people, budget, budget_is_per_person: true });
    return (await understand(message)).body.filters.budget;
  };
  assert.equal(await total("me and 2 friends, 700 each", 3, 2100), 2100);
  assert.equal(await total("me and 2 friends, 700 each", 3, 700), 2100);
  assert.equal(await total("4 of us, 1,500 per head", 4, 6000), 6000);
  assert.equal(await total("4 of us, 1.5k per head", 4, 6000), 6000);
  assert.equal(await total("4 of us, 1.5k per head", 4, 1500), 6000);
  assert.equal(await total("1000 each for 1", 1, 1000), 1000);
});

test("A big group is not made smaller without saying so", async () => {
  gemini = () => fromGemini({ ...good, people: 100, budget: 150000 });
  const { people, budget } = (await understand("100 people, 150000")).body.filters;
  assert.deepEqual([people, budget], [100, 150000]);
});

const nothing = {
  is_about_food: true, is_follow_up: true, search: "", category: "any",
  area: "", people: 0, budget: 0, budget_is_per_person: false,
};
const earlier = { ...good, area: "Fort Road", category: "any" };
const ask = async (answer, before = earlier, message = "hi") => {
  gemini = () => fromGemini({ ...nothing, ...answer });
  return (await understand(message, { earlier: before })).body.filters;
};

test("A follow-up keeps what it does not change", async () => {
  const kept = {
    is_about_food: true, is_follow_up: true, search: "karahi", category: "any",
    area: "Fort Road", people: 4, budget: 3000,
  };
  assert.deepEqual(await ask({ people: 6 }), { ...kept, people: 6 });
  assert.deepEqual(await ask({ area: "Gulberg" }), { ...kept, area: "Gulberg" });
  assert.deepEqual(await ask({ search: "biryani" }), { ...kept, search: "biryani" });
  // A new category replaces the dish
  assert.deepEqual(await ask({ category: "coffee_shop" }), {
    ...kept, search: "", category: "coffee_shop",
  });
  // "And for 6?" alone does not sound like food to every AI
  assert.equal((await ask({ people: 6, is_about_food: false })).is_about_food, true);
  assert.equal((await ask({ is_about_food: false })).is_about_food, false);
  // "500 each" is for the 4 people of the question before
  assert.equal(
    (await ask({ budget: 500, budget_is_per_person: true }, earlier, "500 each?")).budget,
    2000,
  );
});

test("A new question forgets the one before", async () => {
  assert.deepEqual(await ask({ is_follow_up: false, area: "Gulberg" }), {
    is_about_food: true, is_follow_up: false, search: "", category: "any",
    area: "Gulberg", people: 0, budget: 0,
  });
  // The AI never sees the old values, so it cannot copy them
  assert.doesNotMatch(calls[0].body.contents[0].parts[0].text, /karahi|3000/);
});

test("Without an earlier question, a follow-up is just a question", async () => {
  assert.equal((await ask({ people: 6 }, null)).people, 6);
  const cleaned = await ask({ people: 6 }, { ...good, search: "", category: "hack" });
  assert.equal(cleaned.category, "any");
});

test("Emails and phone numbers never reach the AI, budgets do", async () => {
  await understand(
    "I am at a.khan@example.com, 0300 1234567, +92 300-1234567, 042 35761234. " +
      "Budget 30000 or 1,500 for 12 people",
  );
  const sent = calls[0].body.contents[0].parts[0].text;
  assert.doesNotMatch(sent, /khan|1234567|35761234/);
  assert.match(sent, /30000 or 1,500 for 12 people/);
});

test("Reply uses the results", async () => {
  gemini = () => fromGemini({ reply: "Lahori Dera has a meal for Rs. 2,060." });
  const { status, body } = await reply([{ name: "Lahori Dera", total: 2060 }]);
  assert.equal(status, 200);
  assert.equal(body.reply, "Lahori Dera has a meal for Rs. 2,060.");
  assert.match(calls[0].body.contents[0].parts[0].text, /Lahori Dera/);
});

test("An invented price is never shown", async () => {
  gemini = () => fromGemini({ reply: "It costs Rs. 1,999." });
  groq = () => fromGroq({ reply: "It costs Rs. 2,060." });
  const results = [{ total: 2060 }];
  assert.equal((await reply(results)).body.ai, "groq");
  groq = () => fromGroq({ reply: "It costs Rs. 5." });
  assert.equal((await reply(results)).status, 503);
});

test("Wrong requests cost no AI call", async () => {
  const wrong = [
    "not json",
    "null",
    { step: "understand" },
    { step: "understand", message: "   " },
    { step: "understand", message: "x".repeat(301) },
    { step: "other", message: "hi" },
    { step: "reply", message: "hi" },
    { step: "reply", message: "hi", results: ["x".repeat(6000)] },
  ];
  for (const body of wrong) assert.equal((await send(body)).status, 400);
  assert.equal((await send(null, "GET")).status, 405);
  assert.equal(calls.length, 0);
});

test("A browser may call it", async () => {
  const response = await chat.fetch(
    new Request("http://x/chat", { method: "OPTIONS" }),
  );
  assert.equal(response.status, 200);
  assert.equal(response.headers.get("Access-Control-Allow-Origin"), "*");
});
