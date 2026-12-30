import { get, put, list, del } from "@vercel/blob";
import { randomBytes, scryptSync, timingSafeEqual } from "node:crypto";
import { valid } from "../model.js";
const read = async (path) => {
  let r = await get(path, { access: "private", useCache: false });
  return r?.stream ? new Response(r.stream).json() : null;
};
const write = (path, data, options = {}) =>
  put(path, JSON.stringify(data), {
    access: "private",
    addRandomSuffix: false,
    contentType: "application/json",
    ...options,
  });
const handle = /^[a-z0-9_]{3,24}$/;
export default async function handler(req, res) {
  res.setHeader("Cache-Control", "private, no-store");
  const fail = (message, status = 400) =>
    res.status(status).json({ error: message });
  try {
    if (req.method === "GET" && req.query.gallery) {
      const { blobs } = await list({ prefix: "gallery/", limit: 60 });
      return res.json(
        (await Promise.all(blobs.map((b) => read(b.pathname))))
          .filter(Boolean)
          .sort((a, b) => b.time - a.time),
      );
    }
    let sid = req.headers.cookie?.match(
      /(?:^|; )__Host-quantz=([a-f0-9]{64})(?:;|$)/,
    )?.[1];
    let session = sid && (await read("sessions/" + sid));
    let user = session?.until > Date.now() ? session.user : null;
    const state = async () =>
      res.json({
        user,
        recipes: user ? (await read("library/" + user)) || [] : [],
      });
    if (req.method === "GET") return await state();
    if (
      req.method !== "POST" ||
      !req.headers["content-type"]?.startsWith("application/json") ||
      req.headers.origin !== "https://" + req.headers.host
    )
      return fail("Invalid request", 403);
    if (JSON.stringify(req.body).length > 16384)
      return fail("Request too large");
    const { action, name, password, recipe, id } = req.body;
    const cookie = (value, seconds) =>
      res.setHeader(
        "Set-Cookie",
        "__Host-quantz=" +
          value +
          "; Path=/; Secure; HttpOnly; SameSite=Lax; Max-Age=" +
          seconds,
      );
    if (action === "logout") {
      if (sid) await del("sessions/" + sid);
      cookie("", 0);
      user = null;
      return await state();
    }
    if (["login", "register"].includes(action)) {
      if (
        typeof name !== "string" ||
        !handle.test(name) ||
        typeof password !== "string" ||
        password.length < 10 ||
        password.length > 128
      )
        return fail(
          "Use 3–24 lowercase letters, digits or underscores and a password of 10–128 characters.",
        );
      let path = "users/" + name,
        account = await read(path);
      let salt = account?.salt || randomBytes(16).toString("hex"),
        digest = scryptSync(password, salt, 64);
      if (action === "register") {
        if (account) return fail("Username taken");
        await write(path, { salt, digest: digest.toString("hex") });
      } else if (
        !account ||
        !timingSafeEqual(digest, Buffer.from(account.digest, "hex"))
      )
        return fail("Incorrect username or password", 401);
      user = name;
      sid = randomBytes(32).toString("hex");
      await write(
        "sessions/" + sid,
        { user, until: Date.now() + 604800000 },
        { ttlDays: 8 },
      );
      cookie(sid, 604800);
      return await state();
    }
    if (!user) return fail("Sign in first", 401);
    let path = "library/" + user,
      publicPath = "gallery/" + user;
    if (action === "unpublish") await del(publicPath);
    else if (action === "remove") {
      let old = (await read(path)) || [];
      await write(
        path,
        old.filter((x) => x.id !== id),
        { allowOverwrite: true },
      );
    } else {
      if (!valid(recipe)) return fail("Check your configuration");
      const entry = { recipe, user, time: Date.now(), id: crypto.randomUUID() };
      if (action === "publish")
        await write(publicPath, entry, { allowOverwrite: true });
      else if (action === "save")
        await write(path, [entry, ...((await read(path)) || [])].slice(0, 30), {
          allowOverwrite: true,
        });
      else return fail("Unknown action");
    }
    return await state();
  } catch (e) {
    console.error(e.name, e.message?.slice(0, 120));
    return fail("Could not complete the request. Please retry.", 503);
  }
}
