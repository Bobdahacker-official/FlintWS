# Automatic Roblox promotions

After a trainer recommends someone, Management can approve the decision at the **Promotion desk**. Atlantic immediately updates the employee’s badge and shift. With group sync configured, the server also adds the corresponding Roblox role. The desk shows the result. The audit log records the manager, employee, target and outcome.

Only **Worker** and **Senior Worker** can be assigned. The server fixes the community to **247504929**. A dinner application starts an in-game Trainee record. Staff cannot promote themselves, grant moderation privileges, supply a role ID or alter the community from the panel.

## Credentials

Roblox restricts the [experience secrets store](https://create.roblox.com/docs/cloud-services/secrets) to the game or group owner. An in-game Management title alone does not grant this permission. Keep credentials out of chat, Studio scripts, attributes and source control.

Use a dedicated [Open Cloud API key](https://create.roblox.com/docs/cloud/auth/api-keys) restricted to this community and to membership lookup and role assignment. The key owner needs permission to grant both destination roles. Keep both public for the engine's group lookup. The place ships with **Allow HTTP Requests** enabled for this integration. Studio uses local ranks and sends no role requests.

Choose one route for a published experience.

### Direct Open Cloud

Store the key as **AtlanticGroupRoles** in the experience secrets store with domain **apis.roblox.com**. Leave the RankSync module’s BridgeUrl attribute absent. The server resolves the membership, checks the user and group on the response, and calls the additive [assignRole endpoint](https://create.roblox.com/docs/cloud/reference/features/groups). It checks the returned role list before reporting success.

Roblox’s [in-game HTTP allowlist](https://create.roblox.com/docs/cloud-services/http-service#supported-open-cloud-endpoints) lists the older UpdateGroupMembership method. The Groups reference deprecates that operation. If the experience cannot call the newer assignment endpoint directly, use the managed route below. Atlantic preserves unrelated roles.

### Management-operated bridge

The included [worker](../ranking/worker.mjs) lets a trusted operator manage the Roblox key separately from the experience. Its only operation is adding one of the two approved roles in the fixed community.

1. Deploy the directory `ranking/` as a Cloudflare Worker using its included Wrangler configuration. Set encrypted Worker secrets **ROBLOX_API_KEY** and **ATLANTIC_TOKEN**. Generate a separate random token of at least 32 bytes for the latter. The Worker rejects requests until both are present.
2. The experience owner stores the same token under **AtlanticRankBridge** in the experience secrets store, restricted to the exact Worker hostname. The Roblox key stays with the operator.
3. In Studio add the string attribute **BridgeUrl** on **ServerScriptService → Systems → RankSync**. Use the Worker's HTTPS address ending in `/promote`. Publish the experience with that attribute. A replacement place build needs this non-secret attribute reapplied.

The operator can rotate the Roblox key in the Worker independently. Limit administrative access to the Worker and protect the bridge token as a credential with authority to grant the two staff roles.

## Checking a decision

The promotion desk shows the configured route. A successful response reports **group updated**. Roblox can briefly cache group reads. The server checks membership every minute and **Check role** requests an earlier refresh. A confirmed membership change retires the local appointment.

If a request is throttled or the group service is unavailable, the server retries twice while the decision is current. The manager can use **Sync** on an existing approved appointment when the employee is present. Without credentials the employee keeps the saved Atlantic rank. No API key or HTTP response body is shown to players or recorded in the journal.
