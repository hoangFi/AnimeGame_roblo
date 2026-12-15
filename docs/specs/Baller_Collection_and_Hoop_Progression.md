# Hustle for a Better Life — Baller Collection & Hoop Progression

> Design specification for Claude. Proposed extension to the existing GDD, not a replacement for existing gameplay or architecture. All economy numbers are provisional.

## 1. Project context and instructions

Roblox idle tycoon + RNG character collection, PC/mobile, 8 players per server, each with a personal plot, house, half-court and 10 unlockable NPC slots. NPCs automatically shoot for Cash. The player personally shoots to recruit Ballers; upgrading the hoop unlocks better rarity pools. Preserve existing plot, shooting, slot, save and income systems where possible.

Before implementation, read the current GDD and inspect the existing code, data schemas, asset hierarchy and services. Identify conflicts and propose a phased integration. Do not invent additional mandatory gameplay systems or rewrite working services merely to match this document. Separate confirmed direction from tunable proposals. Use existing project conventions and stable IDs; do not overwrite player data.

## 2. Core gameplay loop (confirmed direction)

1. Player personally shoots at their own hoop.
2. Successful personal shots allow RNG recruitment of Ballers.
3. Recruited Ballers go into the player's collection/inventory; equipped Ballers occupy unlocked NPC slots and auto-shoot for Cash.
4. Cash funds hoop upgrades and other existing progression.
5. Higher hoop tiers unlock higher rarities and improve odds.
6. Repeat, collecting increasingly unusual characters.

NPC shots produce income but must not automatically recruit additional NPCs. Personal shooting is the recruitment channel. Keep NPC slot unlocking distinct from recruitment and hoop upgrades. The existing slot requirement system should not be silently changed.

## 3. Character catalog

148 distinct NPCs, 8 groups, 8 rarities. Groups are collection categories, not hard rarity gates. Basketball Stars borrow broad play styles only; no real player likeness, name, signature jersey, number or team branding. Anime Ballers (changed 2026-12-04, owner decision): 10 anime series × 6 characters, parody names at the "Goko" level (1–2 letters changed, no official logos/emblems); launch uses only the early part of each series, later arcs and Secret/Divine forms are reserved for updates. Full list and update roadmap: docs/specs/Anime_Roster_Proposal.md.

Group counts: Street 18, Stars 18, Everyday 14, Animal 14, Anime 60, Goofy 10, Fantasy/Sci-fi 8, Supernatural 6.

IDs: 001–100 plus 101–160. IDs 065–076 (the earlier 12 original anime characters) are retired and must never be reused (Catalog.Retired).

The prior catalog has a draft duplicate at ID 036. The canonical entry is The Sniper; Sky Emperor is excluded. Rarity counts below will be checked against the actual roster rather than silently claiming the earlier target counts match.

| Rarity | Earlier target (100) | Actual roster (148) |
|---|---:|---:|
| Common | 30 | 38 |
| Uncommon | 24 | 31 |
| Rare | 18 | 25 |
| Epic | 12 | 20 |
| Legendary | 8 | 16 |
| Mythic | 4 | 14 |
| Secret | 3 | 3 |
| Divine | 1 | 1 |

Preserve this explicit catalog for now. If the exact earlier rarity distribution is required, propose a separate reassignment before changing characters.

### Street Ballers

