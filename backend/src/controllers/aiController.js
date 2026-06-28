import * as geminiService from '../services/geminiService.js';
import * as hfService from '../services/huggingfaceService.js';

export async function mood(req, res, next) {
  try {
    const { label, note, voice_text } = req.body;
    const textBlob = note || voice_text || '';
    const [analysis, emotion, sentiment] = await Promise.all([
      geminiService.moodAnalysis(label, textBlob),
      hfService.classifyEmotion(textBlob || label || 'neutral'),
      hfService.sentiment(textBlob || label || 'ok'),
    ]);
    res.json({
      success: true,
      gemini_analysis: analysis,
      huggingface_emotion: emotion,
      huggingface_sentiment: sentiment,
    });
  } catch (e) {
    next(e);
  }
}

export async function shayari(req, res, next) {
  try {
    const text = await geminiService.shayariOrSorry('shayari', req.body.context);
    res.json({ success: true, text });
  } catch (e) {
    next(e);
  }
}

export async function sorry(req, res, next) {
  try {
    const text = await geminiService.shayariOrSorry('sorry', req.body.context);
    res.json({ success: true, text });
  } catch (e) {
    next(e);
  }
}

export async function tips(req, res, next) {
  try {
    const text = await geminiService.relationshipTips(req.body.topic);
    res.json({ success: true, text });
  } catch (e) {
    next(e);
  }
}
