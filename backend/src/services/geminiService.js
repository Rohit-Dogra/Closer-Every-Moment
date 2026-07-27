import axios from 'axios';
import { logger } from '../config/logger.js';

const GEMINI_BASE = 'https://generativelanguage.googleapis.com/v1beta';

function geminiKey() {
  return process.env.GEMINI_API_KEY || '';
}

function anthropicKey() {
  return process.env.GWA_ANTHROPIC_API_KEY || process.env.ANTHROPIC_API_KEY || '';
}

function anthropicModel() {
  return process.env.GWA_ANTHROPIC_MODEL || process.env.ANTHROPIC_MODEL || 'claude-haiku-4-5';
}

async function generateWithAnthropic(prompt) {
  const k = anthropicKey();
  if (!k) return null;
  const { data } = await axios.post(
    'https://api.anthropic.com/v1/messages',
    {
      model: anthropicModel(),
      max_tokens: 1024,
      messages: [{ role: 'user', content: prompt }],
    },
    {
      timeout: 60000,
      headers: {
        'x-api-key': k,
        'anthropic-version': '2023-06-01',
        'content-type': 'application/json',
      },
    }
  );
  const text = data?.content?.map((c) => c.text).join('') || '';
  return text.trim();
}

async function generateWithGemini(prompt, model = 'gemini-1.5-flash') {
  const k = geminiKey();
  if (!k) return null;
  const url = `${GEMINI_BASE}/models/${model}:generateContent?key=${k}`;
  const { data } = await axios.post(
    url,
    {
      contents: [{ parts: [{ text: prompt }] }],
      generationConfig: { temperature: 0.7, maxOutputTokens: 1024 },
    },
    { timeout: 45000 }
  );
  return (data?.candidates?.[0]?.content?.parts?.map((p) => p.text).join('') || '').trim();
}

async function generateText(prompt, model = 'gemini-1.5-flash') {
  try {
    const anthropic = await generateWithAnthropic(prompt);
    if (anthropic) return anthropic;
  } catch (e) {
    logger.warn('Anthropic AI failed', { message: e.message });
  }
  try {
    const gemini = await generateWithGemini(prompt, model);
    if (gemini) return gemini;
  } catch (e) {
    logger.warn('Gemini AI failed', { message: e.message });
  }
  logger.warn('No AI key configured – stub response');
  return '[AI] Add GWA_ANTHROPIC_API_KEY or GEMINI_API_KEY in backend/.env. Prompt: ' + prompt.slice(0, 100) + '…';
}

export async function moodAnalysis(moodLabel, optionalNote) {
  const prompt = `You are a compassionate relationship coach. The user mood is "${moodLabel}". ${
    optionalNote ? `They wrote: "${optionalNote}".` : ''
  } Give a short empathy paragraph + 3 gentle actions for their partner.`;
  return generateText(prompt);
}

export async function shayariOrSorry(mode, context) {
  const prompt =
    mode === 'sorry'
      ? `Write a sincere, warm sorry message for a romantic partner. Context: ${context || 'small misunderstanding'}. Under 120 words.`
      : `Write a short romantic shayari (Urdu/Hindi poetic style, with English translation line) to make a partner smile. Context: ${context || 'missing them'}.`;
  return generateText(prompt);
}

export async function relationshipTips(topic) {
  return generateText(
    `Give 5 practical relationship tips for couples about: ${topic || 'communication and trust'}. Bullet list.`
  );
}

export async function coupleBudgetSummary(expenseLines, budget, savingsGoal) {
  const prompt = `Weekly couple budget advisor. Shared monthly budget: ${budget}. Savings goal: ${JSON.stringify(
    savingsGoal || {}
  )}. Recent expenses (JSON): ${JSON.stringify(expenseLines)}. Output: (1) spending warnings if any (2) savings recommendations (3) one encouraging line.`;
  return generateText(prompt);
}

export async function tripItinerary({ city, dates, budget, placesSnippet, weatherSnippet }) {
  const prompt = `Create a romantic 3–5 day couple itinerary for ${city}, dates ${dates}, approximate budget ${budget}. 
Incorporate these place ideas: ${placesSnippet}. Weather hint: ${weatherSnippet}.
Format: markdown with times, meals, and one restful block per day.`;
  return generateText(prompt, 'gemini-1.5-flash');
}

export async function movieMatchScore({ mood, timeOfDay, prefsA, prefsB, candidates }) {
  const prompt = `Pick best movies for a couple tonight. Mood: ${mood}. Time: ${timeOfDay}. Partner A likes: ${prefsA}. Partner B likes: ${prefsB}. Candidates (title+year): ${candidates}. Return top 3 with a 0-100 match score each and one line why.`;
  return generateText(prompt);
}
