![Atlantic Restaurant at sunset](assets/atlantic-banner.png)

# Atlantic Restaurant

A Roblox restaurant roleplay game on a waterfront pier. Stop by for dinner, bring friends to the terrace, or clock in and take the first order of the evening. On a quiet server, Chef Remy cooks and Jules brings the food. On a busy one, players can take over the same tickets.

[**Roblox place file**](AtlanticRestaurant.rbxl) · [First visit](#your-first-visit) · [Menu](#the-full-menu) · [Staff](#your-first-shift) · [Training](#training-at-the-west-pier) · [Management](#management) · [Solo testing](#testing-with-one-account) · [Build and tests](#source-and-tests)

Open **AtlanticRestaurant.rbxl** in Roblox Studio with **File → Open from File**. Press **Play** to arrive at the valet entrance. The building and lighting are already in the place. The game creates its service characters when orders arrive. You can try a full dinner without a group role, a purchase or another player.

![View across the dining room toward the terrace, lighthouse, kitchen and staff clock](assets/tour/dining-room.jpg)

*Looking west from the main aisle. The terrace is straight ahead through the glass. The staff clock sits beside the kitchen door on the right.*

<details>
<summary>About the gallery</summary>

The room views are Blender renders of the geometry, signs and lights exported from the repository’s Roblox place. The arrows come from the arrival guide. The kitchen views use the game’s service models and station cameras. The interface screenshots use a browser layout adapter for the Luau client test scenes, with example accounts and orders. Lighting, font rendering and text wrapping can differ in Studio. Open any image for the full view. The ranking card uses an example Studio configuration.

</details>

<details>
<summary>Full guide index</summary>

- **Guests** — [Arrival](#your-first-visit), [controls](#finding-your-way-around), [phone layout](#on-a-phone), [building tour](#a-tour-of-the-building), [dinner parties](#dinner-with-friends), [menu and prices](#the-full-menu)
- **Employees** — [First shift](#your-first-shift), [kitchen tickets](#working-a-kitchen-ticket), [regulars](#who-works-when-the-server-is-quiet), [training](#training-at-the-west-pier), [promotions](#from-a-pass-to-a-promotion)
- **Managers** — [Announcement tools](#sending-a-notice), [roles](#rank-and-permission-reference), [group sync](#automatic-roblox-promotions), [moderation](#player-support-and-moderation), [private testing](#testing-with-one-account)
- **Reference** — [Quick answers](#quick-answers), [gamepasses and branding](#configuration-and-artwork), [source and tests](#source-and-tests), [release analytics](#reading-a-release)

</details>

## Your first visit

### Follow the gold arrows

Walk through the front doors toward the reservations desk. The arrows turn around the desk, pillars and chairs. A floating number marks the table you’re heading to. The guide looks for an open table big enough for your party and prefers the main dining room.

![Lobby approach with the gold route around the reservation desk and the first-visit controls](assets/tour/guide.jpg)

The guide suggests a table. **Book** reserves it. If somebody else takes the table first, follow the updated number. If the dining room fills up, the welcome card offers the waiting list. You can always use **Skip tutorial** and explore on your own.

### Book beside the table

Match the number on the top card to the little brass-edged sign on the linen. Walk close enough for **Book** to appear. One tap connects your party to the table and opens the menu. Sitting in a chair alone won’t send an order.

![Table 15 with its numbered place setting, Book button and side shortcuts](assets/tour/book.jpg)

### Pick a dish and check the order

| Choose dishes | Review the ticket |
| --- | --- |
| ![Seafood menu with the salmon, lobster and cod choices](assets/tour/menu.jpg) | ![Order pad for table 15 showing four dishes, the kitchen note and the $78 order total](assets/tour/review.jpg) |
| Tap **+ Add** beside each dish. Switch tabs to add a side, drink or dessert. | Choose **Review**, remove any extras, add a kitchen note and press **Place order**. |

The table 15 example comes to $78 for salmon, tea, lobster and pie. A ticket holds one to six items, including repeats. **Add dishes** returns to the menu with the current choices intact. The kitchen receives the order when you confirm the total. If the price or a dish looks wrong, correct it before sending.

### Watch the kitchen

The camera follows the active station. Remy can be at the prep counter one moment and at the grill the next. A player who takes over the ticket becomes the focus of the camera. Select **Back to table** to return to the dining room while the order continues. **Watch chef** reopens the view while the ticket is cooking.

![Chef Remy grilling salmon, viewed from the grill camera with the return-to-table control](assets/tour/chef.jpg)

Returning guests get the same kitchen service. You can skip the arrival guide, find a table and watch a new order on every visit.

### Finish dinner

![Jules arriving beside the table with a tray of drinks and the plated meal](assets/tour/supper.jpg)

When **Dinner is served** appears, open **View check**. The party leader settles the bill at the table or at the host stand. If another player delivered the meal, the guest can leave a tip of $0, $5, $10, $20, $50 or $100. The amounts are in-game values. A house-served meal can be closed without tipping.

Settling the check completes the visit. Members and Customers can open **Staff application** after dinner. Dismiss it to keep dining, meet friends or explore. The application is also available through **Staff** when you qualify.

## Finding your way around

The screen edges keep the controls in the same place while the labels change with your activity. A guest at the entrance and a Worker carrying hot food need different shortcuts.

| Location | Control | What it does |
| --- | --- | --- |
| Top center | Table number or **Find a table** | Shows directions, booking, meal progress or the check. On duty it shows your shift. |
| Left, top | **Menu** or **Table** | Opens the menu before seating and your table after booking. Changes to **Floor**, **Tickets** or **Tray** on duty. |
| Left, middle | **Party** | Invites guests, shows outstanding invitations and tracks the current dinner event. |
| Left, bottom | **More** | Opens the table map, greetings, piano lounge and passes. Eligible players also see transport and cameras. |
| Right, top | **Settings** | Controls music, effects, motion and tutorial replay. |
| Right, middle | **Staff** | Shows group membership, application status, shift controls, activity and training. |
| Right, bottom | **Management** | Appears for Management, Top Management and owners. |
| Keyboard | **M** and **F2** | Open the menu or toggle Management when authorized. |
| Panel header | **‹** and **×** | Go back one screen or close the panel. A controller’s **B** button also dismisses an open panel. |

| Sound and motion | Seating map |
| --- | --- |
| ![Settings showing separate music, sound effect and motion controls, optional tip jar colors and replay](assets/tour/settings.jpg) | ![Host stand view of the waiting party and the dining room table grid](assets/tour/host.jpg) |

**Background music** toggles [Expedition by Hyper Potions & Nokae](https://create.roblox.com/store/asset/7023887630). **Effects** controls sounds such as the desk bell separately. **Motion** changes interface transitions and the guide pulse. Music preferences carry over between visits. The tip jar colors shown above appear with the Social pass.

**Replay tutorial** is available when you’re off duty, free of a reservation, out of the queue and away from training. If a friend is leading your party, follow their reservation first.

### On a phone

In portrait mode the menu splits its six categories into two rows. The order total stays at the bottom as you scroll. The training scheduler stacks the three class choices so you can change the audience without losing the selected start time.

| Booking | Seafood menu | Training |
| --- | --- | --- |
| ![Portrait view beside table 15](assets/tour/mobile-book.jpg) | ![Portrait menu with two rows of categories](assets/tour/mobile-menu.jpg) | ![Portrait scheduler with stacked audience choices](assets/tour/mobile-training.jpg) |

## A tour of the building

| Stop | What to look for |
| --- | --- |
| Valet entrance | The front drive leads to the double doors under the restaurant sign. Walk inside to find the reservation book. |
| Reception | The velvet ropes lead to the host stand. The aquarium and waiting area are nearby. |
| Main dining room | Tables **1–18** occupy three rows. The middle aisle separates the two halves of the room. Tables **15** and **16** sit near the entrance end of that aisle. |
| Terrace | Tables **19–24** sit outside. The terrace is also the landmark for reaching the training pavilion farther along the west pier. |
| Mezzanine | Tables **25–28** overlook the room. Staff can visit on duty. Balcony reservations require VIP access or management privileges. |
| Piano lounge | Look for the grand piano beside the windows. **More → Piano lounge** opens the music controls. |
| Kitchen | Start at the prep islands, check the wall signs for the next station, then return to the heated service counter to plate and collect the order. |
| Staff areas | The clock is beside the kitchen entrance. The cooler, lockers, office and camera monitors sit away from guest seating. |
| West pier | The training desk, welcome bell, practice register and delivery table form a separate service exercise. |

| Piano lounge | Upstairs dining |
| --- | --- |
| ![Grand piano on a round stage beside the waterfront windows](assets/tour/piano.jpg) | ![Mezzanine seating, railing and waterfront windows](assets/tour/balcony.jpg) |

![Fish among the coral and rocks in the reception aquarium](assets/tour/aquarium.jpg)

*The reef in reception holds eight fish from four species. Look for the moving tails while you wait for your party.*

## Dinner with friends

Open **Party** before booking a table. Each party has one leader and space for three other guests. Someone already seated, queued, on shift or in a different party needs to finish that activity before accepting.

1. **Invite a guest here** lists people available in the same server. Select **Invite** beside a name. The invitation lasts one minute.
2. The other guest opens **Party** and accepts. A number on the shortcut shows incoming invitations.
3. The leader books a large enough table or joins the waiting list. Everyone receives the same table number.
4. Guests can browse the menu. The leader places the shared order and settles the check. Tell the leader what you’d like before they send it.
5. After ordering, gather at the table. Choose **Raise a glass** and have a second guest **Join the toast** within 30 seconds.
6. Stay through checkout. At least two party members must be present at the table or till. Guests who joined the toast receive the event postcard.

| Before booking | At checkout |
| --- | --- |
| ![Party screen showing the harbor regatta, invitation controls and postcard count](assets/tour/party.jpg) | ![Example check for peach iced tea and chocolate cake with six tip choices](assets/tour/bill.jpg) |

**Invite Roblox friends** uses the Roblox invitation prompt when available. After a friend joins the server, use the table invitation to put them on the reservation. **Pause group invitations** stops incoming dinner requests.

### Collect all three postcards

A new theme begins every 15 minutes. The party screen shows the time remaining, the next event and the shared meal and toast counts for this round. A successful toast locks in the round for that party, even if the theme changes before checkout.

| Dinner event | Toast | Postcard |
| --- | --- | --- |
| Harbor regatta | To fair winds | A sailboat on the water |
| Lighthouse supper | To a safe voyage home | A striped lighthouse on the shore |
| Moonlight on the pier | To old friends and new ones | Pier lights under the moon |

The collection stays on your guest record. If you miss the 30-second window, try another toast once the cooldown ends. A second dinner during the same theme counts as another visit and leaves the original postcard in place.

## The full menu

Prices below match the [shared menu](src/Shared/Config.luau). The time column is the target for the named kitchen station. Prep, plating and delivery take additional time.

| Course | Dish | From the kitchen | Price | Station | Time |
| --- | --- | --- | ---: | --- | ---: |
| Starters | Clam chowder | Cherrystone clams, smoked bacon, cream and potato | $9 | Grill | 6 s |
| Starters | Crisp calamari | Buttermilk rings, parsley and lemon aioli | $12 | Fryer | 5 s |
| Starters | Roast tomato toast | Sourdough with olive oil and basil | $8 | Oven | 5 s |
| Seafood | Cedar plank salmon | Maple glaze, dill and charred lemon | $28 | Grill | 9 s |
| Seafood | Baked lobster tail | Garlic butter and a breadcrumb crust | $36 | Oven | 10 s |
| Seafood | Fish and chips | Line-caught cod, fries and tartar sauce | $21 | Fryer | 7 s |
| Steaks | Peppered ribeye | Black pepper crust, pan juices and watercress | $34 | Grill | 11 s |
| Steaks | Tenderloin filet | Grilled medallion with thyme and shallot butter | $38 | Grill | 10 s |
| Sides | Sea salt fries | Twice fried with rosemary | $6 | Fryer | 4 s |
| Sides | Dockside corn | Lime butter and smoked paprika | $5 | Grill | 5 s |
| Sides | Baked potato | Sour cream, butter and chives | $7 | Oven | 6 s |
| Drinks | Harbor limeade | Pressed lime, mint and crushed ice | $5 | Drink | 3 s |
| Drinks | Peach iced tea | Cold-steeped black tea and white peach | $5 | Drink | 3 s |
| Drinks | Salted latte | Double espresso, milk and sea salt caramel | $6 | Drink | 4 s |
| Desserts | Key lime pie | Lime custard, graham crust and whipped cream | $9 | Oven | 6 s |
| Desserts | Warm chocolate cake | Dark chocolate center and vanilla cream | $10 | Oven | 7 s |

**A $38 order for one** could be cedar plank salmon, dockside corn and peach iced tea. Both food items use the grill, so the ticket takes the longer grill time of nine seconds. The cook sees Prep → Grill → Drink → Plate. There’s no second grill stop for the corn.

Each server stocks 24 portions of each dish per batch. The menu displays low stock at five portions or fewer. A fresh delivery arrives every five minutes. If two parties choose the last lobster, the server checks stock again at submission and asks the second party to change the order. Management can also restock the kitchen.

## Your first shift

### From guest to Trainee

Join [Atlantic’s Roblox community](https://www.roblox.com/communities/247504929) and finish a meal. Open **Staff** and select **Check role** if you joined the group during play. Members and Customers who have finished dinner can choose **Apply as Trainee**. That creates a staff record at Atlantic. You decide when to clock in.

| After dinner | On the clock |
| --- | --- |
| ![Staff application for a Customer who finished dinner](assets/tour/apply.jpg) | ![Trainee shift showing the host stand, dining floor, training goal and group role](assets/tour/staff.jpg) |

The role at the top shows what you can do at Atlantic. The **Roblox group** card shows the role Roblox currently reports. A new employee can be a Trainee here while the group card still says Customer. You can start work as soon as the Atlantic role changes.

Open **Staff → Clock in** to start. You work under your own rank for the entire shift. Move between the host stand, dining floor and unlocked stations as needed. If you were dining with friends, leave the party before starting work.

### A Trainee’s first three tasks

One party can take you through the whole introduction.

1. **Seat a party.** Open **Host stand**, pick a waiting group and press **Seat party**. Choose a green table with enough seats. The party receives the number.
2. **Take the order.** Meet the guests beside their table. Ask what they would like, open **Take order**, add the dishes and read the order back before sending it. If they already submitted a ticket, check its progress instead.
3. **Clear the table.** After checkout, look for **Needs Cleaning** on the floor view. Clear it beside the table or wash up at the dish pit. The table turns green again.

Trainees can do those jobs while waiting for Management to run training. A passed service exercise adds kitchen work, tray delivery and handling other tables’ checks. The promotion decision comes separately.

### Reading the floor

| Table state | What staff should do |
| --- | --- |
| Available | Seat a waiting party or let a guest book beside the table. |
| Seated | Check whether the guest wants help ordering. Regulars have a particular request. |
| Ordering | Read the submitted ticket and head to Prep. |
| Preparing | Follow the current station. A ready ticket still needs pickup and delivery. |
| Served | Offer the check. Let the guest close it if they want to tip. |
| Needs Cleaning | Clear the place settings before seating another group. |

### Working a kitchen ticket

| Prep island | Plating counter |
| --- | --- |
| ![Chef Remy preparing a salmon order at the kitchen island](assets/tour/prep.jpg) | ![Chef Remy assembling a plate at the service counter](assets/tour/plate.jpg) |

**Read the ticket first.** The number after the `#` identifies the order. The table number is the destination. Check the kitchen note, then walk to the station shown on the ticket. A guest can ask for a substitution in the note. Staff see that request alongside the actual menu items.

**Start at Prep.** Standard prep takes three seconds. Every ticket starts here. The remaining stations follow the order in which their dishes were added. A station that appears more than once handles the batch together.

**Use the green band.** Press the start button beside the station and watch the timer. Press **Finish** in the green band. Finishing before the target returns **Raw**. Waiting past 130% of the target returns **Burnt**. Retry the current station. Earlier completed stages stay on the ticket. For a nine-second salmon order, green begins at 9 seconds and ends at 11.7 seconds.

**Plate and serve.** At the heated pass, choose **Plate order**, then **Pick up at the counter**. Follow the number on the tray. Stand beside that table and press **Serve**. Each employee carries one tray at a time. Clocking out returns an unfinished delivery, and the kitchen recovers a tray left in transit for more than 90 seconds.

| Finish in the green band | Ready for pickup |
| --- | --- |
| ![A salmon, corn and iced tea ticket with 1.7 seconds remaining in the grill window](assets/tour/timer.jpg) | ![The same ticket ready to collect at the plating counter](assets/tour/tickets.jpg) |

### Who works when the server is quiet?

As a guest, you can book and order even when the staff list is empty. A waiting party gets automatic seating after about four seconds if a suitable standard table is open. With floor staff active, the host gets about 25 seconds to assign it first.

As a cook, you get time to start a guest’s ticket before the house takes over. With active kitchen staff, an unclaimed guest station gets at least eight seconds. Regulars allow a longer 40-second window. Active timers and trays in a player’s hands stay with the player.

As the only employee, look out for a message that a regular has arrived. The regulars rotate through tables 8, 9, 3 and 2 when the dining room is quiet. They leave room for waiting players. Each one has a favorite order.

| Regular | Main request | Drink | Total |
| --- | --- | --- | ---: |
| Maya | Cedar plank salmon | Harbor limeade | $33 |
| Hugo | Fish and chips | Peach iced tea | $26 |
| Nia | Roast tomato toast | Salted latte | $14 |
| Finn | Baked lobster tail | Peach iced tea | $41 |

A regular who waits 30 seconds sends their own order. Once served, they settle up automatically. Clear the table after they leave. If no staff are active, house cleanup takes over after about nine seconds. With floor staff present, the room allows about 90 seconds for someone to clear it.

## Training at the west pier

The training pavilion is beyond the terrace at the north end of the west pier. The trainer runs a small restaurant exercise with a welcome bell, a register and a practice table. Practice uses its own tray, so taking a class won’t use ingredients or send dishes to the dining room.

![The training pavilion on the west pier with the reception bell, register and practice table](assets/tour/pavilion.jpg)

*Face the pavilion from the terrace. Check in straight ahead, then move from the bell on the left to the register on the right. The practice table is closest to the entrance.*

### Getting into a session

Open **Staff → Training**. If nobody is hosting, you can continue working. If a class is scheduled for your rank, choose **Remind me**. The game sends a one-minute reminder and tells eligible employees when the desk opens. Walk up to the desk to check in.

| While you wait | Once the desk opens |
| --- | --- |
| ![Staff countdown with a reminder for the next Trainee session](assets/tour/reminder.jpg) | ![Trainee check-in with the early attendance warning and Attend anyway option](assets/tour/early.jpg) |

| Current role | Next appointment | Activity goal |
| --- | --- | ---: |
| Trainee | Worker | 3 completed tasks |
| Worker | Senior Worker | 8 completed tasks |

The logbook counts seating parties, taking orders, completing kitchen stages, delivering meals and cleaning tables. It records an active day when you complete work on a new UTC date. Points, tips and time spent standing at the clock do not grant promotions.

**You can attend early.** If the activity goal is incomplete, read the warning and choose **Attend anyway**. Your trainer can see the task count, active days and early attendance. A strong exercise can still earn a recommendation. Management makes the decision, with no automatic percentage roll.

### Hosting a class

Management and higher can open **Management → Training**. Choose **All staff**, **Trainee to Worker** or **Worker to Senior Worker**. One class can run per server.

- **Now** opens the session at the trainer’s desk. Walk up to it before selecting **Open session**.
- **5 min**, **10 min** and **15 min** let you schedule from anywhere. Choose **Schedule session**, then make your way to the pier.
- **Cancel session** withdraws a future booking. **End session** closes a live class. A class runs for up to 30 minutes from opening and closes if the trainer leaves.

### Running the exercise

| Trainer | Employee |
| --- | --- |
| Select the employee and choose **Call to welcome bell**. | Go to the bell, press **Ring welcome bell** and welcome the trainer as a guest. |
| Choose a main and a drink. Send the request to the employee. | Repeat the order back and walk to the practice register. |
| Watch for corrections and wait for delivery. | Select the requested main and drink, then **Enter order**. Correct either item if the register reports a mismatch. |
| Check the service and choose **Pass** or request another attempt. | Carry the practice tray to the marked table, select **Serve guest** and wait for the result. |

| Scheduling a class | Playing the guest |
| --- | --- |
| ![Training scheduler set to Trainee to Worker in ten minutes](assets/tour/training.jpg) | ![Trainer choosing cedar plank salmon and peach iced tea for Sam](assets/tour/practice.jpg) |

**Example exercise for a trainer.** Ask for cedar plank salmon and peach iced tea. Give the employee time to repeat both items before they go to the register. At delivery, check whether they identify the correct meal and give the guest a chance to ask for anything else. If they need another try, tell them which part to repeat.

### From a pass to a promotion

1. **Pass** records the assessment and unlocks trained duties. The trainer’s name, the employee’s current role and the result go into the record.
2. **Recommend** is available to the trainer who passed the exercise. That sends the candidate and target rank to the promotion desk.
3. **Promote** applies the next eligible appointment. **Hold** sends the employee back for another assessment while keeping earned station access.
4. On promotion the activity counter starts again for the new rank. **Training history** retains the latest ten results and decisions.

A manager can’t approve their own promotion. The ladder ends at Senior Worker. Management access comes from the configured group roles or an owner account.

## Management

Open the shield on the right or press **F2**. The first screen puts the most common jobs at the top. **Training** leads to the class schedule and promotion desk. **Announcements** reaches the current server. Top Management and owners also see **Test as a player**.

| Management home | Announcements |
| --- | --- |
| ![Management home showing Training, Announcements, Test as a player and an example Studio ranking status](assets/tour/management.jpg) | ![Announcement composer with two built-in notices for training and dinner service](assets/tour/announcements.jpg) |

### Sending a notice

Choose a quick announcement for dinner service or west pier training. For a custom notice, type it into **Message for this server** and select **Send announcement**. Roblox filters custom text. If filtering fails, a quick announcement can still go out.

An announcement stays in its own banner for ten seconds. Players can dismiss it sooner. Ordinary ticket updates and staff notices leave the banner in place. Wait 12 seconds between announcements. The **Audit** view records the sender and message.

### Rank and permission reference

Atlantic uses Roblox group **247504929**. Several roles share the same legacy numeric rank. The server calls [GetRolesInGroupAsync](https://create.roblox.com/docs/reference/engine/classes/GroupService#GetRolesInGroupAsync), reads the returned role IDs and selects the highest recognized role below. A confirmed member without a listed public role receives Member access.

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

The server checks on arrival, once a minute and when an employee selects **Staff → Check role**. The manual check has a 15-second cooldown. Roblox may briefly cache a change. The server updates the active shift and overhead badge when the role changes.

Owner access is reserved for `abgreplicationerr`, `miaplayzzofficial_yt`, `thatrblxscripter_yt`, `AtlanticHolder_0` and `AtIanticHolder_0`. The last two names differ at the third character, a lowercase L and an uppercase I. The server checks usernames case-insensitively and also resolves user IDs.

The [house configuration](src/Shared/Config.luau) fixes the group, roles, opening state, artwork and moderation level. Atlantic opens for seating at moderation level 2. Managers and owners use the same house settings throughout a session.

### Automatic Roblox promotions

Look at **Group ranking** on the Management home screen. This card reports the configured route and whether the server found its secret. The example screenshot shows a local Studio session. Use the published experience to check the published secret.

| What the card says | Meaning |
| --- | --- |
| Studio secret found or No Studio secret found | Studio is checking local settings. Its promotions stay in the game. |
| HTTP requests are off | The server cannot check the integration. |
| Secret missing | The employee keeps the Atlantic appointment in their saved player record. |
| Open Cloud enabled | The server found `AtlanticGroupRoles` for direct assignment. |
| Bridge enabled | The server found `AtlanticRankBridge` for the configured promotion service. |
| Bridge address is invalid | Check the HTTPS address and the `/promote` path on the RankSync module. |

Finding a secret confirms that the server can read the configured entry. **Group updated** on the employee’s appointment confirms a successful role assignment. If the group service was temporarily unavailable, Management can use **Sync** on an approved appointment while the employee is present.

The experience owner manages secrets in Roblox’s experience secrets store. Direct assignment uses **AtlanticGroupRoles** restricted to **apis.roblox.com**. The optional bridge keeps the Roblox key with a trusted operator and uses a separate token in the experience. The game only displays status. It never asks a manager to paste a key into chat or a panel.

Only Worker and Senior Worker can be assigned through this feature. Applications start an in-game Trainee record. A confirmed change in group membership retires the previous local appointment. See [Automatic Roblox promotions](docs/ranking.md) for credential placement, the bridge, key rotation, role restrictions and retries.

### Player support and moderation

Open **Players**, search by username or user ID, choose **Manage** and check the selected account before acting. Enter a reason when appropriate. **Server** holds pantry restocking and the offline unban form. **Audit** shows recent actions.

<details>
<summary>Command directory, permissions and examples</summary>

Chat accepts both `/` and `:`. Use an exact username, numeric user ID or a unique partial username. If several people match, type more of the name. The special target `me` works for permitted self-actions. Only Top Management and owners can use `all`, `others` and `random`. The server checks the actor and target ranks for each action.

| Minimum role | Commands | Purpose |
| --- | --- | --- |
| Management | `warn` | Deliver a filtered notice to one player. |
| Management | `mute`, `unmute` | Pause or restore the player’s server chat. |
| Management | `freeze`, `unfreeze` | Hold or release the character in place. |
| Management | `jail`, `unjail` | Start a two-minute lounge time-out or release the player early. |
| Management | `escort` | Give a guest two minutes of escorted access to staff areas. |
| Management | `bring`, `to` | Bring a player to you or visit their location. |
| Management | `respawn`, `cleartools` | Reload a character or return their tray and clear tools. |
| Management | `restock` | Refill stock, clear used tables and reset spoiled work. |
| Management | `announce` | Send a filtered notice to everyone in the current server. |
| Top Management | `kick` | Remove a player from the server. |
| Top Management | `tempban`, `ban`, `unban` | Store a temporary or permanent restriction, or lift it. |

```text
:warn Alex Please keep the doorway clear.
/escort Alex
:announce Worker training opens at the west pier in five minutes.
/restock
/tempban Alex 15 Repeated disruption
```

Temporary ban lengths are whole minutes from 1 to 43,200. For your own chat view, use `/localmute` and `/localunmute`. The staff mute controls apply to the server.

</details>

## Testing with one account

Top Management and owners can run a private test from **Management → Test as a player**. Clock out, return your tray, leave any party or waiting list and finish any table or training commitment first.

| Pick a scenario | Switch roles |
| --- | --- |
| ![Four choices in Test as a player](assets/tour/test.jpg) | ![Player1 acting as Management, with Use Player2 and End test in the top bar](assets/tour/switch.jpg) |

| Scenario | Player1 | Player2 | What to try |
| --- | --- | --- | --- |
| New player | Guest | — | Follow the floor arrows, book, order and watch the chef. |
| Two diners | Member | Customer | Invite a friend, accept, share a table and complete a toast. |
| Manager and Trainee | Management | Trainee | Run a first service assessment through Worker approval. |
| Manager and Worker | Management | Worker | Run the Senior Worker assessment and compare the activity goal. |

**Player1** and **Player2** are temporary roles controlled through one account. The bar at the top shows whose controls you’re using. Switching returns you to the relevant party or training screen. In paired scenarios, station actions work without walking between locations. The new-player scenario keeps the real walk to the table.

### Rehearse a Senior Worker promotion

1. Start **Manager and Worker**. As Player1, select **Open session**.
2. Choose **Use Player2**. Read the eight-task goal and press **Attend anyway** to test early enrollment.
3. Switch to Player1. Select **Call to welcome bell** for Player2.
4. Switch to Player2 and ring the bell.
5. As Player1, choose cedar plank salmon and peach iced tea. Send the order.
6. As Player2, enter the matching dishes and serve the practice guest.
7. As Player1, select **Pass**, **Recommend** and **Promote**. Switch back to Player2 to see the resulting role.

![Player2 checking in as a Worker with a zero of eight task count and the option to attend early](assets/tour/player2.jpg)

Choose **End test** to return to your account. The preview expires after 20 minutes. It has temporary profiles, reservations and tickets. Real ranks, live stock and other diners’ tables stay unchanged. Purchases, public announcements and real group writes are disabled during a test.

### Rehearse dinner for two

Start **Two diners** and invite Player2 from **Party**. Switch to Player2 and accept. Switch back to Player1 before booking and placing the shared order. Raise a glass, switch perspectives and join within 30 seconds. Return to Player1 to settle the bill. This is a useful way to compare which controls the host and their guest see at each stage.

## Quick answers

<details>
<summary>Why can I sit down but still see Find a table?</summary>

A seat controls the character pose. A reservation links a guest to a specific order and bill. Open **Find a table**, walk up to the numbered place setting and press **Book**. If you are part of a dinner party, the leader handles the booking.

</details>

<details>
<summary>Why is someone missing from my invitation list?</summary>

Check that you are on the same server and that both players are free for dinner. A shift, queue entry, reservation, training exercise, paused invitations or an existing party can take a guest out of the list. A single invitation stays open for a minute. The party can have four people including the leader.

</details>

<details>
<summary>Why can’t I send the order, start a station or deliver a tray?</summary>

For an order, stand beside the correct table and make sure it still says **Seated**. Party followers can browse while their leader orders. For a station, check your shift, training status, ticket number and location. At the pass, wait for **Ready** before picking up a tray. For delivery, compare the tray destination to the number on the table. In private tests leave the kitchen note blank.

</details>

<details>
<summary>Why did the table return to Available?</summary>

The room recovers reservations when a guest leaves, stays away from the table for too long or becomes inactive. A ticket with no progress for more than ten minutes can also expire. An occupied chair does not keep an abandoned order alive. Reopen the table map to find a free table.

</details>

<details>
<summary>Why do I still see Customer after I apply?</summary>

Read the heading in **Staff** as well as the **Roblox group** card. The application grants a local Trainee appointment. Automatic community assignments begin with Worker. After Management approves an eligible promotion, check the promotion result and allow time for the group lookup to refresh.

</details>

<details>
<summary>Why can’t I open a class or join the current one?</summary>

Only one class can be active or scheduled at a time. Management must be at the west pier desk to start immediately. For a later start, use the scheduler. Employees must match the class scope and check in beside the desk when it opens. A pending recommendation stays with Management for review before another assessment.

</details>

<details>
<summary>Do I need two Roblox accounts to check a promotion?</summary>

One Top Management or owner account can use the private [paired scenarios](#testing-with-one-account). Your normal account name stays the same outside the test. Player1 and Player2 are the two perspectives inside it. The station exercise, recommendation and approval all run in the test session.

</details>

## Configuration and artwork

The main reference is [src/Shared/Config.luau](src/Shared/Config.luau), available in Studio under **ReplicatedStorage → Shared → Config**. The place opens with working house artwork and optional passes off sale. Keep changes in the source file when rebuilding the place from this repository.

### Optional passes

Set the numeric `id` on the matching entry under `Config.Passes` to a pass belonging to the experience. An ID of `0` keeps that entry off sale. The server checks ownership through MarketplaceService. Paid perks are separate from staff and moderation permissions.

| Key | Pass | Where it appears |
| --- | --- | --- |
| `VIP` | VIP Lounge & Gold Tag | Balcony seating and a gold chat tag. Each member of a balcony party needs access. |
| `Chef` | Master Chef Instant Prep | A trained cook can finish Prep in one tap. Timed cooking still follows the ticket. |
| `Double` | 2x Shift Points | Doubles shift points. Activity goals still count completed tasks. |
| `Segway` | Executive Segway | **More → Segway** offers transport between the terrace and dining room. |
| `Social` | Custom Tip Jar & Emotes | Brass, sea glass and coral jars in Settings, plus five extra greetings. |
| `Jukebox` | Jukebox Access | **More → Piano lounge** controls Harbor at the grand piano. |
| `Security` | Head of Security Perks | Office and camera access through **More → Security cameras**. |

### Image slots

Use a Roblox image URI in the form `rbxassetid://` followed by the numeric asset ID. The four strings live under `Config.Defaults.images`. Leaving a slot empty keeps the built-in treatment.

| Key | Surface |
| --- | --- |
| `Logo` | Exterior monogram signs |
| `Menu` | Reception dinner menu board |
| `Frame` | Framed coastal artwork |
| `Emblem` | Staff clock, locker signs and staff badge artwork |

[Banner, 1920 × 1080](assets/atlantic-banner.png) · [Square icon, 512 × 512](assets/atlantic-icon.png) · [Tour images](assets/tour)

The [artwork script](assets/illustrate.py) recreates the banner and icon using Pillow, NumPy and URW Base 35 fonts. They are separate from the gallery of restaurant views above.

## Source and tests

The project uses Rojo 7.8.1 and Lune 0.11.2 to assemble the place. The complete check also needs the Luau compiler and Node.js 22 or newer. Run these commands from the repository root.

| Command | Result |
| --- | --- |
| `lune run tools/build` | Builds the object tree, places the venue in Workspace, sets the camera and lighting, checks the binary and writes `AtlanticRestaurant.rbxl`. |
| `lune run tests/run` | Exercises the current place and the Luau simulations without rebuilding it. |
| `node tests/bridge.mjs` | Exercises the promotion bridge with simulated membership and assignment responses. |
| `bash tools/check.sh` | Compiles the Luau files, rebuilds the place and runs both test suites. |

**How the place starts.** [default.project.json](default.project.json) maps server modules to ServerScriptService, shared modules to ReplicatedStorage and player scripts to StarterPlayerScripts. The [build script](tools/build.luau) runs the same world builder used by the server and reads the serialized place back before saving it. In a fresh Rojo session, [Bootstrap](src/Server/Bootstrap.server.luau) builds the venue when Workspace has no Atlantic model. The released binary already contains it.

### Where to make a change

| Area | Source | Useful checks |
| --- | --- | --- |
| Interface and controls | [Atlantic client](src/Client/Atlantic.client.luau), [HarborUI](src/Client/HarborUI.luau) | [Interface flows](tests/interface.luau) at 360 × 730, 844 × 360 and 1920 × 1080 |
| First visit | [Arrival](src/Client/Arrival.luau), [Dining](src/Client/Dining.luau) | [Routes to 24 tables](tests/arrival.luau), [six door pairs](tests/doors.luau) |
| Building and lighting | [World](src/Server/World), [runtime](src/Server/World/Runtime.luau) | [Place inspection](tests/inspect.luau) |
| Kitchen service | [Service](src/Server/Systems/Service.luau), [Kitchen](src/Client/Kitchen.luau) | [Meal lifecycle](tests/simulation.luau) |
| Chefs and meals | [Serviceware](src/Server/Extras/Serviceware.luau), [ChefView](src/Client/ChefView.luau) | [Rig joints and six station views](tests/chef.luau) |
| Parties and events | [Server parties](src/Server/Systems/Social.luau), [party interface](src/Shared/Social.luau) | [Social scenarios](tests/social.luau) |
| Training | [Staff](src/Server/Systems/Staff.luau), [Careers](src/Shared/Careers.luau) | [Schedule](tests/schedule.luau), [practice](tests/careers.luau) |
| Promotions | [Logbook](src/Server/Systems/Logbook.luau), [RankSync](src/Server/Systems/RankSync.luau), [bridge](ranking/worker.mjs) | [Activity and reviews](tests/logbook.luau), [role sync](tests/ranksync.luau) |
| Private tests | [Preview](src/Server/Systems/Preview.luau) | [Temporary profiles and paired scenarios](tests/preview.luau) |
| Permissions and safety | [Access](src/Server/Systems/Access.luau), [Guard](src/Server/Systems/Guard.luau), [Moderation](src/Server/Systems/Moderation.luau) | [Session rules](tests/session.luau), [server simulation](tests/simulation.luau) |

### What carries over between visits?

[Storage](src/Server/Systems/Storage.luau) saves points, tips, preferences, dining history, postcards, appointments and training records in the player profile. The server renews its session lease when it saves, normally every 45 seconds. A live lease prevents a second server from opening a conflicting profile. Studio can use in-memory storage when data service access is unavailable.

| Store | Contents |
| --- | --- |
| `AtlanticRestaurant_Profiles_v1` | Player record and session lease, keyed by user ID |
| `AtlanticRestaurant_Bans_v1` | Moderation restrictions and expiry information |
| `AtlanticRestaurant_Audit_v1` | Server action journal in batches of up to 100 entries |

Reservations, outstanding invitations, order tickets, class schedules and private previews belong to the current server. A new visit begins off duty. The employee keeps their progression and chooses when to start the next shift.

### Reading a release

[Visits](src/Server/Systems/Visits.luau) records two Roblox Analytics funnels outside Studio. **AtlanticMeal** follows Seated → Ordered → Meal delivered → Check settled. **AtlanticShift** follows Clocked in → First task → First delivery. Each visit records whether the server was solo or shared at the start of the funnel.

If solo guests often reach **Ordered** and leave before delivery, check the kitchen wait and camera handoff. If employees clock in but rarely complete a first task, watch the host queue and regulars. When interpreting the delivery step, remember that new Trainees first need to pass practice. The [roleplay research notes](docs/roleplay.md) cover Washiez, Pastriez, Frappé and Kohaú, plus measures for return visits and group dining.

[Back to the top](#atlantic-restaurant)
