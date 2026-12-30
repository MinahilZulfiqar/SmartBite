// Tries one menu photo with the real function on Supabase. It saves a real
// draft, but publishes nothing. Run it in a terminal from the project folder:
//
//   node --env-file=.env supabase/tests/scan_menu_try.mjs
//
// It asks for your admin login. The password is not shown or saved.
import { readFile } from "node:fs/promises";
import { createInterface } from "node:readline/promises";

const { SUPABASE_URL: url, SUPABASE_PUBLISHABLE_KEY: apikey } = process.env;
let token = apikey;

async function call(path, body, headers = {}) {
  const isFile = body instanceof Uint8Array;
  const response = await fetch(url + path, {
    method: body ? "POST" : "GET",
    headers: {
      apikey, Authorization: `Bearer ${token}`,
      ...(isFile ? {} : { "Content-Type": "application/json" }), ...headers,
    },
    body: isFile || !body ? body : JSON.stringify(body),
    signal: AbortSignal.timeout(120_000),
  });
  const json = await response.json();
  if (!response.ok) {
    console.log(`${path.split("?")[0]} failed, status ${response.status}:`, json);
    process.exit(1);
  }
  return json;
}

/** Reads a line without showing it on the screen. */
function askSecret(question) {
  process.stdout.write(question);
  return new Promise((resolve) => {
    let typed = "";
    const input = process.stdin;
    input.setRawMode(true);
    input.setEncoding("utf8");
    input.resume();
    input.on("data", function read(chunk) {
      for (const letter of chunk) {
        if (letter === "\u0003") process.exit(1); // Ctrl+C
        if (letter === "\r" || letter === "\n") {
          input.off("data", read);
          input.setRawMode(false);
          input.pause();
          console.log();
          return resolve(typed);
        }
        if (letter === "\b" || letter === "\u007f") typed = typed.slice(0, -1);
        else if (letter >= " ") typed += letter;
      }
    });
  });
}

async function askLine(question) {
  const lines = createInterface({ input: process.stdin, output: process.stdout });
  const line = await lines.question(question);
  lines.close();
  return line.trim();
}

const path = (await askLine("Path of the menu photo (you can drag it here): "))
  .replace(/^& /, "").replace(/^['"]|['"]$/g, "");
const photo = await readFile(path);
const isPng = photo[0] === 0x89;
if (!isPng && photo[0] !== 0xff) {
  console.log("Please use a JPEG or PNG photo.");
  process.exit(1);
}

const email = await askLine("Admin email: ");
const password = await askSecret("Password (hidden): ");
token = (await call("/auth/v1/token?grant_type=password", { email, password })).access_token;

const restaurants = await call("/rest/v1/restaurants?select=id,name&order=name");
restaurants.forEach((one, index) => console.log(`${index + 1}. ${one.name}`));
let restaurant;
while (!restaurant) {
  const choice = await askLine("Number or name of the restaurant: ");
  restaurant = restaurants[Number(choice) - 1] ??
    restaurants.find((one) => one.name.toLowerCase() === choice.toLowerCase());
  if (!restaurant) console.log("Not found. Type a number from the list, such as 1.");
}

const imagePath = `${restaurant.id}/menu-${Date.now()}.${isPng ? "png" : "jpg"}`;
await call(`/storage/v1/object/menu-scans/${imagePath}`, photo, {
  "Content-Type": isPng ? "image/png" : "image/jpeg",
});
console.log("Photo saved. Reading the menu...");
const start = Date.now();
const result = await call("/functions/v1/scan-menu", {
  restaurant_id: restaurant.id, image_path: imagePath, raw_text: "",
});
console.log(`${result.ai} answered in ${((Date.now() - start) / 1000).toFixed(1)} seconds`);
console.table(result.dishes);

const [draft] = await call(
  `/rest/v1/ocr_extractions?select=status,draft_items&id=eq.${result.id}`,
);
console.log(`Draft in the database: ${draft.status}, ${draft.draft_items.length} dishes`);
