import express from "express";
import dotenv from "dotenv";

dotenv.config();

const app = express();

app.disable("x-powered-by");
app.set("trust proxy", 1);

// ================= استعمال کی حد =================
// گنتی سرور کی میموری میں رہتی ہے، سرور دوبارہ چلنے پر صفر ہو جاتی ہے
const LIMITS = {
  chat: { perMinute: 15, perDay: 200, totalPerDay: 1000 },
  image: { perMinute: 4, perDay: 30, totalPerDay: 100 }
};

const DAY = 24 * 60 * 60 * 1000;
let counts = new Map();
let currentDay = 0;

function limit(type) {
  const max = LIMITS[type];

  return (req, res, next) => {
    const now = Date.now();
    const day = Math.floor(now / DAY);

    if (day !== currentDay) {
      currentDay = day;
      counts = new Map();
    }

    const ip = req.headers["cf-connecting-ip"] || req.ip;
    const rules = [
      [`${type}:m:${ip}:${Math.floor(now / 60000)}`, max.perMinute],
      [`${type}:d:${ip}`, max.perDay],
      [`${type}:total`, max.totalPerDay]
    ];

    if (rules.some(([key, allowed]) => (counts.get(key) || 0) >= allowed)) {
      return res.status(429).json({
        success: false,
        error: "استعمال کی حد پوری ہو گئی ہے، کچھ دیر بعد کوشش کریں۔ (Usage limit reached, please try later.)"
      });
    }

    rules.forEach(([key]) => counts.set(key, (counts.get(key) || 0) + 1));
    next();
  };
}

// حد کی جانچ بڑی درخواست پڑھنے سے پہلے ہو
app.use("/api/chat", limit("chat"));
app.use("/api/generate-image", limit("image"));

// صارف کو سرور کی اندرونی تفصیل نہ دکھائیں (اصل غلطی Render کے log میں رہتی ہے)
const SAFE_ERROR =
  "سرور میں مسئلہ ہے، کچھ دیر بعد دوبارہ کوشش کریں۔ (Server error, please try again later.)";

app.use(express.json({ limit: "25mb" }));

const CHAT_MODEL =
  process.env.GEMINI_MODEL || "gemini-3.5-flash-lite";

const IMAGE_MODEL =
  process.env.GEMINI_IMAGE_MODEL || "gemini-3.1-flash-image";

// اگر Gemini تصویر کی لمٹ ختم ہو تو کچھ دیر اسے دوبارہ نہ آزمائیں
let geminiImageBlockedUntil = 0;

const API_KEY = process.env.GEMINI_API_KEY;

// GEMINI REQUEST
async function geminiRequest(model, body) {
  if (!API_KEY) {
    throw new Error("GEMINI_API_KEY is missing in Render");
  }

  const url =
    `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`;

  const response = await fetch(url, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "x-goog-api-key": API_KEY
    },
    body: JSON.stringify(body)
  });

  const data = await response.json();

  if (!response.ok) {
    console.error("Gemini API Error:", data);
    throw new Error(
      data.error?.message || `Gemini API Error ${response.status}`
    );
  }

  return data;
}


// FREE IMAGE FALLBACK (Pollinations - no API key)
async function freeImage(prompt) {
  let englishPrompt = prompt;

  // اردو/عربی رسم الخط ہو تو پہلے انگریزی میں ترجمہ کریں
  if (/[؀-ۿ]/.test(prompt)) {
    try {
      const t = await geminiRequest(CHAT_MODEL, {
        contents: [{
          role: "user",
          parts: [{
            text:
              "Translate this image description into English. Reply with only the English text:\n" +
              prompt
          }]
        }]
      });
      const text = t.candidates?.[0]?.content?.parts
        ?.filter(p => p.text)
        .map(p => p.text)
        .join(" ")
        .trim();
      if (text) englishPrompt = text;
    } catch (e) {
      console.error("Prompt translation failed:", e.message);
    }
  }

  const seed = Math.floor(Math.random() * 100000);
  const url =
    "https://image.pollinations.ai/prompt/" +
    encodeURIComponent(englishPrompt) +
    `?width=1024&height=1024&nologo=true&seed=${seed}`;

  const response = await fetch(url, {
    signal: AbortSignal.timeout(120000)
  });

  const type = response.headers.get("content-type") || "";

  if (!response.ok || !type.startsWith("image/")) {
    throw new Error(`Free image service error ${response.status}`);
  }

  const buffer = Buffer.from(await response.arrayBuffer());

  return {
    base64: buffer.toString("base64"),
    mimeType: type.split(";")[0]
  };
}

// HOME
app.get("/", (req, res) => {
  res.json({
    success: true,
    message: "Gemini Personal Assistant Server is running!"
  });
});

// ہندی، بنگالی اور دیگر ہندوستانی رسم الخط (دنڈا ۔ کے علاوہ)
const INDIC = /[\u0900-\u0963\u0966-\u0DFF]/;

