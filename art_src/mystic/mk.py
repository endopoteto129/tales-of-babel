"""mk.py <id> : writes p_<id>.txt (Codex prompt for a 16-pose mystic arte sheet)."""
import sys
ID = sys.argv[1]
INFO = {
 'ren': ('Ren, a young swordsman (the hero)', 'sword', 'Fire. "Guren Tensen-zan": blazing dash slashes left-right, rising slash, leaps high and drives the sword down in a pillar of crimson fire'),
 'angie': ('Angie, a young girl mage', 'staff / magic book', 'Thunder. "Indignation": floats up, raises her hand, calls down lightning, both arms up for the final judgement bolt'),
 'sona': ('Sona, a gunner girl', 'pistols', 'Wind. "Astral Zero Shot": dashes, fires from three angles in mid-air spins, final charged shot'),
 'jin': ('Jin, a swift swordsman', 'katana', 'Ice. "Gekka Senjin Issen": blinks around the enemy slicing many times, final iai draw'),
 'john': ('John, a big brawler', 'fists', 'Earth. "Haou Tenchi Houken": rush of punches, uppercut, somersault, ground-smash'),
 'boss_nene': ('Nene, a female dual-blade assassin boss', 'twin blades', 'phantom spinning dance of twin blades, final crossing slash'),
 'boss_val': ('Val, a commanding magic-user boss', 'magic', 'levitates, conjures a great judgement sigil, arms raised'),
 'boss_zone': ('Zone, a military gunner boss', 'rifle / guns', 'tactical barrage from several positions, final aimed shot'),
 'boss_shasta': ('Shasta, a young king swordsman boss', 'royal sword', 'radiant sword dance, rising slash, final heavenly overhead strike'),
}
who, weapon, move = INFO[ID]
open(f'p_{ID}.txt', 'w', encoding='utf-8').write(f"""Create ONE new image file and save it as art_src/mystic/raw_{ID}.png (PNG, about 1024x1024).

Reference image attached: the battle sprite sheet of {who} (pixel art, shown at 4x on a magenta background).
Draw the SAME character (same face, hair, outfit, colours, {weapon}) in the SAME pixel-art style, but a bit larger and more detailed,
performing a flashy special finishing move ("mystic arte"): {move}.

Layout (very important):
- A 4 x 4 grid of 16 equal square cells, read left-to-right, top-to-bottom = frames 0..15.
- Flat pure magenta background (#FF00FF) everywhere, no grid lines, no text, no numbers, no shadows on the ground, no effects that touch the cell edges.
- ONE full-body figure per cell, centred, the whole figure inside its cell with margin, all figures at the same scale (standing height about 60% of the cell).
- The character faces RIGHT in every frame.
- Crisp pixel art with a dark outline, limited palette, no anti-aliasing blur, no gradients on the background.

Frames:
0 ready stance, 1 crouch to dash, 2 dash forward, 3 first strike, 4 second strike (other direction), 5 third strike,
6 spinning strike, 7 fourth strike, 8 crouch to jump, 9 leap up, 10 mid-air spin / wind-up at the top, 11 diving down attack,
12 landing impact (crouched, weapon down), 13-15 victory finishing pose (13 standing up, 14 the pose, 15 the pose with a small cape/hair flutter).
Small effect accents (sparks, a short slash arc) may be drawn on the figure, but keep them inside the cell.
Only write that one file. Do not modify anything else.
""")
print('ok', ID)
