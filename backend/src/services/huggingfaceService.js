import axios from 'axios';
import { logger } from '../config/logger.js';

const HF = 'https://api-inference.huggingface.co/models';

function token() {
  return process.env.HUGGINGFACE_API_TOKEN || '';
}

async function infer(model, inputs) {
  const t = token();
  if (!t) {
    logger.warn('HUGGINGFACE_API_TOKEN missing – stub emotion/sentiment');
    return { label: 'neutral', score: 0.5, stub: true };
  }
  const { data } = await axios.post(`${HF}/${model}`, inputs, {
    headers: { Authorization: `Bearer ${t}` },
    timeout: 60000,
  });
  return data;
}

/** Emotion / sentiment classification on short text */
export async function classifyEmotion(text) {
  try {
    const out = await infer('j-hartmann/emotion-english-distilroberta-base', { inputs: text });
    if (Array.isArray(out) && out[0]?.label) return out[0];
    if (out?.label) return out;
    return { label: 'unknown', score: 0 };
  } catch (e) {
    logger.warn('HF emotion error', { message: e.message });
    return { label: 'neutral', score: 0.5, error: e.message };
  }
}

export async function sentiment(text) {
  try {
    const out = await infer('cardiffnlp/twitter-roberta-base-sentiment-latest', { inputs: text });
    if (Array.isArray(out) && out[0]) {
      const top = out[0].reduce?.((a, b) => (a.score > b.score ? a : b)) || out[0][0];
      return top || { label: 'neutral', score: 0.5 };
    }
    return { label: 'neutral', score: 0.5 };
  } catch (e) {
    logger.warn('HF sentiment error', { message: e.message });
    return { label: 'neutral', score: 0.5, error: e.message };
  }
}
