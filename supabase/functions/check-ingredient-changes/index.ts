import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { adminKey } from "../_shared/keys.ts";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const OFF_USER_AGENT = "NutriLens/1.5 (https://github.com/Erdem32-h/NutriLens)";

interface SnapshotRow {
  user_id: string;
  barcode: string;
  taken_at: string;
  ingredients_text: string | null;
  sugars: number | null;
  salt: number | null;
  saturated_fat: number | null;
  additives_tags: string[];
  allergens_tags: string[];
}

interface ChangeItem {
  type: string;
  detail?: string;
  old_value?: number;
  new_value?: number;
}

function cleanTag(raw: string): string {
  const t = raw.trim().toLowerCase();
  const i = t.indexOf(":");
  return (i >= 0 ? t.slice(i + 1) : t).replaceAll("-", " ").trim();
}

function meaningfulIncrease(
  oldVal: number | null,
  newVal: number | null,
  minDelta: number,
): boolean {
  if (oldVal == null || newVal == null) return false;
  const delta = newVal - oldVal;
  if (delta < minDelta) return false;
  if (oldVal <= 0) return true;
  return newVal >= oldVal * 1.2;
}

function detectChanges(
  snap: SnapshotRow,
  offProduct: Record<string, unknown>,
): ChangeItem[] {
  const changes: ChangeItem[] = [];
  const nutriments = (offProduct.nutriments ?? {}) as Record<string, unknown>;
  const num = (k: string): number | null => {
    const v = nutriments[k];
    return typeof v === "number" && Number.isFinite(v) ? v : null;
  };

  const oldAllergens = new Set((snap.allergens_tags ?? []).map(cleanTag).filter(Boolean));
  const curAllergens = new Set(
    ((offProduct.allergens_tags as string[] | undefined) ?? [])
      .map(cleanTag)
      .filter(Boolean),
  );
  for (const a of curAllergens) {
    if (!oldAllergens.has(a)) {
      changes.push({ type: "new_allergen", detail: a });
    }
  }

  const curSugars = num("sugars_100g");
  if (meaningfulIncrease(snap.sugars, curSugars, 2.0)) {
    changes.push({
      type: "sugar_increased",
      old_value: snap.sugars!,
      new_value: curSugars!,
    });
  }
  const curSalt = num("salt_100g");
  if (meaningfulIncrease(snap.salt, curSalt, 0.2)) {
    changes.push({
      type: "salt_increased",
      old_value: snap.salt!,
      new_value: curSalt!,
    });
  }
  const curSatFat = num("saturated-fat_100g");
  if (meaningfulIncrease(snap.saturated_fat, curSatFat, 1.0)) {
    changes.push({
      type: "sat_fat_increased",
      old_value: snap.saturated_fat!,
      new_value: curSatFat!,
    });
  }

  const oldAdd = new Set((snap.additives_tags ?? []).map(cleanTag).filter(Boolean));
  const curAdd = new Set(
    ((offProduct.additives_tags as string[] | undefined) ?? [])
      .map(cleanTag)
      .filter(Boolean),
  );
  for (const code of curAdd) {
    if (!oldAdd.has(code)) {
      changes.push({ type: "new_additive", detail: code.toUpperCase() });
    }
  }

  return changes;
}

/// Weekly worker (service-role / pg_cron triggered) that compares saved
/// `product_snapshots` against Open Food Facts.
///
/// Verification rule: single-source OFF diffs are recorded with
/// `verification_status = 'unverified'` (in-app "may have changed" notice only,
/// never a blind push notification).
Deno.serve(async (req: Request) => {
  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), {
      status: 405,
      headers: { "Content-Type": "application/json" },
    });
  }

  const serviceKey = adminKey();
  if (!serviceKey) {
    return new Response(JSON.stringify({ error: "Admin key not configured" }), {
      status: 503,
      headers: { "Content-Type": "application/json" },
    });
  }

  const auth = req.headers.get("Authorization") ?? "";
  if (auth !== `Bearer ${serviceKey}`) {
    return new Response(JSON.stringify({ error: "Unauthorized" }), {
      status: 401,
      headers: { "Content-Type": "application/json" },
    });
  }

  const admin = createClient(SUPABASE_URL, serviceKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data: snapshots, error } = await admin
    .from("product_snapshots")
    .select("*")
    .limit(100);
  if (error) {
    return new Response(JSON.stringify({ error: error.message }), {
      status: 500,
      headers: { "Content-Type": "application/json" },
    });
  }

  const rows = (snapshots ?? []) as SnapshotRow[];
  const byBarcode = new Map<string, SnapshotRow[]>();
  for (const r of rows) {
    const list = byBarcode.get(r.barcode) ?? [];
    list.push(r);
    byBarcode.set(r.barcode, list);
  }

  let checked = 0;
  let alertsCreated = 0;

  for (const [barcode, group] of byBarcode.entries()) {
    checked++;
    try {
      const resp = await fetch(
        `https://world.openfoodfacts.org/api/v2/product/${encodeURIComponent(barcode)}.json?fields=nutriments,additives_tags,allergens_tags,ingredients_text`,
        { headers: { "User-Agent": OFF_USER_AGENT } },
      );
      if (!resp.ok) continue;
      const body = await resp.json();
      if (body?.status !== 1 || !body?.product) continue;

      for (const snap of group) {
        const changes = detectChanges(snap, body.product);
        if (changes.length === 0) continue;
        const { error: insertErr } = await admin
          .from("ingredient_change_alerts")
          .insert({
            user_id: snap.user_id,
            barcode,
            changes,
            source: "Open Food Facts",
            verification_status: "unverified",
          });
        if (!insertErr) alertsCreated++;
      }
    } catch {
      // Skip transient OFF errors for this barcode.
    }
  }

  return new Response(
    JSON.stringify({ checked_barcodes: checked, alerts_created: alertsCreated }),
    { status: 200, headers: { "Content-Type": "application/json" } },
  );
});
