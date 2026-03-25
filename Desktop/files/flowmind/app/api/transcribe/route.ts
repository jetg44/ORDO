import { NextRequest, NextResponse } from "next/server";
import OpenAI from "openai";

// ═══════════════════════════════════════════════════
// Audio Transcription API Route
// ═══════════════════════════════════════════════════
// Uses OpenAI Whisper API for accurate multi-language
// transcription. Supports Italian, English, German.
// Returns transcript + detected language.

const openai = new OpenAI({ apiKey: process.env.OPENAI_API_KEY });

export async function POST(request: NextRequest) {
  try {
    const formData = await request.formData();
    const audioFile = formData.get("audio") as File | null;
    const language = formData.get("language") as string | null; // Optional: "it", "en", "de"

    if (!audioFile) {
      return NextResponse.json({ error: "No audio file provided" }, { status: 400 });
    }

    // Validate file size (max 25MB for Whisper)
    if (audioFile.size > 25 * 1024 * 1024) {
      return NextResponse.json({ error: "File too large (max 25MB)" }, { status: 400 });
    }

    // Validate file type
    const validTypes = [
      "audio/webm", "audio/mp4", "audio/mpeg", "audio/mp3",
      "audio/wav", "audio/ogg", "audio/flac", "audio/m4a"
    ];
    if (!validTypes.some(t => audioFile.type.includes(t.split("/")[1]))) {
      return NextResponse.json({ error: "Invalid audio format" }, { status: 400 });
    }

    // ─── Transcribe with Whisper ───
    const transcription = await openai.audio.transcriptions.create({
      file: audioFile,
      model: "whisper-1",
      language: language || undefined, // Auto-detect if not specified
      response_format: "verbose_json",
      temperature: 0.2, // Lower = more deterministic
    });

    // ─── Optional: AI-powered task extraction ───
    // If the transcript sounds like a task request, we can use GPT
    // to extract structured data (type, content, project hint)
    let aiSuggestion = null;
    if (transcription.text && transcription.text.length > 5) {
      try {
        const completion = await openai.chat.completions.create({
          model: "gpt-4o-mini",
          temperature: 0.3,
          max_tokens: 300,
          messages: [
            {
              role: "system",
              content: `You are a task extraction assistant for a productivity app. 
Analyze the voice note and determine:
1. "type": Is this a "task" (something to do), "idea" (creative thought/suggestion), or "note" (information to remember)?
2. "content": Clean, concise version of what was said (fix grammar, remove filler words)
3. "energy": If it's a task, classify as "deep" (focused work), "quick" (< 15 min), or "low" (can do while tired). null for non-tasks.
4. "project_hint": Any project/context mentioned (or null)

Respond ONLY with valid JSON. The user speaks Italian, English, and German. Always respond with content in the same language as the input.`,
            },
            {
              role: "user",
              content: transcription.text,
            },
          ],
        });

        const raw = completion.choices[0]?.message?.content?.trim();
        if (raw) {
          aiSuggestion = JSON.parse(raw);
        }
      } catch (err) {
        console.warn("AI suggestion extraction failed:", err);
        // Non-critical, continue without suggestion
      }
    }

    return NextResponse.json({
      text: transcription.text,
      language: (transcription as any).language || "unknown",
      duration: (transcription as any).duration || 0,
      segments: (transcription as any).segments?.map((s: any) => ({
        text: s.text,
        start: s.start,
        end: s.end,
      })) || [],
      ai_suggestion: aiSuggestion,
    });

  } catch (err: any) {
    console.error("Transcription error:", err);

    if (err?.status === 401) {
      return NextResponse.json({ error: "Invalid OpenAI API key" }, { status: 401 });
    }

    return NextResponse.json(
      { error: "Transcription failed", details: err.message },
      { status: 500 }
    );
  }
}
