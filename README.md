![Atlantic Restaurant at sunset](assets/atlantic-banner.png)

# Atlantic Restaurant

Open [AtlanticRestaurant.rbxl](AtlanticRestaurant.rbxl) with **File → Open from File** in Roblox Studio. The building, waterfront and lighting are already in the place. Press **Play** to arrive at the valet entrance.

## Your first visit

Follow the gold arrows through the front doors. Tap **Book** beside your table, pick a dish and press **Place order**. The camera follows the kitchen until your order is ready. **Back to table** ends the camera view early. The chef cooks for returning guests too. When a player takes over a station, the view follows their work.

**Skip tutorial** hides the guide. **Settings → Replay tutorial** brings it back. Press **M** for the menu. **More → Table map** shows the dining room, terrace and VIP balcony.

**Settings → Background music** lets each player mute or resume “Expedition” by Hyper Potions & Nokae. The track loops from the [Roblox Creator Store](https://create.roblox.com/store/asset/7023887630). Your choice carries over between visits. **Effects** controls the desk bell and piano separately from the background track.

A ticket holds up to six dishes. Follow its stations from the prep island to the heated pass. At each timed station, press **Finish** in the green band. Carry the plated order back to its table. Guests settle the check at the table or the host stand. Tips are in-game points. Staff can clear the table in person or at the dish pit.

## Dinner with friends

**Find a table** marks a free table. On a quiet server the house seats waiting parties and completes unclaimed kitchen tickets. When players clock in, the station work goes to them first. Four regulars rotate through the dining room so a lone employee can still take orders.

Open **Party** to invite up to three others. One person places the order and settles the check. During dinner, raise a glass with another guest within 30 seconds. Stay together through checkout to collect the event postcard. Harbor regatta, Lighthouse supper and Moonlight on the pier rotate every 15 minutes.

After a first dinner, Members and Customers can apply as Trainees in the staff room. Guests can join the Roblox group there. Dining and events remain open to everyone.

## Working at Atlantic

Atlantic uses [Roblox group 247504929](https://www.roblox.com/communities/247504929). Open **Staff** to see your role, check training times or clock in. A single shift covers the whole restaurant. Trainees seat guests, take orders and clear tables. Passing service practice unlocks the kitchen, delivery and settling other tables’ checks.

| Group role | Role ID | Access |
| --- | ---: | --- |
| Guest | 629523038 | Dine and join the group |
| Member | 12884901889 | Dine as a group member |
| Customer | 932618391 | Dine with the Customer badge |
| Trainee | 932468405 | Begin floor work and attend service practice |
| Worker | 932316293 | Work the floor and kitchen and attend practice |
| Senior Worker | 932510357 | Work the floor and kitchen and attend practice |
| Management | 932402335 | Lead training, announce to this server and moderate the floor |
| Top Management | 932046319 | All management tools, including bans, kicks, private tests and group selectors |

The server reads [public roles](https://create.roblox.com/docs/reference/engine/classes/GroupService#GetRolesInGroupAsync) at join, every minute and when you select **Check role**. Roblox may briefly cache membership changes. The server uses the highest recognized role in the table, even when multiple roles have the same numeric rank. A member with no public role receives Member access.

The owner accounts are `abgreplicationerr`, `miaplayzzofficial_yt`, `thatrblxscripter_yt`, `AtlanticHolder_0` and `AtIanticHolder_0`. Owners can train and moderate. The group, role mapping, seating policy, artwork and moderation level are fixed in [Config.luau](src/Shared/Config.luau). The restaurant opens for seating with standard moderation. No account can change these settings in game.

## Service practice

The training pavilion sits at the north end of the west pier, beyond the terrace. Use **Management → Training** to choose all staff, Trainees training for Worker, or Workers training for Senior Worker. Start immediately at the trainer’s desk or schedule 5, 10 or 15 minutes ahead from anywhere. Sessions last 30 minutes on the current server. They close if the trainer leaves.

**Staff → Training** shows the countdown and offers a reminder. Once the class opens, check in at the west pier desk and wait for your trainer to call you.

1. Meet the trainer at the welcome bell and greet them as a guest.
2. Enter their chosen main course and drink at the practice register.
3. Carry the tray to the practice table. The trainer can pass the trainee or call for another attempt.

The staff room tracks tasks and active days at each rank. The training goals are three tasks for Trainees and eight for Workers. **Attend anyway** allows an early attempt after a warning. Managers see the record and decide each case. Practice uses a separate tray and leaves customer orders and stock alone.

The trainer who passed a session can recommend the employee. Management can approve the next rank or hold the recommendation for another assessment. The last ten decisions and practice results stay on the record. Atlantic updates badges immediately and saves promotions across visits.

[Automatic Roblox promotions](docs/ranking.md) covers owner-managed credentials, the optional management-operated bridge and retry controls. Only Worker and Senior Worker can be assigned through this path.

## Testing with one account

Top Management and owners can open **Management → Test as a player** when off duty and free of table and training commitments. Choose a new visit, two diners or one of the two promotion paths. **Use Player2** and **Use Player1** switch perspectives. In paired tests, station actions work from anywhere. **End test** restores your usual controls.

Each preview uses private tables and temporary staff records for up to 20 minutes. It cannot change real ranks, save practice progress, make purchases or send announcements. **Management → Group ranking** reports whether the server found the configured secret. Studio reports local availability separately from the published experience.

## Moderation

Open **Management** or press **F2** to manage players and check the audit history. Management can warn, mute, freeze, escort, move, respawn and send players to time-out. They can also clear tools and restock the kitchen. **Announcements** sends a filtered message or one of the built-in notices. The banner stays visible for ten seconds unless dismissed.

Chat commands accept `/` and `:`. Examples include `:warn Alex Please leave the aisle clear`, `/tempban Alex 15 Repeated disruption` and `/restock`. Use a username, a unique partial name, a user ID or `me`. Group selectors are `all`, `others` and `random`. Personal chat controls use `/localmute` and `/localunmute`.

## Optional passes and art

Each entry under `Config.Passes` starts with `id = 0`, which keeps purchases off sale. Set an entry to the numeric pass ID for this experience in **ReplicatedStorage → Shared → Config** or in source before rebuilding. The seven entries cover VIP seating and a gold tag, instant prep, double shift points, a Segway, tip jar colors and emotes, piano playback, and access to security cameras.

The [banner](assets/atlantic-banner.png) is 1920 × 1080 and the [icon](assets/atlantic-icon.png) is 512 × 512. [illustrate.py](assets/illustrate.py) recreates both using Pillow, NumPy and the URW Base 35 fonts.

## Source and tests

The release build uses Rojo 7.8.1 and Lune 0.11.2. Run `lune run tools/build` from this directory to assemble the scripts, bake the world and read the binary back. A plain Rojo session builds the same venue when the server starts.

[Research and release measures](docs/roleplay.md) covers Washiez, Pastriez, Frappé and Kohaú. The AtlanticMeal and AtlanticShift funnels track dining and service milestones in Roblox Analytics.

With Node.js 22 or newer installed, `tools/check.sh` also runs the Luau compiler and the simulation suite. Tests cover navigation, door movement, group membership, automatic ranking, party invitations, NPC service, locked house settings, training, order service, session storage, moderation and music controls. The offline suite uses service adapters for Roblox networking, storage and group lookups.
