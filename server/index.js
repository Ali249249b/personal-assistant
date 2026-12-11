
import express from "express";
import cors from "cors";
import dotenv from "dotenv";

dotenv.config();

const app = express();

app.use(cors());
app.use(express.json({ limit: "25mb" }));

const CHAT_MODEL =
  process.env.GEMINI_MODEL || "gemini-3.5-flash-lite";

const IMAGE_MODEL = "gemini-3.1-flash-image";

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

// HOME
app.get("/", (req, res) => {
  res.json({
    success: true,
    message: "Gemini Personal Assistant Server is running!"
  });
});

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

    const result = await geminiRequest(CHAT_MODEL, {
      systemInstruction: {
        parts: [{
          text:
            "You are a helpful personal assistant. Reply in the same language as the user. Support Urdu and English. If the user writes in Roman Urdu, reply in Urdu script."
        }]
      },
      contents
    });

    const reply =
      result.candidates?.[0]?.content?.parts
        ?.filter(p => p.text)
        .map(p => p.text)
        .join("\n") || "No response from Gemini";

    res.json({
      success: true,
      reply
    });

  } catch (error) {
    console.error("Chat Error:", error.message);

    res.status(500).json({
      success: false,
      error: error.message
    });
  }
});

// AI IMAGE GENERATION
app.post("/api/generate-image", async (req, res) => {
  try {
    const { prompt } = req.body;

    if (!prompt || typeof prompt !== "string" || !prompt.trim()) {
      return res.status(400).json({
        success: false,
        error: "Image prompt is required"
      });
    }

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
      console.error("Gemini response:", JSON.stringify(result));

      throw new Error(
        "Gemini did not return an image. Check model access or API limits."
      );
    }

    const imageData =
      imagePart.inlineData || imagePart.inline_data;

    console.log("Image generated successfully");

    res.json({
      success: true,
      imageBase64: imageData.data,
      mimeType: imageData.mimeType || imageData.mime_type || "image/png"
    });

  } catch (error) {
    console.error("Image Generation Error:", error.message);

    res.status(500).json({
      success: false,
      error: error.message
    });
  }
});

// UNKNOWN ROUTES
app.use((req, res) => {
  res.status(404).json({
    success: false,
    error: "Route not found: " + req.originalUrl
  });
});

// ERROR HANDLER
app.use((error, req, res, next) => {
  console.error("Server Error:", error.message);

  res.status(500).json({
    success: false,
    error: error.message || "Server error"
  });
});

// START SERVER
const PORT = process.env.PORT || 3000;

app.listen(PORT, "0.0.0.0", () => {
  console.log(`Gemini server running on port ${PORT}`);
});
