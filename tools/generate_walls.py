"""Print the wall TileMapLayer byte arrays for house/garden/bedroom.

Paste the printed PackedByteArray into the scene's `tile_map_data`. The cell
format is a 2-byte header then 12 bytes per cell (6 little-endian int16:
x, y, source_id, atlas_x, atlas_y, alternative).
"""
import struct

WALL = (0, 0)
WINDOW = (1, 0)
PORTRAIT = (2, 0)
FENCE = (3, 0)
DOOR_LEFT = (7, 0)
DOOR_RIGHT = (8, 0)
DOOR_SMALL = (9, 0)
DOOR_CLOSED = (10, 0)

COLS = 20      # 0..19
TOP = 0
BOTTOM = 10    # y 160-176

def border(top, bottom, sides, overrides=None):
    overrides = overrides or {}
    cells = []
    for x in range(COLS):
        cells.append((x, TOP, overrides.get((x, TOP), top)))
    for x in range(COLS):
        cells.append((x, BOTTOM, overrides.get((x, BOTTOM), bottom)))
    for y in range(1, BOTTOM):
        cells.append((0, y, overrides.get((0, y), sides)))
        cells.append((19, y, overrides.get((19, y), sides)))
    return cells

def encode(cells):
    data = struct.pack('<H', 0)  # 2-byte format header
    for (x, y, atlas) in cells:
        data += struct.pack('<hhhhhh', x, y, 0, atlas[0], atlas[1], 0)
    return list(data)

def literal(cells):
    return "PackedByteArray(" + ", ".join(str(b) for b in encode(cells)) + ")"

# House: windows/portrait in the top wall, the garden doorway in the bottom
# wall, the narrow bedroom doorway at the bottom of the left wall, and the
# narrow basement doorway in the bottom wall's right half.
house = border(WALL, WALL, WALL, {
    (6, TOP): WINDOW, (10, TOP): PORTRAIT, (14, TOP): WINDOW,
    (2, BOTTOM): DOOR_LEFT, (3, BOTTOM): DOOR_RIGHT,
    (0, 9): DOOR_SMALL,
    (16, BOTTOM): DOOR_SMALL,
})
# Garden: the house's south wall (with its doorway) runs along the north edge;
# fences everywhere else, with a gate in the south fence leading out to the road.
garden = border(WALL, FENCE, FENCE, {
    (9, TOP): DOOR_LEFT, (10, TOP): DOOR_RIGHT,
    (9, BOTTOM): DOOR_LEFT, (10, BOTTOM): DOOR_RIGHT,
})
# Road: a fenced strip whose only opening is the gate in the north fence back up
# to the garden; the road itself runs off both sides for the passing cars.
road = border(FENCE, FENCE, FENCE, {
    (9, TOP): DOOR_LEFT, (10, TOP): DOOR_RIGHT,
})
# Bedroom: a window in the top wall, the narrow doorway back to the living room
# at the bottom of the right wall.
bedroom = border(WALL, WALL, WALL, {
    (10, TOP): WINDOW,
    (19, 9): DOOR_SMALL,
})
# Second floor: a walled landing whose only exit is the down-stairs (a floor
# object, not a wall opening). Three locked rooms are shut doors baked into the
# walls: the office on the left, the bathroom up top, the guest room on the
# right; a window on each side of the bathroom for light.
second_floor = border(WALL, WALL, WALL, {
    (6, TOP): WINDOW, (10, TOP): DOOR_CLOSED, (14, TOP): WINDOW,
    (0, 5): DOOR_CLOSED,
    (19, 5): DOOR_CLOSED,
})

print("HOUSE cells:", len(house))
print(literal(house))
print()
print("GARDEN cells:", len(garden))
print(literal(garden))
print()
print("BEDROOM cells:", len(bedroom))
print(literal(bedroom))
print()
print("ROAD cells:", len(road))
print(literal(road))
print()
print("SECOND_FLOOR cells:", len(second_floor))
print(literal(second_floor))
