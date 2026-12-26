![Atlantic Restaurant at sunset](assets/atlantic-banner.png)

# Atlantic Restaurant

Open [AtlanticRestaurant.rbxl](AtlanticRestaurant.rbxl) with **File → Open from File** in Roblox Studio. The building, waterfront and lighting are already in the place. Press **Play** to arrive at the valet entrance.

## A dinner shift

Guests can choose a seat or join the waiting list at reception. The host has a map of 18 dining room tables, six terrace tables and four VIP tables. Each seats four. Press **M** for the menu or open **Atlantic** for the staff room, order pad and preferences.

A ticket holds up to six dishes. Follow its stations from the prep island to the heated pass. At each timed station, press **Finish** in the green band. The server carries the plated order back to its table. Guests settle the check at the table or the host stand. Tips are in-game points. Servers can clear the table in person or at the dish pit.

## Working at Atlantic

Open **Staff room → Training and promotions** to apply. Three guest scenarios make up the interview. Pass it to take the Host, Server and Chef exercises. Each exercise gives immediate feedback. Certificates, completed service counts and titles carry over between visits.

The **Team** tab lists everyone on duty. Supervisors can open a ten-minute class, follow each trainee’s progress and review promotion requests. The class meets at the staff clock outside the kitchen. Players can also train on their own.

| Shift | Responsibilities | Practical credit |
| --- | --- | --- |
| Host | Match waiting parties to open tables | A party you seated receives its meal |
| Server | Take orders, deliver trays, settle checks and clear tables | You deliver a tray to the right table |
| Chef | Prepare, cook and plate orders | You plate a completed ticket |

Switch jobs from the staff room as needed. On a solo shift, seat yourself and order as a guest. Clock in as Chef to cook, then switch to Server for delivery. A self-service bill closes with a zero tip.

**Progress** tracks local service titles. You can request a supervisor review when you meet the requirements below. To collect a title independently, complete the same practical work and earn twice the listed points. Only certified jobs count toward a title.

| Title | Points | Completed service |
| --- | ---: | --- |
| Colleague | 20 | One task in one job |
| Senior | 80 | Three tasks each in two jobs |
| Shift Lead | 160 | Six tasks each in two jobs |

These titles appear on duty badges. They grant no moderation powers or Roblox group rank changes.

## House settings

The founders are `abgreplicationerr`, `miaplayzzofficial_yt` and `thatrblxscripter_yt`. The first visit opens setup once per founder. Saving or dismissing it leaves **Admin** and **F2** available. The founder record uses `AtlanticRestaurant_FounderSetup_v1` with a key for each Roblox user ID.

| Setting | Behavior |
| --- | --- |
| Group ID | Zero opens shifts to everyone. A group ID limits shifts to eligible members. |
| Minimum staff rank | Accepts group ranks 1–255. The default is 1. |
| Open for seating | Closing the restaurant stops new parties. Existing tables can finish service. |
| Automatic moderation | Off, Light, Standard or Strict adjusts chat throttling and movement checks. Access rules and action limits stay in effect. |
| House artwork | Use numeric image IDs or `rbxassetid://` addresses for the logo, menu header, gallery frames and uniform emblem. Clear a field to restore the built-in design. |

Founders can edit these values in **Admin → Settings**. Published servers share the settings through Roblox data stores. A Studio session without data store access keeps changes in memory until that session ends. Use a separate test experience for persistent Studio testing.

## Staff access

[Config.luau](src/Shared/Config.luau) defines group ranks and promotions. Default staff thresholds are Trainee 1, Server 10, Chef 25, Supervisor 100, Manager 180 and Executive 230. Management permissions come from the group or founder list.

With group ID zero, all three shifts are available immediately. With a group configured, **Join group** opens Roblox’s membership prompt. **Check rank** refreshes the server’s group lookup. Players below the minimum can earn certificates while waiting for group approval. Eligible trainees need the certificate for each job. By default, rank 10 grants Host and Server access, and rank 25 adds Chef access. Only the configured minimum and the highest rank Roblox returns determine staff eligibility.

Supervisors can open the panel, review the audit feed, issue warnings, manage chat, freeze players, use the time-out lounge, escort guests, move players, respawn characters, clear tools and restock. Managers can also kick, issue timed bans and make announcements. Executives can ban, unban and use group selectors. Only founders can change house settings.

Chat commands accept `/` and `:`. Examples include `:warn Alex Please leave the aisle clear`, `/tempban Alex 15 Repeated disruption` and `/restock`. Use a username, a unique partial name, a user ID or `me`. Group selectors are `all`, `others` and `random`. Personal chat controls use `/localmute` and `/localunmute`.

## Optional passes and art

Each entry under `Config.Passes` starts with `id = 0`, which keeps purchases off sale. Set an entry to the numeric pass ID for this experience in **ReplicatedStorage → Shared → Config** or in source before rebuilding. The seven entries cover VIP seating and a gold tag, instant prep, double shift points, a Segway, tip jar colors and emotes, piano playback, and access to security cameras.

The [banner](assets/atlantic-banner.png) is 1920 × 1080 and the [icon](assets/atlantic-icon.png) is 512 × 512. [illustrate.py](assets/illustrate.py) recreates both using Pillow, NumPy and the URW Base 35 fonts.

## Source and tests

The release build uses Rojo 7.8.1 and Lune 0.11.2. Run `lune run tools/build` from this directory to assemble the scripts, bake the world and read the binary back. A plain Rojo session builds the same venue when the server starts.

`tools/check.sh` also runs the Luau compiler and the simulation suite. Tests cover interaction distances, seat alignment, permissions, first and repeat visits, session locks, applications, training, job permissions, promotions, order service, tray cleanup and client controls at three screen sizes. Service adapters stand in for Roblox networking, storage and group services during offline tests.
