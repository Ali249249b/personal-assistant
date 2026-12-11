
import express from "express";
import cors from "cors";

const app = express();

app.use(cors());
app.use(express.json({ limit: "25mb" }));

const GEMINI_API_KEY = process.env.GEMINI_API_KEY;

const CHAT_MODEL = "gemini-3.8-flash";
const IMAGE_MODEL = "gemini-3.1-flash-image";

app.get("/", (req, res) => {
  res.json({
    success: true,
    message: "Gemini Personal Assistant Backend is running!"
  });
});

// GEMINI API REQUEST HELPER
async function geminiRequest(url, body) {
  if (!GEMINI_API_KEY) {
    throw new Error("GEMINI_API_KEY is missing in Render environment");
  }

  const response = await fetch(url, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "x-goog-api-key": GEMINI_API_KEY
    },
    body: JSON.stringify(body)
  });

  const data = await response.json();

  if (!response.ok) {
    throw new Error(
      data.error?.message || `Gemini API error: ${response.status}`
    );
  }

  return data;
}

// CHAT + IMAGE UNDERSTANDING
async function chatHandler(req, res) {
  try {
    const { message, history, imageBase64, mimeType } = req.body;

    if (!message || !message.trim()) {
      return res.status(400).json({
        success: false,
        error: "Message is required"
      });
    }

    const contents = [];

    if (Array.isArray(history)) {
      history.slice(-20).forEach(item => {
        if (
          ["user", "assistant", "model"].includes(item.role) &&
          typeof item.content === "string"
        ) {
          contents.push({
            role: item.role === "assistant" ? "model" : item.role,
            parts: [{ text: item.content }]
          });
        }
      });
    }

    const parts = [{ text: message }];

    if (imageBase64) {
      const allowedTypes = [
        "image/jpeg",
        "image/png",
        "image/webp",
        "image/gif"
      ];

      const type = allowedTypes.includes(mimeType)
        ? mimeType
        : "image/jpeg";

      const cleanBase64 = imageBase64.replace(
        /^data:image\/[a-zA-Z0-9.+-]+;base64,/,
        ""
      );

      parts.push({
        inline_data: {
          mime_type: type,
          data: cleanBase64
        }
      });
    }

    contents.push({
      role: "user",
      parts
    });

    const result = await geminiRequest(
      `https://generativelanguage.googleapis.com/v1beta/models/${CHAT_MODEL}:generateContent`,
      {
        systemInstruction: {
          parts: [{
            text: "You are a helpful personal assistant. Reply in the same language as the user. Support Urdu and English."
          }]
        },
        contents
      }
    );

    const reply = result.candidates?.[0]?.content?.parts
      ?.filter(part => part.text)
      .map(part => part.text)
      .join("\n");

    if (!reply) {
      throw new Error("Gemini returned an empty response");
    }

    res.json({
      success: true,
      reply
    });

  } catch (error) {
    console.error("Gemini Chat Error:", error.message);

    res.status(500).json({
      success: false,
      error: error.message
    });
  }
}

app.post("/chat", chatHandler);
app.post("/api/chat", chatHandler);

// GEMINI IMAGE GENERATION
async function generateImageHandler(req, res) {
  try {
    const { prompt } = req.body;

    if (!prompt || typeof prompt !== "string" || !prompt.trim()) {
      return res.status(400).json({
        success: false,
        error: "Image prompt is required"
      });
    }

    console.log("Gemini image generation started");

    const result = await geminiRequest(
      "https://generativelanguage.googleapis.com/v1beta/interactions",
      {
        model: IMAGE_MODEL,
        input: prompt.trim()
      }
    );

    let imageBase64 = result.output_image?.data;
    let imageMimeType = result.output_image?.mime_type || "image/png";

    if (!imageBase64 && Array.isArray(result.steps)) {
      for (const step of result.steps) {
        if (step.type === "model_output" && Array.isArray(step.content)) {
          const imagePart = step.content.find(
            item => item.type === "image" && item.data
          );

          if (imagePart) {
            imageBase64 = imagePart.data;
            imageMimeType = imagePart.mime_type || "image/png";
            break;
          }
        }
      }
    }

    if (!imageBase64) {
      throw new Error("Gemini did not return an image");
    }

    console.log("Gemini image generated successfully");

    res.json({
      success: true,
      imageBase64,
      mimeType: imageMimeType
    });

  } catch (error) {
    console.error("Gemini Image Error:", error.message);

    res.status(500).json({
      success: false,
      error: error.message
    });
  }
}

app.post("/generate-image", generateImageHandler);
app.post("/api/generate-image", generateImageHandler);

// UNKNOWN ROUTES
app.use((req, res) => {
  res.status(404).json({
    success: false,
    error: `Route not found: ${req.method} ${req.originalUrl}`
  });
});

// SERVER ERROR HANDLER
app.use((error, req, res, next) => {
  console.error("Server Error:", error.message);

  res.status(500).json({
    success: false,
    error: error.message || "Server error"
  });
});

const PORT = process.env.PORT || 3000;

app.listen(PORT, "0.0.0.0", () => {
  console.log(`Gemini server running on port ${PORT}`);
});