| ID | Name | Rarity | Visual identity | Shooting style |
|---|---|---|---|---|
| 001 | Street Rookie | Common | White/red jersey #7, brown flat-top | Set shot |
| 002 | Backyard Billy | Common | Green tee, worn shorts | Set shot |
| 003 | Skinny Sam | Common | Slim build, loose shirt, spiky hair | Jump shot |
| 004 | Big Joe | Common | Wide body, gray tank | Set shot |
| 005 | Hoodie Kid | Common | Gray hood | Jump shot |
| 006 | Flip Flop Fred | Common | Orange shirt, sandals | Set shot |
| 007 | Sweaty Steve | Common | Yellow training shirt, towel | Set shot |
| 008 | Little Buckets | Common | Oversized jersey, cap | Two-hand shot |
| 009 | Weekend Will | Common | Purple sports shirt, wristband | Jump shot |
| 010 | Corner Kid | Uncommon | Green #3, afro, white headband | Crossover |
| 011 | Street Skater | Uncommon | Beanie, loose pants, skate shoes | Step-back |
| 012 | Park Veteran | Uncommon | Short beard, dark green shirt | Fadeaway |
| 013 | Quick Ricky | Uncommon | Small build, red mohawk | Fast crossover |
| 014 | Street Captain | Uncommon | Black/orange jersey, armband | Jump shot |
| 015 | Concrete King | Rare | Gray/silver jersey, metal accessory | Power jump shot |
| 016 | Midnight Hooper | Rare | Black/purple hoodie | Step-back |
| 017 | Alley Ace | Rare | Braids, turquoise jersey | Between-the-legs |
| 018 | Neighborhood Legend | Epic | Varsity jacket, gold chain | Double crossover |

### Basketball Stars

| ID | Name | Rarity | Visual identity | Shooting style |
|---|---|---|---|---|
| 019 | Bench Rookie | Common | Blue/silver jersey, buzz cut | Basic shot |
| 020 | Hustle Guard | Common | Yellow/black jersey | Quick shot |
| 021 | Big Rebound | Uncommon | Navy/orange #54, broad build | Power shot |
| 022 | Fast Break | Uncommon | Turquoise jersey, black headband | Fast release |
| 023 | Three Point Theo | Uncommon | White/purple jersey, sport glasses | Long-range shot |
| 024 | The Sixth Man | Uncommon | Red/gray jersey, sleeve | Jump shot |
| 025 | Sky Hopper | Rare | Blue/gold #38, mohawk, white sleeve | High jump shot |
| 026 | Longshot | Rare | Tall slim build, blue/silver jersey | High release |
| 027 | Wild Rebound | Rare | Multicolor hair, orange/purple jersey | Power shot |
| 028 | The Architect | Rare | Broad build, white/turquoise jersey | Technical shot |
| 029 | Ankle Breaker | Rare | Braids, black/blue jersey | Fast crossover |
| 030 | Professor Handles | Epic | Sport glasses, purple/turquoise #62 | Between-the-legs |
| 031 | The Titan | Epic | Large build, blue/bronze jersey | Power jump shot |
| 032 | The Magician | Epic | White/orange jersey, wristbands | Creative combo |
| 033 | Midnight Ace | Epic | Black/red jersey, focused face | Fadeaway |
| 034 | Air King | Legendary | White/turquoise jersey, unique shoes | Aerial fadeaway |
| 035 | The Commander | Legendary | Navy/bronze jersey, broad shoulders | Power combo |
| 036 | The Sniper | Mythic | White/ice blue jersey, targeting FX | Quick long-range shot |

### Everyday Ballers

| ID | Name | Rarity | Visual identity | Shooting style |
|---|---|---|---|---|
| 037 | Old Man Buck | Common | Mustard #46, gray buzz, mustache, orange glasses | Veteran set shot |
| 038 | Delivery Dan | Common | Brown/yellow #12, backward yellow cap, box | Jump shot |
| 039 | Office Oliver | Common | White shirt, blue tie | Stiff shot |
| 040 | Janitor Jim | Common | Work uniform, gloves | Set shot |
| 041 | Farmer Frank | Common | Overalls, straw hat | Two-hand shot |
| 042 | Sleepy Student | Common | School uniform, sleepy eyes | Sleepy shot |
| 043 | Pizza Pete | Common | Delivery outfit, pizza box | Jump shot |
| 044 | Tourist Tom | Common | Hawaiian shirt, shades | Clumsy shot |
| 045 | Grandma Buckets | Uncommon | Gray bun, cardigan, glasses | Granny shot |
| 046 | Chef Gordon | Uncommon | Chef hat, apron, original face | Toss and shoot |
| 047 | Construction Carl | Uncommon | Hard hat, safety vest | Power shot |
| 048 | Officer Oscar | Uncommon | Fictional police uniform | Jump shot |
| 049 | Doctor Dunk | Rare | White coat, stethoscope | Precision shot |
| 050 | Firefighter Blaze | Rare | Fire helmet, protective coat | Power jump shot |

