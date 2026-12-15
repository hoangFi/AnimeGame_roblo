"""Prompt GPT cho bo asset UI hub v6 (kieu simulator roll: nut hub, nut ben, thanh duoi, lucky drop, hieu ung roll hiem, the shop)."""
import json
from pathlib import Path
BASE = ("Original game UI icon set for a Roblox anime-basketball rolling simulator. STYLE (very important): clean SIMPLE mobile-game HUD icons. "
        "ONE single object per icon with a bold, simple, instantly readable silhouette and minimal detail (3-4 main colors per icon). "
        "Smooth soft gradient shading like a clean soft-3D vector render, MATTE finish. "
        "STRICTLY NO glossy shine, NO plastic or glass look, NO crystal facets, NO bevels, NO specular streaks, NO busy sparkles (at most one tiny white sparkle on a few items), "
        "NO extra props or scenes around the object. A medium dark outline around each icon. Looks good at 48 pixels. "
        "Do NOT copy icons from any existing game; design our own basketball-themed versions. ")
MAG = ("Layout: {grid} grid on a SQUARE canvas, every item centered in its own cell with generous empty spacing so items never touch or overlap. "
       "Background is ONE flat solid pure magenta color #FF00FF everywhere (no gradient, no floor, no shadow on the background, no cell borders). "
       "No text, no letters, no numbers, no watermark. Items: ")
P = {
 'nav_icons': BASE + MAG.format(grid='3 columns x 2 rows') +
   "1) simple golden trophy cup (Hub); 2) simple blue house shape (Home); "
   "3) simple green cube-shaped crate (Shop); 4) small red-and-white desk calendar (Daily rewards); "
   "5) simple grey gear (Settings); 6) simple purple chat bubble (Codes).",
 'side_tiles': BASE + MAG.format(grid='3 columns x 2 rows') +
   "six rounded-square button TILES with a soft vertical color gradient and a dark outline, one simple chunky icon centered on each tile: 1) rainbow-gradient tile with a red shopping basket; "
   "2) crimson tile with a red-and-white basketball with a circular arrow (Rebirth); 3) blue tile with a closed blue book (Index); "
   "4) orange tile with a basketball jersey (Team); 5) purple tile with a rolled scroll (Quests); 6) pink tile with a gift box (Gifts).",
 'bottom_bar': BASE + MAG.format(grid='3 columns x 2 rows') +
   "1) simple blue sports duffel bag (Backpack); 2) dark navy hexagon badge with a big plain white circular two-arrow refresh symbol in the middle (ROLL button, biggest item); "
   "3) simple chunky green up arrow (Upgrades); 4) orange basketball with a white play triangle (Auto roll); 5) orange basketball with a yellow lightning bolt (Quick roll); "
   "6) simple green potion bottle (Boosts).",
 'lucky_drops': BASE + MAG.format(grid='4 columns x 2 rows') +
   "eight small simple pickups that rain down from the sky after a lucky roll, flat-ish and readable when tiny: 1) green four-leaf clover with rounded heart-shaped leaves; 2) light-blue snowflake; 3) smooth purple rounded gem; "
   "4) rounded gold star; 5) gold coin with a basketball emblem; 6) small green cash bundle; 7) pink heart; 8) rainbow-swirl round orb.",
 'multiplier_clovers': BASE + MAG.format(grid='3 columns x 2 rows') +
   "six simple scalloped flower-shaped BADGES (8 rounded bumps around the edge) seen straight-on, flat solid color with a slightly darker rim and a dark outline, "
   "smooth empty center (text will be added later): 1) green; 2) purple; 3) gold-yellow; 4) red; 5) blue; 6) rainbow gradient. No glow.",
 'rare_frames': BASE + MAG.format(grid='3 columns x 2 rows') +
   "six simple HEXAGON frames used behind a rolled character: a medium-thick smooth hexagon ring in one solid color with a soft gradient and dark outline, no facets, "
   "the INSIDE of each hexagon is empty and filled with the same flat magenta background. Colors: 1) silver-grey; 2) green; 3) blue; 4) purple; 5) gold; 6) red.",
 'reveal_fx': ("Original VFX texture sheet for a Roblox game, used as particle and glow textures. Layout: 3 columns x 2 rows grid on a SQUARE canvas, every element centered in its own cell with empty spacing. "
   "Background is ONE flat solid pure black #000000 everywhere. White and very light colors only on black so they work additively. No text. Elements: "
   "1) radial light-ray burst with 16 sharp rays fading outward (god rays); 2) soft round glow orb fading to black; 3) crisp four-point sparkle star with a small glow; "
   "4) thin bright shockwave ring; 5) swirling magic dust spiral of tiny dots; 6) white sunburst with wide alternating rays like a promo badge backdrop."),
 'shop_passes': BASE + MAG.format(grid='3 columns x 2 rows') +
   "six shop gamepass icons: 1) two orange basketballs side by side (Double Roll); 2) simple golden crown (VIP); "
   "3) big soft green four-leaf clover with rounded heart leaves (Luck pass); 4) simple green cash stack (Cash boost); 5) simple silver stopwatch (Roll speed); "
   "6) simple rainbow-colored prism (More traits).",
 'shop_items': BASE + MAG.format(grid='3 columns x 2 rows') +
   "six shop consumable icons: 1) soft sky-blue four-leaf clover with rounded heart leaves (Jackpot spin); 2) soft pink four-leaf clover (Mega jackpot); "
   "3) smooth blue orb (Weather totem); 4) smooth purple orb (Rare totem); "
   "5) smooth golden orb with two small white wings (Heavenly totem); 6) simple wooden treasure chest (Group chest).",
}
out = {k: {'body': v} for k, v in P.items()}
Path(__file__).with_name('hub_v6_prompts.json').write_text(json.dumps(out, ensure_ascii=False), encoding='utf-8')
for k, v in P.items():
    Path(__file__).with_name(k + '.txt').write_text(v, encoding='utf-8')
print(len(out))
