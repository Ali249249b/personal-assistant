import express from "express";
import cors from "cors";
import dotenv from "dotenv";

dotenv.config();

const app = express();

app.use(cors());
app.use(express.json());

const MODEL = process.env.GEMINI_MODEL || "gemini-3.5-flash-lite";

app.get("/", (req, res) => {
  res.send("Personal Assistant AI Server is running!");
});

app.post("/api/chat", async (req, res) => {
  try {
    const message = (req.body?.message || "").trim();
    const history = Array.isArray(req.body?.history) ? req.body.history : [];

    if (!message) {
      return res.status(400).json({
        error: "Message is required"
      });
    }

    if (!process.env.GEMINI_API_KEY) {
      console.error("GEMINI_API_KEY is missing");
      return res.status(500).json({
        error: "AI server error"
      });
    }

    // پچھلی گفتگو (آخری 20 پیغامات) کو Gemini کی شکل میں بدلیں
    const pastContents = history
      .slice(-20)
      .filter((m) => m && typeof m.text === "string" && m.text.trim())
      .map((m) => ({
        role: m.role === "model" ? "model" : "user",
        parts: [{ text: m.text }]
      }));

    const contents = [
      ...pastContents,
      { role: "user", parts: [{ text: message }] }
    ];

    const url = `https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent`;

    const response = await fetch(url, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "x-goog-api-key": process.env.GEMINI_API_KEY
      },
      body: JSON.stringify({
        systemInstruction: {
          parts: [
            {
              text: "You are a helpful personal assistant. Reply in the same language the user writes in (Urdu or English). If the user writes in Roman Urdu, reply in Urdu script."
            }
          ]
        },
        contents
      })
    });

    const data = await response.json();

    if (!response.ok) {
      console.error("Gemini error:", JSON.stringify(data));
      return res.status(500).json({
        error: "AI server error"
      });
    }

    const reply =
      data.candidates?.[0]?.content?.parts
        ?.map((p) => p.text || "")
        .join("") || "No response";

    res.json({ reply });
  } catch (error) {
    console.error(error.message);
    res.status(500).json({
      error: "AI server error"
    });
  }
});

const PORT = process.env.PORT || 3000;

app.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
});