### Animal Ballers

| ID | Name | Rarity | Visual identity | Shooting style |
|---|---|---|---|---|
| 051 | Waddle | Common | Yellow duck, orange feet | Wing shot |
| 052 | Bucket Cat | Common | Orange cat, blue jersey | Jump shot |
| 053 | Rumble Rhino | Common | Grey rhino, big ivory horn, layered shoulder/arm blocks, red "RUMBLE 34" jersey (replaced Doggy Dribbler 2026-12-02) | Set shot |
| 054 | Chubby Hamster | Common | Round cheeks | Two-hand shot |
| 055 | Panda Hooper | Uncommon | Panda, green jersey | Set shot |
| 056 | Penguin Pete | Uncommon | Penguin, blue scarf | Waddle shot |
| 057 | Bunny Bounce | Uncommon | White rabbit, pink jersey | High jump shot |
| 058 | Fox Flash | Uncommon | Orange fox, tail, black jersey | Fast crossover |
| 059 | Dunky Duck | Rare | Duck, shades, red headband | Wing crossover |
| 060 | Kangaroo Kicks | Rare | Kangaroo, pouch | High jump shot |
| 061 | Croc Handles | Rare | Green crocodile, square teeth | Between-the-legs |
| 062 | Shark Shooter | Epic | Shark head, navy jersey, bubbles | Spin shot |
| 063 | Big Monke | Legendary | Gorilla, broad shoulders, gold bands | Chest beat + power shot |
| 064 | Emperor Dragon | Secret | Jade dragon, gold horns | Spiral shot |

### Anime Ballers

10 series × 6 at launch (early part of each series only). Inspiration, look and update roadmap: docs/specs/Anime_Roster_Proposal.md. Retired: 065–076.

