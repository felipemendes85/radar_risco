// Helpers reutilizados pelas funções de IA (brief e one-pager).
import {
  createClient,
  SupabaseClient,
} from "https://esm.sh/@supabase/supabase-js@2";

const FULL_TERM_DAYS = 280;

export interface PregnancyRow {
  id: string;
  baby_name: string;
  dum: string | null;
  dpp: string | null;
}

/// Cliente com o JWT do usuário (respeita RLS).
export function userClient(req: Request): SupabaseClient {
  return createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_ANON_KEY")!,
    {
      global: {
        headers: { Authorization: req.headers.get("Authorization") ?? "" },
      },
    },
  );
}

/// Cliente admin (service role) para escritas que ignoram RLS.
export function adminClient(): SupabaseClient {
  return createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
}

function dateOnly(d: Date): Date {
  return new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate()));
}

/// Semana gestacional a partir da DUM (ou derivada da DPP).
export function gestationalWeek(p: PregnancyRow, now = new Date()): number {
  const lmp = p.dum
    ? new Date(p.dum)
    : new Date(new Date(p.dpp!).getTime() - FULL_TERM_DAYS * 86400000);
  const days = Math.floor(
    (dateOnly(now).getTime() - dateOnly(lmp).getTime()) / 86400000,
  );
  return Math.min(42, Math.max(0, Math.floor(days / 7) + 1));
}

interface Metric {
  date: string;
  type: string;
  value: number;
}

/// Texto resumindo "últimos 7 vs 7 anteriores" para alimentar o prompt.
export function summarizeMetrics(metrics: Metric[], now = new Date()): string {
  const last7Start = new Date(now.getTime() - 7 * 86400000);
  const prior7Start = new Date(now.getTime() - 14 * 86400000);
  const types = [...new Set(metrics.map((m) => m.type))];
  const lines: string[] = [];

  for (const type of types) {
    const ofType = metrics.filter((m) => m.type === type);
    const avg = (xs: Metric[]) =>
      xs.length
        ? xs.reduce((a, b) => a + b.value, 0) / xs.length
        : null;
    const last = avg(ofType.filter((m) => new Date(m.date) >= last7Start));
    const prior = avg(
      ofType.filter(
        (m) =>
          new Date(m.date) >= prior7Start && new Date(m.date) < last7Start,
      ),
    );
    if (last == null && prior == null) continue;
    const delta = last != null && prior ? ((last - prior) / prior) * 100 : null;
    lines.push(
      `- ${type}: últimos 7 = ${last?.toFixed(1) ?? "—"}, ` +
        `7 anteriores = ${prior?.toFixed(1) ?? "—"}` +
        (delta != null ? ` (${delta >= 0 ? "+" : ""}${delta.toFixed(0)}%)` : ""),
    );
  }
  return lines.length ? lines.join("\n") : "Sem dados de wearable registrados.";
}
