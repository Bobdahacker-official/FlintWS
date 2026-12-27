// Optional Cloudflare Worker for experiences where Roblox's in-game HTTP
// allowlist excludes multi-role writes. Never forward user-supplied URLs.
import { timingSafeEqual } from "node:crypto";

const api = "https://apis.roblox.com/cloud/v2/";
const group = "groups/247504929";
const roles = new Map([["Worker", "932316293"], ["Senior Worker", "932510357"]]);
const encoder = new TextEncoder();
const reject = status => new Response(null, { status });

export async function promote(request, env, send = fetch) {
  if (request.method !== "POST" || new URL(request.url).pathname !== "/promote") return reject(404);
  if (!env.ROBLOX_API_KEY || !env.ATLANTIC_TOKEN || env.ATLANTIC_TOKEN.length < 32) return reject(503);
  const token = encoder.encode(request.headers.get("X-Atlantic-Token") || "");
  const expected = encoder.encode(env.ATLANTIC_TOKEN);
  if (token.length !== expected.length || !timingSafeEqual(token, expected)) return reject(403);
  if (Number(request.headers.get("content-length")) > 512) return reject(413);
  const data = await request.json().catch(() => null);
  if (!Number.isSafeInteger(data?.userId) || data.userId < 1 || !roles.has(data.title)) return reject(400);
  const user = "users/" + data.userId;
  const role = group + "/roles/" + roles.get(data.title);
  const headers = { "x-api-key": env.ROBLOX_API_KEY };
  const filter = encodeURIComponent("user == '" + user + "'");
  const has = row => row?.user === user &&
    (row.role === role || (Array.isArray(row.roles) && row.roles.includes(role)));
  try {
    const lookup = await send(api + group + "/memberships?filter=" + filter, { headers, redirect: "error" });
    if (!lookup.ok) return reject(lookup.status === 429 ? 429 : 502);
    const rows = (await lookup.json()).groupMemberships;
    const row = rows?.[0];
    if (rows?.length !== 1 || row?.user !== user ||
        !/^groups\/247504929\/memberships\/[A-Za-z0-9_-]+$/.test(row.path)) return reject(409);
    if (!has(row)) {
      const result = await send(api + row.path + ":assignRole", {
        method: "POST", redirect: "error",
        headers: { ...headers, "Content-Type": "application/json" },
        body: JSON.stringify({ role }),
      });
      if (!result.ok || !has(await result.json())) return reject(result.status === 429 ? 429 : 502);
    }
    return Response.json({ user, role });
  } catch {
    return reject(502);
  }
}

export default { fetch: (request, env) => promote(request, env) };
