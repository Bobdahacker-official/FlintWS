![Atlantic Restaurant at sunset](assets/atlantic-banner.png)

# Atlantic Restaurant

Open [AtlanticRestaurant.rbxl](AtlanticRestaurant.rbxl) with **File → Open from File** in Roblox Studio. The building, waterfront and lighting are already in the place. Press **Play** to arrive at the valet entrance.

## A dinner shift

Guests can choose a seat or join the waiting list at reception. The host stand has a map of 18 dining room tables, six terrace tables and four VIP tables. Each seats four. Press **M** for the menu or open **Atlantic** for the staff room, order pad and settings.

**Atlantic → Settings → Background music** lets each player mute or resume “Expedition” by Hyper Potions & Nokae. The track loops from the [Roblox Creator Store](https://create.roblox.com/store/asset/7023887630). Your choice carries over between visits. **Effects** controls the desk bell and piano separately from the background track.

A ticket holds up to six dishes. Follow its stations from the prep island to the heated pass. At each timed station, press **Finish** in the green band. Carry the plated order back to its table. Guests settle the check at the table or the host stand. Tips are in-game points. Staff can clear the table in person or at the dish pit.

## Working at Atlantic

Atlantic uses [Roblox group 247504929](https://www.roblox.com/communities/247504929). Open **Atlantic → Staff room** to see your role, check who is working or clock in. A single shift covers the whole restaurant. Staff can seat guests, take orders, cook, run trays and reset tables without switching jobs.

| Group role | Role ID | Access |
| --- | ---: | --- |
| Guest | 629523038 | Dine and join the group |
| Member | 12884901889 | Dine as a group member |
| Customer | 932618391 | Dine with the Customer badge |
| Trainee | 932468405 | Clock in and attend service practice |
| Worker | 932316293 | Work the floor and kitchen and attend practice |
| Senior Worker | 932510357 | Work the floor and kitchen and attend practice |
| Management | 932402335 | Lead training, use the management desk and moderate the floor |
| Top Management | 932046319 | All management tools, including bans, kicks, announcements and group selectors |

The server reads [public roles](https://create.roblox.com/docs/reference/engine/classes/GroupService#GetRolesInGroupAsync) at join, every two minutes and when you select **Check role**. Roblox may briefly cache membership changes. The server uses the highest recognized role in the table, even when multiple roles have the same numeric rank. A member with no public role receives Member access.

The owner accounts are `abgreplicationerr`, `miaplayzzofficial_yt`, `thatrblxscripter_yt`, `AtlanticHolder_0` and `AtIanticHolder_0`. Owners can train and moderate. The group, role mapping, seating policy, artwork and moderation level are fixed in [Config.luau](src/Shared/Config.luau). The restaurant opens for seating with standard moderation. No account can change these settings in game.

## Service practice

The training pavilion sits at the north end of the west pier, beyond the terrace. Management, Top Management and owners can open a 30-minute session at the trainer’s desk. Trainees check in and wait for the trainer to call them.

1. Meet the trainer at the welcome bell and greet them as a guest.
2. Enter their chosen main course and drink at the practice register.
3. Carry the tray to the practice table. The trainer can pass the trainee or call for another attempt.

The last ten results stay on the player’s record. Practice uses a separate tray and leaves customer orders, stock and Roblox group roles untouched.

## Moderation

Open **Admin** or press **F2** to manage players and check the audit history. Management can warn, mute, freeze, escort, move, respawn and send players to time-out. They can also clear tools and restock the kitchen.

Chat commands accept `/` and `:`. Examples include `:warn Alex Please leave the aisle clear`, `/tempban Alex 15 Repeated disruption` and `/restock`. Use a username, a unique partial name, a user ID or `me`. Group selectors are `all`, `others` and `random`. Personal chat controls use `/localmute` and `/localunmute`.

## Optional passes and art

Each entry under `Config.Passes` starts with `id = 0`, which keeps purchases off sale. Set an entry to the numeric pass ID for this experience in **ReplicatedStorage → Shared → Config** or in source before rebuilding. The seven entries cover VIP seating and a gold tag, instant prep, double shift points, a Segway, tip jar colors and emotes, piano playback, and access to security cameras.

The [banner](assets/atlantic-banner.png) is 1920 × 1080 and the [icon](assets/atlantic-icon.png) is 512 × 512. [illustrate.py](assets/illustrate.py) recreates both using Pillow, NumPy and the URW Base 35 fonts.

## Source and tests

The release build uses Rojo 7.8.1 and Lune 0.11.2. Run `lune run tools/build` from this directory to assemble the scripts, bake the world and read the binary back. A plain Rojo session builds the same venue when the server starts.

`tools/check.sh` also runs the Luau compiler and the simulation suite. Tests cover navigation, door movement, group membership, locked house settings, training, order service, session storage, moderation and music controls. The offline suite uses service adapters for Roblox networking, storage and group lookups.
