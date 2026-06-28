import axios from 'axios';
import { logger } from '../config/logger.js';

const BASE = 'https://generativelanguage.googleapis.com/v1beta';

function key() {
  return process.env.GEMINI_API_KEY || '';
}

async function generateText(prompt, model = 'gemini-1.5-flash') {
  const k = key();
  if (!k) {
    logger.warn('GEMINI_API_KEY missing – returning stub response');
    return '[Gemini] Configure GEMINI_API_KEY for live AI. Prompt preview: ' + prompt.slice(0, 80) + '…';
  }
  const url = `${BASE}/models/${model}:generateContent?key=${k}`;
  const { data } = await axios.post(
    url,
    {
      contents: [{ parts: [{ text: prompt }] }],
      generationConfig: { temperature: 0.7, maxOutputTokens: 1024 },
    },
    { timeout: 45000 }
  );
  const text =
    data?.candidates?.[0]?.content?.parts?.map((p) => p.text).join('') || '';
  return text.trim();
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
