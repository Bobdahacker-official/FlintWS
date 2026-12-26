![Atlantic Restaurant at sunset](assets/atlantic-banner.png)

# Atlantic Restaurant

Open [AtlanticRestaurant.rbxl](AtlanticRestaurant.rbxl) with **File → Open from File** in Roblox Studio. The building, waterfront and lighting are already in the place. Press **Play** to arrive at the valet entrance.

## A dinner shift

Guests can choose a seat or join the waiting list at reception. The host has a map of 18 dining room tables, six terrace tables and four VIP tables. Each seats four. Press **M** for the menu or open **Atlantic** for the staff room, order pad and preferences.

A ticket holds up to six dishes. Follow its stations from the prep island to the heated pass. At each timed station, press **Finish** in the green band. The server carries the plated order back to its table. Guests settle the check at the table or the host stand. Tips are in-game points. Staff can clear the table in person or at the dish pit.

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

[Config.luau](src/Shared/Config.luau) defines group ranks and promotions. Default staff thresholds are Trainee 1, Server 10, Chef 25, Supervisor 100, Manager 180 and Executive 230. Shift points unlock service titles. Management permissions come from the group or founder list.

Supervisors can open the panel, review the audit feed, issue warnings, manage chat, freeze players, use the time-out lounge, escort guests, move players, respawn characters, clear tools and restock. Managers can also kick, issue timed bans and make announcements. Executives can ban, unban and use group selectors. Only founders can change house settings.

Chat commands accept `/` and `:`. Examples include `:warn Alex Please leave the aisle clear`, `/tempban Alex 15 Repeated disruption` and `/restock`. Use a username, a unique partial name, a user ID or `me`. Group selectors are `all`, `others` and `random`. Personal chat controls use `/localmute` and `/localunmute`.

## Optional passes and art

Each entry under `Config.Passes` starts with `id = 0`, which keeps purchases off sale. Set an entry to the numeric pass ID for this experience in **ReplicatedStorage → Shared → Config** or in source before rebuilding. The seven entries cover VIP seating and a gold tag, instant prep, double shift points, a Segway, tip jar colors and emotes, piano playback, and access to security cameras.

The [banner](assets/atlantic-banner.png) is 1920 × 1080 and the [icon](assets/atlantic-icon.png) is 512 × 512. [illustrate.py](assets/illustrate.py) recreates both using Pillow, NumPy and the URW Base 35 fonts.

## Source and tests

The release build uses Rojo 7.8.1 and Lune 0.11.2. Run `lune run tools/build` from this directory to assemble the scripts, bake the world and read the binary back. A plain Rojo session builds the same venue when the server starts.

`tools/check.sh` also runs the Luau compiler and the simulation suite. Tests cover interaction distances, seat alignment, permissions, first and repeat visits, session locks, order service, tray cleanup and client controls at three screen sizes. Service adapters stand in for Roblox networking, storage and group services during offline tests.
