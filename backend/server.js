
import express from "express";
import cors from "cors";
import OpenAI from "openai";

const app = express();

app.use(cors());
app.use(express.json({ limit: "20mb" }));

const openai = new OpenAI({
  apiKey: process.env.OPENAI_API_KEY,
});

app.get("/", (req, res) => {
  res.send("Personal Assistant Backend is running!");
});

// CHAT + IMAGE UNDERSTANDING
async function chatHandler(req, res) {
  try {
    const { message, history, imageBase64, mimeType } = req.body;

    if (!message || !message.trim()) {
      return res.status(400).json({
        error: "Message is required"
      });
    }

    const messages = [
      {
        role: "system",
        content:
          "You are a helpful personal assistant. Reply in the same language as the user. Support Urdu and English."
      }
    ];

    if (Array.isArray(history)) {
      history.slice(-20).forEach(item => {
        if (
          ["user", "assistant"].includes(item.role) &&
          typeof item.content === "string"
        ) {
          messages.push({
            role: item.role,
            content: item.content
          });
        }
      });
    }

    let userContent = message;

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

      userContent = [
        {
          type: "text",
          text: message
        },
        {
          type: "image_url",
          image_url: {
            url: `data:${type};base64,${cleanBase64}`
          }
        }
      ];
    }

    messages.push({
      role: "user",
      content: userContent
    });

    const response = await openai.chat.completions.create({
      model: "gpt-4o-mini",
      messages
    });

    res.json({
      reply: response.choices[0].message.content
    });

  } catch (error) {
    console.error("Chat Error:", error.message);

    res.status(500).json({
      error: "AI service is temporarily unavailable"
    });
  }
}

app.post("/chat", chatHandler);
app.post("/api/chat", chatHandler);

// AI IMAGE GENERATION
async function generateImageHandler(req, res) {
  try {
    const { prompt } = req.body;

    if (!prompt || !prompt.trim()) {
      return res.status(400).json({
        error: "Image prompt is required"
      });
    }

    const result = await openai.images.generate({
      model: "gpt-image-2.6-flare",
      prompt: prompt.trim(),
      size: "1024x1024",
      n: 1
    });

    const imageBase64 = result.data[0].b64_json;

    if (!imageBase64) {
      throw new Error("Image was not returned");
    }

    res.json({
      success: true,
      imageBase64,
      mimeType: "image/png"
    });

  } catch (error) {
    console.error("Image Generation Error:", error.message);

    res.status(500).json({
      error: "Image generation failed. Please try again."
    });
  }
}

app.post("/generate-image", generateImageHandler);
app.post("/api/generate-image", generateImageHandler);

const PORT = process.env.PORT || 3000;

app.listen(PORT, "0.0.0.0", () => {
  console.log(`Server running on port ${PORT}`);
});