| ID | Name | Rarity | Series | Shooting style |
|---|---|---|---|---|
| 101 | Kurilo | Common | Dragon Ball | SetShot |
| 102 | Gohen | Uncommon | Dragon Ball | JumpShot |
| 103 | Pikolo | Rare | Dragon Ball | PowerShot |
| 104 | The Prince | Epic | Dragon Ball | Fadeaway |
| 105 | Goko | Legendary | Dragon Ball | SupernaturalCombo |
| 106 | Frezza | Mythic | Dragon Ball | SupernaturalCombo |
| 107 | Sakra | Common | Naruto | SetShot |
| 108 | Rok Lee | Uncommon | Naruto | QuickRelease |
| 109 | Naruo | Rare | Naruto | Crossover |
| 110 | Sasko | Epic | Naruto | Fadeaway |
| 111 | Kakashe | Legendary | Naruto | QuickRelease |
| 112 | Gara | Mythic | Naruto | SupernaturalCombo |
| 113 | Usop | Common | One Piece | SetShot |
| 114 | Namy | Uncommon | One Piece | JumpShot |
| 115 | Sanjy | Rare | One Piece | StepBack |
| 116 | Zorro | Epic | One Piece | PowerShot |
| 117 | Lufy | Legendary | One Piece | SupernaturalCombo |
| 118 | Mihoke | Mythic | One Piece | Fadeaway |
| 119 | Inoske | Common | Demon Slayer | PowerShot |
| 120 | Zenitzu | Uncommon | Demon Slayer | QuickRelease |
| 121 | Nezko | Rare | Demon Slayer | JumpShot |
| 122 | Tanjro | Epic | Demon Slayer | SupernaturalCombo |
| 123 | Ruy | Legendary | Demon Slayer | SupernaturalCombo |
| 124 | Giyuo | Mythic | Demon Slayer | Fadeaway |
| 125 | Nobra | Common | Jujutsu Kaisen | SetShot |
| 126 | Megumo | Uncommon | Jujutsu Kaisen | Crossover |
| 127 | Yuje | Rare | Jujutsu Kaisen | PowerShot |
| 128 | Todu | Epic | Jujutsu Kaisen | PowerShot |
| 129 | Sukuno | Legendary | Jujutsu Kaisen | SupernaturalCombo |
| 130 | Gojou | Mythic | Jujutsu Kaisen | SupernaturalCombo |
| 131 | Rukya | Common | Bleach | SetShot |
| 132 | Renjo | Uncommon | Bleach | Crossover |
| 133 | Ichigu | Rare | Bleach | PowerShot |
| 134 | Byakuo | Epic | Bleach | Fadeaway |
| 135 | Kenpachy | Legendary | Bleach | PowerShot |
| 136 | Aizo | Mythic | Bleach | SupernaturalCombo |
| 137 | Urarako | Common | My Hero Academia | GrannyShot |
| 138 | Kirishma | Uncommon | My Hero Academia | PowerShot |
| 139 | Dekko | Rare | My Hero Academia | Crossover |
| 140 | Todoroku | Epic | My Hero Academia | Fadeaway |
| 141 | Bakugon | Legendary | My Hero Academia | PowerShot |
| 142 | All Mighty | Mythic | My Hero Academia | PowerShot |
| 143 | Mumen Biker | Common | One Punch Man | GrannyShot |
| 144 | Jenos | Uncommon | One Punch Man | QuickRelease |
| 145 | Sonik | Rare | One Punch Man | QuickRelease |
| 146 | Tatsumako | Epic | One Punch Man | SupernaturalCombo |
| 147 | Boroz | Legendary | One Punch Man | SupernaturalCombo |
| 148 | Saitamo | Mythic | One Punch Man | PowerShot |
| 149 | Hyugo | Common | Kuroko no Basket | JumpShot |
| 150 | Kiseo | Uncommon | Kuroko no Basket | Crossover |
| 151 | Kagama | Rare | Kuroko no Basket | PowerShot |
| 152 | Kuroka | Epic | Kuroko no Basket | QuickRelease |
| 153 | Midorimo | Legendary | Kuroko no Basket | SetShot |
| 154 | Aomino | Mythic | Kuroko no Basket | StepBack |
| 155 | Jinwu | Common | Solo Leveling | GrannyShot |
| 156 | Jinho | Uncommon | Solo Leveling | SetShot |
| 157 | Haein | Rare | Solo Leveling | Fadeaway |
| 158 | Igrys | Epic | Solo Leveling | SupernaturalCombo |
| 159 | Jinwu Shadow | Legendary | Solo Leveling | SupernaturalCombo |
| 160 | Smiling Statue | Mythic | Solo Leveling | SupernaturalCombo |

### Goofy Ballers

| ID | Name | Rarity | Visual identity | Shooting style |
|---|---|---|---|---|
| 077 | Mr. Box | Common | Cardboard box head, eye holes | Blind shot |
| 078 | Traffic Cone | Common | Orange cone head | Spin shot |
| 079 | Toasty | Common | Toast head | Set shot |
| 080 | Sock Man | Common | Sock costume | Clumsy shot |
| 081 | Walking Trash Can | Uncommon | Trash can body, opening lid | Trash toss |
| 082 | Chicken Nugget | Uncommon | Golden nugget head | Bounce shot |
| 083 | Mr. Basketball | Uncommon | Basketball head | Head fake |
| 084 | Toilet Tony | Rare | Toilet-shaped costume | Spin shot |
| 085 | Banana Baller | Epic | Banana costume, blocky limbs | Banana spin combo |
| 086 | Alien Tourist | Legendary | Green alien, large eyes | Zero-gravity shot |

