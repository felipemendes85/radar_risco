// Camada de LLM trocável. Padrão: Gemini 2.5 Flash-Lite (barato).
// Para trocar de provedor, basta implementar `LlmProvider` e ajustar `getLlm()`.

export interface LlmProvider {
  generateText(prompt: string): Promise<string>;
}

class GeminiProvider implements LlmProvider {
  constructor(
    private apiKey: string,
    private model = Deno.env.get("GEMINI_MODEL") ?? "gemini-2.5-flash-lite",
  ) {}

  async generateText(prompt: string): Promise<string> {
    const url =
      `https://generativelanguage.googleapis.com/v1beta/models/${this.model}:generateContent?key=${this.apiKey}`;
    const res = await fetch(url, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        contents: [{ parts: [{ text: prompt }] }],
        generationConfig: { temperature: 0.7, maxOutputTokens: 1024 },
      }),
    });
    if (!res.ok) {
      throw new Error(`Gemini error ${res.status}: ${await res.text()}`);
    }
    const data = await res.json();
    const text = data?.candidates?.[0]?.content?.parts?.[0]?.text;
    if (!text) throw new Error("Gemini: resposta vazia");
    return text as string;
  }
}

/// Retorna o provedor configurado. Hoje: Gemini. Amanhã: trocar aqui.
export function getLlm(): LlmProvider {
  const provider = Deno.env.get("LLM_PROVIDER") ?? "gemini";
  switch (provider) {
    case "gemini": {
      const key = Deno.env.get("GEMINI_API_KEY");
      if (!key) throw new Error("GEMINI_API_KEY não configurada");
      return new GeminiProvider(key);
    }
    default:
      throw new Error(`Provedor LLM desconhecido: ${provider}`);
  }
}
