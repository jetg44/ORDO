import { useState, useRef, useCallback, useEffect } from "react";
import type { TranscriptionResult } from "../lib/types";

// ═══════════════════════════════════════════════════
// useAudioRecorder Hook
// ═══════════════════════════════════════════════════
// Records audio from the microphone using MediaRecorder API.
// Sends to /api/transcribe for Whisper transcription.
// Returns waveform data for visualization.

interface AudioRecorderState {
  isRecording: boolean;
  isPaused: boolean;
  isTranscribing: boolean;
  duration: number;
  waveform: number[];
  transcript: string | null;
  aiSuggestion: any | null;
  error: string | null;
}

interface UseAudioRecorderReturn extends AudioRecorderState {
  startRecording: () => Promise<void>;
  stopRecording: (language?: string) => Promise<void>;
  pauseRecording: () => void;
  resumeRecording: () => void;
  resetRecording: () => void;
}

export function useAudioRecorder(): UseAudioRecorderReturn {
  const [state, setState] = useState<AudioRecorderState>({
    isRecording: false,
    isPaused: false,
    isTranscribing: false,
    duration: 0,
    waveform: new Array(32).fill(0),
    transcript: null,
    aiSuggestion: null,
    error: null,
  });

  const mediaRecorderRef = useRef<MediaRecorder | null>(null);
  const chunksRef = useRef<Blob[]>([]);
  const analyserRef = useRef<AnalyserNode | null>(null);
  const streamRef = useRef<MediaStream | null>(null);
  const timerRef = useRef<NodeJS.Timeout | null>(null);
  const animFrameRef = useRef<number | null>(null);

  // ─── Cleanup on unmount ───
  useEffect(() => {
    return () => {
      if (timerRef.current) clearInterval(timerRef.current);
      if (animFrameRef.current) cancelAnimationFrame(animFrameRef.current);
      if (streamRef.current) streamRef.current.getTracks().forEach(t => t.stop());
    };
  }, []);

  // ─── Waveform Animation ───
  const updateWaveform = useCallback(() => {
    if (!analyserRef.current) return;
    const dataArray = new Uint8Array(analyserRef.current.frequencyBinCount);
    analyserRef.current.getByteFrequencyData(dataArray);

    // Sample 32 bars from the frequency data
    const bars = 32;
    const step = Math.floor(dataArray.length / bars);
    const waveform = Array.from({ length: bars }, (_, i) => {
      const val = dataArray[i * step] || 0;
      return val / 255; // Normalize to 0-1
    });

    setState(prev => ({ ...prev, waveform }));
    animFrameRef.current = requestAnimationFrame(updateWaveform);
  }, []);

  // ─── Start Recording ───
  const startRecording = useCallback(async () => {
    try {
      setState(prev => ({ ...prev, error: null, transcript: null, aiSuggestion: null }));

      const stream = await navigator.mediaDevices.getUserMedia({
        audio: {
          echoCancellation: true,
          noiseSuppression: true,
          sampleRate: 44100,
        },
      });
      streamRef.current = stream;

      // Set up analyser for waveform
      const audioCtx = new AudioContext();
      const source = audioCtx.createMediaStreamSource(stream);
      const analyser = audioCtx.createAnalyser();
      analyser.fftSize = 256;
      source.connect(analyser);
      analyserRef.current = analyser;

      // Choose best supported format
      const mimeType = MediaRecorder.isTypeSupported("audio/webm;codecs=opus")
        ? "audio/webm;codecs=opus"
        : MediaRecorder.isTypeSupported("audio/mp4")
          ? "audio/mp4"
          : "audio/webm";

      const recorder = new MediaRecorder(stream, { mimeType });
      mediaRecorderRef.current = recorder;
      chunksRef.current = [];

      recorder.ondataavailable = (e) => {
        if (e.data.size > 0) chunksRef.current.push(e.data);
      };

      recorder.start(); // Do not use timeslices (e.g. 100), it breaks iOS Safari

      // Timer
      timerRef.current = setInterval(() => {
        setState(prev => ({ ...prev, duration: prev.duration + 1 }));
      }, 1000);

      // Waveform animation
      updateWaveform();

      setState(prev => ({ ...prev, isRecording: true, isPaused: false, duration: 0 }));
    } catch (err: any) {
      console.error("Recording error:", err);
      setState(prev => ({
        ...prev,
        error: err.name === "NotAllowedError"
          ? "Microphone access denied. Check browser permissions."
          : "Failed to start recording: " + err.message,
      }));
    }
  }, [updateWaveform]);

  // ─── Stop Recording + Transcribe ───
  const stopRecording = useCallback(async (language?: string) => {
    if (timerRef.current) clearInterval(timerRef.current);
    if (animFrameRef.current) cancelAnimationFrame(animFrameRef.current);

    setState(prev => ({ ...prev, isRecording: false, isPaused: false, isTranscribing: true }));

    return new Promise<void>((resolve) => {
      const recorder = mediaRecorderRef.current;
      if (!recorder || recorder.state === "inactive") {
        setState(prev => ({ ...prev, isTranscribing: false, error: "No recording data" }));
        resolve();
        return;
      }

      recorder.onstop = async () => {
        // Stop microphone
        streamRef.current?.getTracks().forEach(t => t.stop());

        // Create audio blob
        const blob = new Blob(chunksRef.current, { type: recorder.mimeType });

        if (blob.size === 0) {
          setState(prev => ({ ...prev, isTranscribing: false, error: "Recording was empty" }));
          resolve();
          return;
        }

        // Send to transcription API
        try {
          const formData = new FormData();
          const ext = recorder.mimeType.includes("mp4") ? "mp4" : "webm";
          formData.append("audio", blob, `recording.${ext}`);

          if (language) {
            formData.append("language", language);
          }

          const res = await fetch("/api/transcribe", {
            method: "POST",
            body: formData,
          });

          if (!res.ok) {
            const err = await res.json();
            throw new Error(err.error || "Transcription failed");
          }

          const data = await res.json();

          setState(prev => ({
            ...prev,
            isTranscribing: false,
            transcript: data.text,
            aiSuggestion: data.ai_suggestion,
          }));
        } catch (err: any) {
          console.error("Transcription error:", err);
          setState(prev => ({
            ...prev,
            isTranscribing: false,
            error: "Transcription failed: " + err.message,
          }));
        }

        resolve();
      };

      recorder.stop();
    });
  }, []);

  // ─── Pause / Resume ───
  const pauseRecording = useCallback(() => {
    if (mediaRecorderRef.current?.state === "recording") {
      mediaRecorderRef.current.pause();
      if (timerRef.current) clearInterval(timerRef.current);
      if (animFrameRef.current) cancelAnimationFrame(animFrameRef.current);
      setState(prev => ({ ...prev, isPaused: true }));
    }
  }, []);

  const resumeRecording = useCallback(() => {
    if (mediaRecorderRef.current?.state === "paused") {
      mediaRecorderRef.current.resume();
      timerRef.current = setInterval(() => {
        setState(prev => ({ ...prev, duration: prev.duration + 1 }));
      }, 1000);
      updateWaveform();
      setState(prev => ({ ...prev, isPaused: false }));
    }
  }, [updateWaveform]);

  // ─── Reset ───
  const resetRecording = useCallback(() => {
    if (timerRef.current) clearInterval(timerRef.current);
    if (animFrameRef.current) cancelAnimationFrame(animFrameRef.current);
    if (streamRef.current) streamRef.current.getTracks().forEach(t => t.stop());
    setState({
      isRecording: false,
      isPaused: false,
      isTranscribing: false,
      duration: 0,
      waveform: new Array(32).fill(0),
      transcript: null,
      aiSuggestion: null,
      error: null,
    });
  }, []);

  return {
    ...state,
    startRecording,
    stopRecording,
    pauseRecording,
    resumeRecording,
    resetRecording,
  };
}