### Fantasy & Sci-fi

| ID | Name | Rarity | Visual identity | Shooting style |
|---|---|---|---|---|
| 087 | Scrap Bot | Common | Scrap metal robot | Mechanical shot |
| 088 | Skeleton Steve | Uncommon | White skeleton, basketball shorts | Bone rattle shot |
| 089 | Bucket Knight | Rare | Steel armor and helmet | Heavy jump shot |
| 090 | Shadow Ninja | Epic | Black outfit, red scarf, smoke | Shadow crossover |
| 091 | Astro Hooper | Epic | Spacesuit, blue visor | Low-gravity shot |
| 092 | Cyber Dunker | Legendary | Tech armor, blue robot arm | Cyber boost shot |
| 093 | Ronin | Mythic | Samurai armor, mask, red petals | Rapid combo |
| 094 | Chrono Machine | Secret | Clock head, gears | Time-freeze shot |

### Supernatural Ballers

| ID | Name | Rarity | Visual identity | Shooting style |
|---|---|---|---|---|
| 095 | Frost Spirit | Epic | Ice blue skin, crystal hair, mist | Frost shot |
| 096 | Storm Bringer | Legendary | Blue-gray skin, white hair, lightning | Thunder shot |
| 097 | Inferno | Mythic | Ash skin, flame hair, red/black #66 | Fire combo |
| 098 | Gravity King | Mythic | Purple/black armor, floating rocks | Gravity collapse |
| 099 | Void Walker | Secret | Obsidian hood, purple eyes, #00 | Void portal shot |
| 100 | Solarius | Divine | White/gold #99, crown, halo | Celestial judgment |

## 4. Art direction and modular NPC production

- Use classic Roblox blocky R15-like proportions, matching the standard gray block avatar reference: rectangular torso and limbs, visible elbow/knee segments, simple rounded-block head, flat faces. Do not make muscular sculpted figures, realistic anatomy or anime body proportions. Keep bevels minimal.
- Use one shared articulated Part-based rig with reusable joints, face SurfaceGuis, hairstyles, jerseys, shoes and accessories. Animal heads, object costumes and robots should retain compatible joint and attachment positions; special variants may require pose adjustments.
- Normal, slim, bulky and short body presets; rarity must not depend on body size. Keep colors bright, readable and materials simple. Avoid external branded assets.
- Common through Rare: no persistent magical aura. Epic+: selective particles, trails, ground rings and signature effects. Rare characters must be visually distinguishable even with FX off.
- Props (box, cane, pizza) must not interfere with shooting; stow or attach appropriately during animation.
- Reuse animation families: set shot, jump shot, granny shot, quick release, power shot, crossover, between-the-legs, step-back, fadeaway, wobble, spin and supernatural combo. Do not build 100 independent animation systems.
- Catalog records are authored, not randomly generated appearances. Stable IDs, fixed identity, configurable rarity/income/animation/asset references.

## 5. Hoop progression — 12 tiers

Higher tiers open a wider rarity pool and improve odds. Each hoop is an actual visible upgrade on the player's plot. Preserve hoop target, rim height and ball trajectory anchors across skins/tier models unless existing gameplay intentionally supports different geometry. Build simple modular Parts, low-cost materials and optional particles. A rectangular backboard, rim and net should remain recognizable even at fantasy tiers.

