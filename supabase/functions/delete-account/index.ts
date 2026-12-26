import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { createDeletionHandler } from "./handler.ts";
import { exchangeCode, revokeToken } from "../_shared/apple-signin.ts";
import { adminKey } from "../_shared/keys.ts";

const admin = createClient(
  Deno.env.get("SUPABASE_URL")!,
  adminKey()!,
  { auth: { persistSession: false, autoRefreshToken: false } },
);

Deno.serve(createDeletionHandler({
  async receiptCompleted(userId, hash) {
    const { data, error } = await admin.from("account_deletion_receipts")
      .select("completed_at").eq("user_id", userId).eq("request_hash", hash)
      .gt("expires_at", new Date().toISOString()).maybeSingle();
    if (error) throw error;
    return data?.completed_at != null;
  },
  async beginReceipt(userId, hash) {
    const { error } = await admin.rpc("begin_account_deletion_receipt", {
      p_user_id: userId,
      p_request_hash: hash,
    });
    if (error) throw error;
  },
  async getUser(token) {
    const { data, error } = await admin.auth.getUser(token);
    if (error) return null;
    return data.user?.id ?? null;
  },
  async listPhotos(userId) {
    const { data, error } = await admin.rpc("list_account_meal_photos", {
      p_user_id: userId,
    });
    if (error) throw error;
    return (data as { name: string }[]).map((row) => row.name);
  },
  async removePhotos(paths) {
    const { error } = await admin.storage.from("meal-photos").remove(paths);
    if (error) throw error;
  },
  async prepareDeletion(userId) {
    const { error } = await admin.rpc("prepare_account_deletion", {
      p_user_id: userId,
    });
    if (error) throw error;
  },
  async deleteUser(userId) {
    const { error } = await admin.auth.admin.deleteUser(userId);
    if (error) throw error;
  },
  async appleToken(userId, code) {
    const { data, error } = await admin.auth.admin.getUserById(userId);
    if (error) throw error;
    const appleId = data.user?.identities
      ?.find((i) => i.provider === "apple")?.identity_data?.sub;
    return appleId ? await exchangeCode(code, appleId) : null;
  },
  revokeApple: revokeToken,
}));
