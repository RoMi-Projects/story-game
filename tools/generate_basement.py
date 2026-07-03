"""Generate the basement maze: wall bytes, trap nodes, trash nodes.

The maze is drawn as ASCII (cols 1..18, rows 1..9):
  '.' floor   '#' mouse trap (maze wall)   '1'-'6' trash piece (blocks its cell)
  'S' supply trap (pickable, looks identical)
BFS from the spawn cell verifies every floor cell is walkable from the
entrance and every trash piece / supply trap can be reached from an adjacent
floor cell. Exits non-zero when the maze is broken.
"""
import struct
import sys
from collections import deque

WALL = (0, 0)
DOOR_SMALL = (9, 0)
COLS = 20
BOTTOM = 10
ENTRANCE_COL = 16
SPAWN = (16, 1)

MAZE = [
    "..................",  # row 1
    ".####.#####.##.#..",  # row 2
    ".#.1#.#...#..#.#..",  # row 3
    ".#..#.#.2.####.#S.",  # row 4
    ".#.##.##.....#....",  # row 5
    ".....S....##.#.##.",  # row 6
    ".###.####.3#.#..#.",  # row 7
    ".S4#.....S##...5#.",  # row 8
    "...S..S.6.....##..",  # row 9
]


def cell_kind(col, row):
    return MAZE[row - 1][col - 1]


def cells_of(kinds):
    found = []
    for row in range(1, 10):
        for col in range(1, 19):
            if cell_kind(col, row) in kinds:
                found.append((col, row))
    return found


def verify():
    blocked = set(cells_of("#S123456"))
    reachable = {SPAWN}
    frontier = deque([SPAWN])
    while frontier:
        col, row = frontier.popleft()
        for dc, dr in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nxt = (col + dc, row + dr)
            if not (1 <= nxt[0] <= 18 and 1 <= nxt[1] <= 9):
                continue
            if nxt in blocked or nxt in reachable:
                continue
            reachable.add(nxt)
            frontier.append(nxt)
    stranded = [c for c in cells_of(".") if c not in reachable]
    if stranded:
        sys.exit("unreachable floor cells: %s" % stranded)
    unreachable_goals = []
    for col, row in cells_of("S123456"):
        neighbours = [(col + 1, row), (col - 1, row), (col, row + 1), (col, row - 1)]
        if not any(n in reachable for n in neighbours):
            unreachable_goals.append((col, row))
    if unreachable_goals:
        sys.exit("goals with no adjacent floor: %s" % unreachable_goals)
    print("maze ok: %d floor, %d traps, %d supply, %d trash"
          % (len(cells_of(".")), len(cells_of("#")), len(cells_of("S")),
             len(cells_of("123456"))))


def wall_bytes():
    cells = []
    for x in range(COLS):
        cells.append((x, 0, DOOR_SMALL if x == ENTRANCE_COL else WALL))
    for x in range(COLS):
        cells.append((x, BOTTOM, WALL))
    for y in range(1, BOTTOM):
        cells.append((0, y, WALL))
        cells.append((19, y, WALL))
    data = struct.pack("<H", 0)
    for (x, y, atlas) in cells:
        data += struct.pack("<hhhhhh", x, y, 0, atlas[0], atlas[1], 0)
    return "PackedByteArray(" + ", ".join(str(b) for b in data) + ")"


def centre(col, row):
    return col * 16 + 8, row * 16 + 8


def trap_nodes():
    lines = []
    for index, (col, row) in enumerate(cells_of("#S"), start=1):
        x, y = centre(col, row)
        lines.append('[node name="Trap%d" parent="." instance=ExtResource("6")]' % index)
        lines.append("position = Vector2(%d, %d)" % (x, y))
        if cell_kind(col, row) == "S":
            lines.append("pickable = true")
        lines.append("")
    return "\n".join(lines)


def trash_nodes():
    textures = {"1": "9", "2": "10", "3": "11", "4": "12", "5": "13", "6": "9"}
    lines = []
    for col, row in cells_of("123456"):
        piece = cell_kind(col, row)
        x, y = centre(col, row)
        lines.append('[node name="TrashPiece%s" parent="." instance=ExtResource("7")]' % piece)
        lines.append("position = Vector2(%d, %d)" % (x, y))
        lines.append('texture = ExtResource("%s")' % textures[piece])
        lines.append('piece_id = "basement_%s"' % piece)
        lines.append("")
    return "\n".join(lines)


verify()
print()
print("WALLS:", wall_bytes())
print()
print(trap_nodes())
print(trash_nodes())