| Tier | Hoop | Visual concept | Max rarity | Upgrade Cash* | Personal successful shots* |
|---:|---|---|---|---:|---:|
| 1 | Rusty Hoop | Old wooden board, rusty pole, torn net | Common | 0 | 0 |
| 2 | Backyard Hoop | Repainted board, fresh white net | Uncommon | 250 | 10 |
| 3 | Street Hoop | Blue board, white trim, black steel | Rare | 2,500 | 30 |
| 4 | Park Pro Hoop | Glass board, metal frame, pole pad | Epic | 15,000 | 75 |
| 5 | Pro League Hoop | Professional glass, navy padded support | Epic | 80,000 | 150 |
| 6 | Champion Hoop | Black/gold frame, original trophy motif | Legendary | 500,000 | 300 |
| 7 | Cyber Hoop | Cyan glass, alloy frame, LED scan | Legendary | 3,000,000 | 500 |
| 8 | Infernal Hoop | Obsidian board, lava seams, embers | Mythic | 20,000,000 | 800 |
| 9 | Crystal Hoop | Ice crystals, silver rim, snow motes | Mythic | 150,000,000 | 1,200 |
| 10 | Galaxy Hoop | Cosmic texture, purple frame, star particles | Secret | 1,000,000,000 | 2,000 |
| 11 | Singularity Hoop | Floating board, orbiting obsidian blocks | Secret | 10,000,000,000 | 3,500 |
| 12 | Divine Hoop | White/gold frame, block wings, halo | Divine | 100,000,000,000 | 5,000 |

*Proposed tuning only. Cash is a per-tier upgrade cost; personal successful shots are cumulative, not spent. Do not hardcode the final economy until income rate, player shot rate and session pacing are measured. Upgrades are sequential. Keep unlocked old hoops available for filling low-rarity collections; optionally separate visual skin from active recruitment tier later.

## 6. Base rarity odds (percent per recruitment roll)

| Tier | Common | Uncommon | Rare | Epic | Legendary | Mythic | Secret | Divine |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 100 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 2 | 80 | 20 | 0 | 0 | 0 | 0 | 0 | 0 |
| 3 | 55 | 35 | 10 | 0 | 0 | 0 | 0 | 0 |
| 4 | 40 | 38 | 20 | 2 | 0 | 0 | 0 | 0 |
| 5 | 25 | 40 | 29 | 6 | 0 | 0 | 0 | 0 |
| 6 | 15 | 35 | 35 | 14 | 1 | 0 | 0 | 0 |
| 7 | 10 | 25 | 40 | 22 | 3 | 0 | 0 | 0 |
| 8 | 5 | 20 | 42 | 27.8 | 5 | 0.2 | 0 | 0 |
| 9 | 3 | 15 | 40 | 33 | 8 | 1 | 0 | 0 |
| 10 | 2 | 10 | 33 | 40 | 13 | 1.95 | 0.05 | 0 |
| 11 | 1 | 7 | 27 | 42 | 19 | 3.8 | 0.2 | 0 |
| 12 | 1 | 4 | 20 | 45 | 24 | 5.49 | 0.5 | 0.01 |

All rows sum to 100%. Roll rarity first, then select an eligible NPC from that rarity. Uniform within rarity is a reasonable prototype default, not a confirmed final rule. Never let luck unlock a rarity with zero base weight. At 0.01% Divine probability, expected waiting time is 10,000 eligible recruitment rolls; not a guarantee. Rebalance using actual rolls per minute. Keep odds data-driven and display effective odds to players.

## 7. Personal shooting and recruitment (decision pending)

Confirmed: personal shooting recruits Ballers; NPC auto-shooting does not. Reuse existing timing meter and result system if present.

Proposed shot quality: Miss = no recruitment, Bad = 0.75x, Good = 1x, Great = 1.5x, Perfect = 2x luck. A possible implementation is to leave Common weight unchanged, multiply non-Common unlocked weights by luck, then normalize; this is a proposed formula, not a final rule. At tier 1 every successful roll still returns Common.

Two candidate modes, do not implement both as simultaneous rewards:

- Direct recruitment: every successful personal shot triggers one roll. Fast, satisfying RNG, but requires fast reveals and duplicate handling.
- Recruit Meter: successful shots fill a meter (example Bad +5, Good +10, Great +15, Perfect +25; target 100). One recruitment at completion. Bad +5 is an additional proposed placeholder to fill the previously unspecified value. If using this mode, define how accumulated shot quality affects the roll before implementation; avoid double rewarding timing by default. The direct mode is the simpler initial prototype if no existing design contradicts it.

