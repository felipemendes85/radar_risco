// "Sunday 8am Brief": chamada de hora em hora pelo pg_cron.
// Para cada gravidez cujo horário local seja domingo 08h, gera o resumo da
// semana (IA) e dispara push aos dispositivos dos membros.
//
// Também aceita POST { pregnancy_id, force: true } para testar manualmente.
import { corsHeaders, json } from "../_shared/cors.ts";
import { getLlm } from "../_shared/llm.ts";
import {
  adminClient,
  gestationalWeek,
  PregnancyRow,
  summarizeMetrics,
} from "../_shared/pregnancy.ts";

/// Hora e dia da semana locais para um timezone IANA.
function localParts(tz: string, now = new Date()) {
  const fmt = new Intl.DateTimeFormat("en-US", {
    timeZone: tz,
    weekday: "short",
    hour: "numeric",
    hour12: false,
  });
  const parts = Object.fromEntries(
    fmt.formatToParts(now).map((p) => [p.type, p.value]),
  );
  return { weekday: parts.weekday, hour: Number(parts.hour) };
}

async function babyTextForWeek(
  admin: ReturnType<typeof adminClient>,
  week: number,
  babyName: string,
): Promise<string> {
  const { data: cached } = await admin
    .from("weekly_baby_facts")
    .select("text")
    .eq("week", week)
    .maybeSingle();
  if (cached?.text) return cached.text;

  const prompt =
    `Escreva um parágrafo carinhoso (português do Brasil, 4-6 frases) sobre o
desenvolvimento do bebê na semana ${week} de gestação, no estilo "Baby this week":
compare o tamanho com uma fruta/objeto e cite um marco de desenvolvimento real
da semana. Refira-se ao bebê como ${babyName}.`;
  const text = await getLlm().generateText(prompt);
  await admin.from("weekly_baby_facts").upsert({ week, text });
  return text;
}

async function generateForPregnancy(
  admin: ReturnType<typeof adminClient>,
  pregnancy: PregnancyRow,
  sundayDate: string,
) {
  // já existe brief para este domingo?
  const { data: exists } = await admin
    .from("briefs")
    .select("id")
    .eq("pregnancy_id", pregnancy.id)
    .eq("sunday_date", sundayDate)
    .maybeSingle();
  if (exists) return;

  const week = gestationalWeek(pregnancy);

  // membros e suas métricas
  const { data: members = [] } = await admin
    .from("pregnancy_members")
    .select("user_id")
    .eq("pregnancy_id", pregnancy.id);
  const userIds = members.map((m: { user_id: string }) => m.user_id);

  const { data: metrics = [] } = await admin
    .from("body_metrics")
    .select("date, type, value")
    .in("user_id", userIds.length ? userIds : ["00000000-0000-0000-0000-000000000000"])
    .gte("date", new Date(Date.now() - 14 * 86400000).toISOString().slice(0, 10));

  const babyText = await babyTextForWeek(admin, week, pregnancy.baby_name);
  const bodyPrompt =
    `Resuma em 3-4 frases (português do Brasil) as tendências do corpo da gestante
comparando os últimos 7 dias com os 7 anteriores. Tom acolhedor, sem diagnóstico.
Dados:\n${summarizeMetrics(metrics)}`;
  const bodyText = await getLlm().generateText(bodyPrompt);

  const fullMd =
    `## ${pregnancy.baby_name} esta semana (semana ${week})\n\n${babyText}\n\n` +
    `## Seu corpo — últimos 7 vs 7 anteriores\n\n${bodyText}\n`;

  await admin.from("briefs").insert({
    pregnancy_id: pregnancy.id,
    week,
    sunday_date: sundayDate,
    baby_text: babyText,
    body_text: bodyText,
    full_md: fullMd,
  });

  // push para os dispositivos dos membros
  const { data: tokens = [] } = await admin
    .from("device_tokens")
    .select("fcm_token")
    .in("user_id", userIds.length ? userIds : ["00000000-0000-0000-0000-000000000000"]);
  if (tokens.length) {
    await fetch(`${Deno.env.get("SUPABASE_URL")}/functions/v1/send-push`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")}`,
      },
      body: JSON.stringify({
        tokens: tokens.map((t: { fcm_token: string }) => t.fcm_token),
        title: "☀️ Resumo de domingo",
        body: `${pregnancy.baby_name} está na semana ${week}. Toque para ver.`,
      }),
    }).catch(() => {});
  }
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  try {
    const admin = adminClient();
    const body = await req.json().catch(() => ({}));
    const now = new Date();
    const sundayDate = now.toISOString().slice(0, 10);

    // Modo teste: força uma gravidez específica.
    if (body?.pregnancy_id && body?.force) {
      const { data: p } = await admin
        .from("pregnancy")
        .select("id, baby_name, dum, dpp")
        .eq("id", body.pregnancy_id)
        .single<PregnancyRow>();
      if (p) await generateForPregnancy(admin, p, sundayDate);
      return json({ ok: true, mode: "force" });
    }

    // Modo cron: domingo 08h local de cada gravidez.
    const { data: pregnancies = [] } = await admin
      .from("pregnancy")
      .select("id, baby_name, dum, dpp, created_by");
    let generated = 0;
    for (const p of pregnancies) {
      const { data: prof } = await admin
        .from("profiles")
        .select("timezone")
        .eq("id", (p as { created_by: string }).created_by)
        .maybeSingle();
      const tz = prof?.timezone ?? "America/Sao_Paulo";
      const { weekday, hour } = localParts(tz, now);
      if (weekday === "Sun" && hour === 8) {
        await generateForPregnancy(admin, p as PregnancyRow, sundayDate);
        generated++;
      }
    }
    return json({ ok: true, generated });
  } catch (e) {
    return json({ error: String(e) }, 500);
  }
});
