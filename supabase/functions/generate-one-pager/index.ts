// Gera o "Pre-Appointment One-Pager" sob demanda, usando IA.
import { corsHeaders, json } from "../_shared/cors.ts";
import { getLlm } from "../_shared/llm.ts";
import {
  adminClient,
  gestationalWeek,
  PregnancyRow,
  summarizeMetrics,
  userClient,
} from "../_shared/pregnancy.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  try {
    const supa = userClient(req);
    const { data: userData } = await supa.auth.getUser();
    const user = userData.user;
    if (!user) return json({ error: "Não autenticado" }, 401);

    const body = await req.json().catch(() => ({}));
    const appointmentId: string | null = body?.appointment_id ?? null;

    // Gravidez ativa (RLS garante que é do usuário).
    const { data: pregnancy } = await supa
      .from("pregnancy")
      .select("id, baby_name, dum, dpp")
      .limit(1)
      .single<PregnancyRow>();
    if (!pregnancy) return json({ error: "Gravidez não configurada" }, 400);

    const week = gestationalWeek(pregnancy);

    const { data: metrics = [] } = await supa
      .from("body_metrics")
      .select("date, type, value")
      .gte(
        "date",
        new Date(Date.now() - 14 * 86400000).toISOString().slice(0, 10),
      );

    const { data: symptoms = [] } = await supa
      .from("symptoms")
      .select("date, description, intensity")
      .order("date", { ascending: false })
      .limit(10);

    let questions: string[] = [];
    if (appointmentId) {
      const { data: appt } = await supa
        .from("appointments")
        .select("questions")
        .eq("id", appointmentId)
        .single();
      questions = appt?.questions ?? [];
    }

    const prompt = `Você é um copiloto de gravidez. Gere um resumo de UMA página
(markdown, em português do Brasil) para a gestante levar à consulta médica.
Seja objetivo, organizado em seções curtas e fácil de ler pelo obstetra.

Dados:
- Bebê: ${pregnancy.baby_name}
- Semana gestacional: ${week}
- Tendências do corpo (últimos 7 vs 7 dias anteriores):
${summarizeMetrics(metrics)}
- Sintomas recentes: ${
      symptoms.map((s: { description: string; intensity?: number }) =>
        `${s.description}${s.intensity ? ` (intensidade ${s.intensity}/5)` : ""}`
      ).join("; ") || "nenhum registrado"
    }
- Perguntas para o médico: ${questions.join("; ") || "nenhuma"}

Estruture com: Resumo da semana, Sinais do corpo, Sintomas a comentar,
Perguntas para o obstetra. Não invente diagnósticos.`;

    const contentMd = await getLlm().generateText(prompt);

    // Insere com service role (a tabela só tem policy de leitura por membro).
    const admin = adminClient();
    const { data: saved, error } = await admin
      .from("one_pagers")
      .insert({
        pregnancy_id: pregnancy.id,
        appointment_id: appointmentId,
        content_md: contentMd,
      })
      .select()
      .single();
    if (error) throw error;

    return json(saved);
  } catch (e) {
    return json({ error: String(e) }, 500);
  }
});