For both modes, distinguish shot quality from whether the ball actually scores. Miss grants no recruit; a Bad shot qualifies only if it is a made basket. Player recruitment should not be gated by an empty court slot: inventory and equipped NPCs are separate. Duplicate behavior, inventory limits, auto-sell and pity are pending design decisions; do not silently finalize them. At minimum test duplicates and full inventory without losing rewards.

## 8. Presentation and UI

- Hoop upgrade panel: current tier/model, next tier, Cash and personal-shot requirements, unlockable rarities, current/next odds, upgrade button.
- Recruitment reveal: ball passes through hoop, rarity-color flash, NPC card or world reveal. Common/Uncommon compact and skippable; Rare blue pulse; Epic purple burst; Legendary gold reveal; Mythic elemental effect; Secret space distortion; Divine white-gold reveal. Optional server announcement for Divine.
- Keep the player camera stable during automatic shots. Use short flight trails, impact FX, net movement, swish, and compact result popups. Ball skin colors should not conflict with shot-result color: use impact/popup for result, trail for ball identity.
- Index: eight group tabs/filters, collected/total, rarity filter, locked silhouettes, unique NPC discovery tracking. Collection completion rewards are future optional content, not mandatory for this phase.
- On mobile, avoid covering timing controls with frequent reveals. Keep automatic NPC effects distance-culled and limit concurrent sounds/particles.

## 9. Other progression systems (context, not new implementation scope)

- Hoop: recruitment pool and odds.
- Basketball skins: Classic, Street, Ice, Flame, Golden, Toxic, Galaxy, Divine. Shared sphere mesh; cosmetic differences. Luck/timing perks are optional proposals, not assumed.
- House: visible wealth progression on the same footprint (Broke Life to luxury).
- NPC slots: 10 per plot; existing shots + Cash requirements.
- NPC income: existing automatic shooting system. Do not conflate rarity odds with income balance.
- Central solo basketball minigame and equipped character skins remain separate from recruitment unless the GDD says otherwise.

## 10. Technical integration guidance

Suggested conceptual data (map to existing code, not prescribed file names):

- BallerDefinition: stable ID, name, group, rarity, visual preset, animation family, income parameters (TBD).
- HoopDefinition: tier, name, asset reference, cost, cumulative personal-shot requirement, rarity weights.
- Player state: highestUnlockedHoopTier, activeHoopTier, personalSuccessfulShots, owned Ballers and equipped slots; use existing persistence and migrations.

Server authoritative: validate ownership, active tier, shot session, release timing window and cooldown, successful shot result, currency, upgrade eligibility and reward issuance. Client handles input and visuals; never trust client-provided rarity, cash or reward IDs. Resolve each shot/reward once (idempotency), handle disconnects and prevent duplicate requests. Preserve existing save schema and migrate safely. Validate rarity weights and catalog IDs at startup, reject invalid configuration, and avoid granting locked rarities. Use a testable RNG function.

## 11. Implementation order and acceptance checks

1. Audit existing GDD/code and produce integration plan with conflicts and open decisions.
2. Add data-driven hoop tiers and catalog; verify 100 unique IDs and counts.
3. Integrate personal shot recruitment in one prototype mode, using existing timing/shot service.
4. Add inventory/equip integration without changing NPC income or slot unlock logic unnecessarily.
5. Implement upgrade UI and actual hoop model swap; verify old unlocked tiers remain selectable if included in prototype.
6. Add reveal FX and collection UI; prototype representative characters before authoring all 100 models.
7. Test persistence, invalid requests, duplicate events, full inventory, upgrades, odds normalization, zero-weight rarity exclusion, mobile readability, and 8 plots with up to 80 active NPCs.

Do not treat this document as proof of current implementation. Report what already exists, what changed, tests actually run, and remaining blockers. Do not automatically implement unrelated features. Keep all provisional balance values configurable and ask for design decisions only when they block a safe implementation.
