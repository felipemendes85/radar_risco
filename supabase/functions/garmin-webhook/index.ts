// Recebe os "push" da Garmin Health API e grava em body_metrics.
//
// ⚠️ O formato exato do payload depende do(s) summary(s) que você assina no
// Garmin Developer Portal. Abaixo tratamos os campos mais comuns; ajuste os
// caminhos conforme a documentação aprovada para sua conta.
import { corsHeaders, json } from "../_shared/cors.ts";
import { adminClient } from "../_shared/pregnancy.ts";

// deno-lint-ignore no-explicit-any
type Summary = Record<string, any>;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  try {
    const admin = adminClient();
    const payload = await req.json();

    // mapeia garmin_user_id -> nosso user_id
    const cache = new Map<string, string>();
    async function resolveUser(garminUserId: string): Promise<string | null> {
      if (cache.has(garminUserId)) return cache.get(garminUserId)!;
      const { data } = await admin
        .from("garmin_tokens")
        .select("user_id")
        .eq("garmin_user_id", garminUserId)
        .maybeSingle();
      if (data?.user_id) cache.set(garminUserId, data.user_id);
      return data?.user_id ?? null;
    }

    const rows: Record<string, unknown>[] = [];
    function push(userId: string, date: string, type: string, value: unknown) {
      if (value == null) return;
      rows.push({
        user_id: userId,
        date,
        type,
        value: Number(value),
        source: "garmin",
      });
    }

    // Garmin envia arrays nomeados por tipo de summary.
    for (const [summaryType, items] of Object.entries(payload)) {
      if (!Array.isArray(items)) continue;
      for (const it of items as Summary[]) {
        const garminUserId = it.userId ?? it.userAccessToken;
        const userId = garminUserId ? await resolveUser(garminUserId) : null;
        if (!userId) continue;
        const date = (it.calendarDate ??
          new Date((it.startTimeInSeconds ?? 0) * 1000).toISOString().slice(0, 10));

        switch (summaryType) {
          case "dailies":
            push(userId, date, "steps", it.steps);
            push(userId, date, "resting_hr", it.restingHeartRateInBeatsPerMinute);
            push(userId, date, "stress", it.averageStressLevel);
            push(userId, date, "body_battery", it.bodyBatteryChargedValue);
            break;
          case "sleeps":
            push(userId, date, "sleep",
              it.durationInSeconds ? it.durationInSeconds / 3600 : null);
            break;
          case "hrv":
            push(userId, date, "hrv", it.lastNightAvg ?? it.weeklyAvg);
            break;
          case "bodyComps":
            push(userId, date, "weight",
              it.weightInGrams ? it.weightInGrams / 1000 : null);
            break;
        }
      }
    }

    if (rows.length) {
      await admin.from("body_metrics").upsert(rows, {
        onConflict: "user_id,date,type,source",
      });
    }
    return json({ ok: true, ingested: rows.length });
  } catch (e) {
    return json({ error: String(e) }, 500);
  }
});
