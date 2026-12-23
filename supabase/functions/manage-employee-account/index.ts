import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const allowedRoles = new Set(["karyawan", "supervisor", "hrd", "direktur"]);

function respond(status: number, body: Record<string, unknown>) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return respond(405, { error: "Metode tidak diizinkan." });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    return respond(500, { error: "Konfigurasi Supabase Function belum lengkap." });
  }

  const authorization = request.headers.get("Authorization");
  const accessToken = authorization?.match(/^Bearer\s+(.+)$/i)?.[1];
  if (!accessToken) {
    return respond(401, { error: "Sesi login diperlukan." });
  }

  const authClient = createClient(supabaseUrl, anonKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const { data: authData, error: authError } = await authClient.auth.getUser(
    accessToken,
  );
  if (authError || !authData.user) {
    return respond(401, { error: "Sesi login tidak valid." });
  }

  const adminClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });

  try {
    const { data: caller, error: callerError } = await adminClient
      .from("tbl_pengguna")
      .select("id_pengguna,role,status,status_persetujuan")
      .eq("auth_id", authData.user.id)
      .maybeSingle();

    if (callerError) throw callerError;
    if (
      caller?.role !== "super_admin" ||
      caller.status !== "aktif" ||
      caller.status_persetujuan !== "approved"
    ) {
      return respond(403, {
        error: "Aksi ini hanya dapat dilakukan superadmin.",
      });
    }

    let payloadValue: unknown;
    try {
      payloadValue = await request.json();
    } catch {
      return respond(400, { error: "Format permintaan tidak valid." });
    }
    if (
      payloadValue === null ||
      typeof payloadValue !== "object" ||
      Array.isArray(payloadValue)
    ) {
      return respond(400, { error: "Format permintaan tidak valid." });
    }
    const payload = payloadValue as Record<string, unknown>;

    const employeeId = payload.employee_id;
    if (
      typeof employeeId !== "number" ||
      !Number.isSafeInteger(employeeId) ||
      employeeId <= 0
    ) {
      return respond(400, { error: "ID karyawan tidak valid." });
    }

    const { data: employee, error: employeeError } = await adminClient
      .from("tbl_karyawan")
      .select("id_karyawan,id_pengguna")
      .eq("id_karyawan", employeeId)
      .maybeSingle();

    if (employeeError) throw employeeError;
    if (!employee) {
      return respond(404, { error: "Data karyawan tidak ditemukan." });
    }
    if (employee.id_pengguna === caller.id_pengguna) {
      return respond(403, {
        error: "Akun sendiri tidak dapat diubah dari menu ini.",
      });
    }

    const { data: target, error: targetError } = await adminClient
      .from("tbl_pengguna")
      .select("id_pengguna,auth_id,role")
      .eq("id_pengguna", employee.id_pengguna)
      .maybeSingle();

    if (targetError) throw targetError;
    if (!target || !target.auth_id) {
      return respond(409, {
        error: "Akun karyawan belum terhubung ke Supabase Auth.",
      });
    }
    if (target.role === "super_admin") {
      return respond(403, {
        error: "Role superadmin tidak dapat diubah dari menu ini.",
      });
    }

    if (payload.action === "change_role") {
      if (typeof payload.role !== "string" || !allowedRoles.has(payload.role)) {
        return respond(400, { error: "Role yang dipilih tidak diizinkan." });
      }

      const { data: updated, error: updateError } = await adminClient
        .from("tbl_pengguna")
        .update({
          role: payload.role,
          updated_at: new Date().toISOString(),
        })
        .eq("id_pengguna", target.id_pengguna)
        .select("id_pengguna")
        .maybeSingle();

      if (updateError) throw updateError;
      if (!updated) {
        return respond(404, { error: "Role karyawan tidak berhasil diperbarui." });
      }
      return respond(200, { success: true });
    }

    if (payload.action === "change_password") {
      if (typeof payload.password !== "string" || payload.password.length < 8) {
        return respond(400, { error: "Password minimal 8 karakter." });
      }

      const { error: passwordError } = await adminClient.auth.admin
        .updateUserById(target.auth_id, { password: payload.password });
      if (passwordError) throw passwordError;
      return respond(200, { success: true });
    }

    return respond(400, { error: "Aksi pengelolaan akun tidak valid." });
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    return respond(500, { error: `Gagal mengelola akun karyawan: ${message}` });
  }
});