// CHAT + IMAGE UNDERSTANDING
app.post("/api/chat", async (req, res) => {
  try {
    const {
      message,
      history,
      imageBase64,
      mimeType
    } = req.body;

    if (!message || !message.trim()) {
      return res.status(400).json({
        success: false,
        error: "Message is required"
      });
    }

    const contents = [];

    if (Array.isArray(history)) {
      history.slice(-20).forEach(item => {
        const text = item.content || item.text;

        if (
          typeof text === "string" &&
          text.trim() &&
          ["user", "assistant", "model"].includes(item.role)
        ) {
          contents.push({
            role:
              item.role === "assistant" ? "model" : item.role,
            parts: [{ text }]
          });
        }
      });
    }

    const parts = [{ text: message }];

    if (imageBase64) {
      const cleanBase64 = imageBase64.replace(
        /^data:image\/[a-zA-Z0-9.+-]+;base64,/,
        ""
      );

      parts.push({
        inlineData: {
          mimeType: mimeType || "image/jpeg",
          data: cleanBase64
        }
      });
    }

    contents.push({
      role: "user",
      parts
    });

    const askGemini = async () => {
      const result = await geminiRequest(CHAT_MODEL, {
        systemInstruction: {
          parts: [{
            text:
              "You are a helpful personal assistant. Reply in the same language as the user. Support Urdu and English. If the user writes in Roman Urdu, reply in Urdu script. " +
              "When replying in Urdu, use only the Urdu (Perso-Arabic) script, plus Latin letters for English technical terms and code. Never mix in Devanagari, Bengali or other Indic characters inside words."
          }]
        },
        contents
      });

      return result.candidates?.[0]?.content?.parts
        ?.filter(p => p.text)
        .map(p => p.text)
        .join("\n") || "No response from Gemini";
    };

    let reply = await askGemini();

    // اردو جواب میں ہندی/بنگالی حروف آ جائیں تو دو بار تک دوبارہ بنوائیں
    const userUsedIndic = INDIC.test(message);
    for (let i = 0; i < 2 && !userUsedIndic && INDIC.test(reply) && /[\u0600-\u06FF]/.test(reply); i++) {
      try {
        reply = await askGemini();
      } catch (e) {
        console.error("Retry failed:", e.message);
        break;
      }
    }

    res.json({
      success: true,
      reply
    });

  } catch (error) {
    console.error("Chat Error:", error.message);

    res.status(500).json({
      success: false,
      error: SAFE_ERROR
    });
  }
});

// AI IMAGE GENERATION (Gemini پہلے، ناکام ہو تو مفت سروس)
app.post("/api/generate-image", async (req, res) => {
  const { prompt } = req.body || {};

  if (!prompt || typeof prompt !== "string" || !prompt.trim()) {
    return res.status(400).json({
      success: false,
      error: "Image prompt is required"
    });
  }

  let geminiError = null;

  if (Date.now() >= geminiImageBlockedUntil) {
    try {
      console.log("Gemini image generation started");

      const result = await geminiRequest(IMAGE_MODEL, {
        contents: [{
          role: "user",
          parts: [{
            text: "Generate a high-quality image based on this description: " +
              prompt.trim()
          }]
        }],
        generationConfig: {
          responseModalities: ["TEXT", "IMAGE"]
        }
      });

      const outputParts =
        result.candidates?.[0]?.content?.parts || [];

      const imagePart = outputParts.find(
        part => part.inlineData?.data || part.inline_data?.data
      );

      if (!imagePart) {
        throw new Error("Gemini did not return an image.");
      }

      const imageData =
        imagePart.inlineData || imagePart.inline_data;

      console.log("Image generated successfully (Gemini)");

      return res.json({
        success: true,
        provider: "gemini",
        imageBase64: imageData.data,
        mimeType: imageData.mimeType || imageData.mime_type || "image/png"
      });
    } catch (error) {
      geminiError = error.message;
      console.error("Gemini image failed:", geminiError);

      // کوٹہ ختم ہو تو 30 منٹ تک Gemini چھوڑ کر سیدھا مفت سروس
      if (/quota|limit|RESOURCE_EXHAUSTED|429/i.test(geminiError)) {
        geminiImageBlockedUntil = Date.now() + 30 * 60 * 1000;
      }
    }
  } else {
    geminiError = "Gemini image quota exhausted (skipped)";
  }

  try {
    const free = await freeImage(prompt.trim());
    console.log("Image generated successfully (free fallback)");

    return res.json({
      success: true,
      provider: "pollinations",
      imageBase64: free.base64,
      mimeType: free.mimeType
    });
  } catch (error) {
    console.error("Free image failed:", error.message);

    return res.status(500).json({
      success: false,
      error: SAFE_ERROR
    });
  }
});

// UNKNOWN ROUTES
app.use((req, res) => {
  res.status(404).json({
    success: false,
    error: "Route not found"
  });
});

// ERROR HANDLER
app.use((error, req, res, next) => {
  console.error("Server Error:", error.message);

  res.status(error.status || 500).json({
    success: false,
    error: SAFE_ERROR
  });
});

// START SERVER
const PORT = process.env.PORT || 3000;

app.listen(PORT, "0.0.0.0", () => {
  console.log(`Gemini server running on port ${PORT}`);
});
