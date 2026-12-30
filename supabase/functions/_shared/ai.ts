// Asks Gemini and Groq. The chatbot and the menu scanner both use this file.
// It runs on Supabase, so the AI keys are never in the app.

/** All AI models of SmartBite. Change a model only here. */
export const MODELS = {
  // The Lite model is made for quick, small jobs. gemini-3.6-flash was often
  // too busy (error 503) or needed more than 8 seconds.
  chat: { gemini: "gemini-3.5-flash-lite", groq: "openai/gpt-oss-20b" },
  // Both of these can read photos. The Groq one is a preview, so Groq can
  // remove it at short notice. Then only Gemini is left until we change it.
  menu: { groq: "qwen/qwen3.8-27b", gemini: "gemini-3.5-flash-lite" },
};

// deno-lint-ignore no-explicit-any
export type Json = Record<string, any>;

export type Question<T> = {
  instructions: string;
  input: string;
  photo?: { mimeType: string; base64: string };
  schemaName: string;
  schema: Json; // the exact shape of the answer
  read: (json: Json) => T; // checks the answer, and throws when it is wrong
};

/** One AI to ask, and how. */
export type AiChoice = {
  ai: "gemini" | "groq";
  model: string;
  timeoutMs: number;
  maxTokens: number; // the longest answer
  thinking: string; // less thinking is faster. The words differ for each model
  onNoAnswer?: () => void; // called when the AI is too busy, slow or not there
};

/** Asks the AIs in this order until one gives a good answer. Null if none does. */
export async function askAi<T>(
  question: Question<T>,
  choices: AiChoice[],
): Promise<{ value: T; ai: string } | null> {
  for (const choice of choices) {
    try {
      const ask = choice.ai === "gemini" ? askGemini : askGroq;
      const text = await ask(question, choice).catch((error) => {
        choice.onNoAnswer?.();
        throw error;
      });
      return { value: question.read(JSON.parse(text)), ai: choice.ai };
    } catch (error) {
      // Only the reason, never what the user sent
      console.error(`${choice.ai} failed: ${error instanceof Error ? error.message : error}`);
    }
  }
  return null;
}

async function askGemini(question: Question<unknown>, choice: AiChoice): Promise<string> {
  const { photo } = question;
  const json = await post(
    `https://generativelanguage.googleapis.com/v1beta/models/${choice.model}:generateContent`,
    { "x-goog-api-key": secret("GEMINI_API_KEY") },
    {
      systemInstruction: { parts: [{ text: question.instructions }] },
      contents: [{
        role: "user",
        parts: [
          ...(photo ? [{ inlineData: { mimeType: photo.mimeType, data: photo.base64 } }] : []),
          { text: question.input },
        ],
      }],
      generationConfig: {
        responseMimeType: "application/json",
        responseJsonSchema: question.schema,
        maxOutputTokens: choice.maxTokens,
        thinkingConfig: { thinkingLevel: choice.thinking },
      },
    },
    choice.timeoutMs,
  );
  // deno-lint-ignore no-explicit-any
  const parts: any[] = json.candidates?.[0]?.content?.parts ?? [];
  return parts.filter((part) => !part.thought).map((part) => part.text ?? "")
    .join("");
}

async function askGroq(question: Question<unknown>, choice: AiChoice): Promise<string> {
  const { photo } = question;
  const json = await post(
    "https://api.groq.com/openai/v1/chat/completions",
    { Authorization: `Bearer ${secret("GROQ_API_KEY")}` },
    {
      model: choice.model,
      messages: [
        { role: "system", content: question.instructions },
        {
          role: "user",
          content: photo
            ? [
              { type: "text", text: question.input },
              {
                type: "image_url",
                image_url: { url: `data:${photo.mimeType};base64,${photo.base64}` },
              },
            ]
            : question.input,
        },
      ],
      reasoning_effort: choice.thinking,
      max_completion_tokens: choice.maxTokens,
      response_format: {
        type: "json_schema",
        json_schema: {
          name: question.schemaName,
          strict: true,
          schema: question.schema,
        },
      },
    },
    choice.timeoutMs,
  );
  return json.choices?.[0]?.message?.content ?? "";
}

async function post(
  url: string,
  headers: Json,
  body: Json,
  timeoutMs: number,
): Promise<Json> {
  const response = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json", ...headers },
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(timeoutMs),
  });
  if (!response.ok) {
    await response.body?.cancel();
    throw new Error(`status ${response.status}`);
  }
  return await response.json();
}

/** Reads a value that is saved on Supabase and never in the app. */
export function secret(name: string): string {
  // deno-lint-ignore no-explicit-any
  const value = (globalThis as any).Deno.env.get(name)?.trim();
  if (!value) throw new Error(`${name} is missing`);
  return value;
}

/** Emails and phone numbers never go to an AI. */
export function hideContacts(text: string): string {
  return text
    .replace(/[^\s@]+@[^\s@]+\.[^\s@]+/g, "[hidden]")
    .replace(/(?:(?:\+|\b00)92|\b92|\b0)[\s-]?\d(?:[\s-]?\d){8,9}\b/g, "[hidden]");
}
