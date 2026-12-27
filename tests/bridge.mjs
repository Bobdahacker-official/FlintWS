import { strict as assert } from "node:assert";
import { randomUUID } from "node:crypto";
import { promote } from "../ranking/worker.mjs";
const env = { ATLANTIC_TOKEN: randomUUID(), ROBLOX_API_KEY: randomUUID() };
let calls = 0;
const path = "groups/247504929/memberships/123";
const user = "users/12345";
const role = "groups/247504929/roles/932316293";
const req = (title, token = env.ATLANTIC_TOKEN) => new Request("https://example.test/promote", {
  method: "POST", headers: { "X-Atlantic-Token": token }, body: JSON.stringify({ title, userId: 12345 })
});
let row = { path, user };
async function server(url, init) {
  calls++;
  assert.equal(init.headers["x-api-key"], env.ROBLOX_API_KEY);
  assert.equal(init.redirect, "error");
  if (init.method === "POST") {
    assert.equal(url, "https://apis.roblox.com/cloud/v2/" + path + ":assignRole");
    assert.deepEqual(JSON.parse(init.body), {role});
    return Response.json({user, roles: [role]});
  }
  assert.equal(new URL(url).searchParams.get("filter"), "user == 'users/12345'");
  return Response.json({groupMemberships: [row]});
}
assert.equal((await promote(req("Worker", randomUUID()),env,server)).status,403);
assert.equal((await promote(req("Management"),env,server)).status,400);
assert.equal(calls,0);
assert.deepEqual(await (await promote(req("Worker"),env,server)).json(),{user,role});
assert.equal(calls,2);
row.roles = [role];
assert.equal((await promote(req("Worker"),env,server)).status,200);
assert.equal(calls,3);
row.path = "groups/77/memberships/123";
assert.equal((await promote(req("Worker"),env,server)).status,409);
assert.equal(calls,4);
console.log("Promotion bridge passed — role scope, authentication, membership, assignment and idempotence");
