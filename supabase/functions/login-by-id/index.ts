// Exchange a Parent/Student ID and password for a Supabase Auth session.
// IMPORTANT: School-fee status must never block student or parent authentication.
// Payment reminders and balances belong in the dashboards, not in this login function.
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return Response.json({ error: "Method not allowed" }, { status: 405, headers: cors });
  try {
    const { login_id, password, account_type } = await req.json();
    if (typeof login_id !== "string" || typeof password !== "string" ||
        !["student", "parent", "admin"].includes(account_type) || login_id.trim().length < 3 || password.length < 8)
      return Response.json({ error: "Enter a valid ID and password." }, { status: 400, headers: cors });
    const base = Deno.env.get("SUPABASE_URL");
    const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    const anon = Deno.env.get("SUPABASE_ANON_KEY");
    if (!base || !service || !anon) {
      console.error("login-by-id: required Supabase environment variables are missing");
      return Response.json({ error: "Student login is not configured on the server. Please contact the academy administrator." }, { status: 503, headers: cors });
    }
    const query = account_type === "admin"
      ? new URLSearchParams({ select: "auth_email", login_id: "eq." + login_id.trim().toUpperCase(), role: "eq.admin", limit: "1" })
      : new URLSearchParams({ select: "auth_email", login_id: "eq." + login_id.trim().toUpperCase(), account_type: "eq." + account_type, limit: "1" });
    const table = account_type === "admin" ? "profiles" : "academy_login_accounts";
    const lookup = await fetch(base + "/rest/v1/" + table + "?" + query, {
      headers: { apikey: service, Authorization: "Bearer " + service }
    });
    if (!lookup.ok) {
      const detail = await lookup.text();
      console.error("login-by-id account lookup failed:", lookup.status, detail);
      return Response.json({ error: "Student account lookup is unavailable. The academy administrator must check the ID-login database setup." }, { status: 503, headers: cors });
    }
    const rows = await lookup.json();
    if (!rows.length) return Response.json({ error: "ID or password is incorrect." }, { status: 401, headers: cors });
    const auth = await fetch(base + "/auth/v1/token?grant_type=password", {
      method: "POST", headers: { "Content-Type": "application/json", apikey: anon },
      body: JSON.stringify({ email: rows[0].auth_email, password })
    });
    const session = await auth.json();
    if (!auth.ok) return Response.json({ error: "ID or password is incorrect." }, { status: 401, headers: cors });
    return Response.json(session, { headers: { ...cors, "Content-Type": "application/json" } });
  } catch (error) {
    console.error("login-by-id unexpected error:", error);
    return Response.json({ error: "Student login service encountered a server error. Check the login-by-id function logs." }, { status: 500, headers: cors });
  }
});
