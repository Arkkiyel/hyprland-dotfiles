#!/usr/bin/env python3
"""Turn images into pink ASCII art for the terminal greeting.

  ascii.py                          browse the saved artwork and pick one
  ascii.py IMAGE NAME               create NAME.txt and NAME-large.txt
  ascii.py IMAGE NAME --apply       create them and use them right away
  ascii.py --use NAME               use artwork created earlier

In fish, the `ascii` command is a shortcut for this script.
"""

import argparse
import os
import re
import shutil
import subprocess
import sys
import termios
import tty
from pathlib import Path

from PIL import Image, ImageFilter

FOLDER = Path(__file__).resolve().parent
SIZES = {"": (54, 29), "-large": (75, 40)}  # maximum columns and rows
CHARACTERS = " .:-=+*#%@"  # dark to bright
WHITE, PINK, DARK_PINK, BLUE = (255, 246, 248), (255, 160, 200), (236, 92, 150), (170, 195, 250)

CELL = 8  # pixels sampled per character, in each direction
CHARACTER_RATIO = 0.53  # terminal characters are taller than wide

DEFAULT = "cachyos"  # the distribution logo, not a file
DEFAULT_MARKER = FOLDER / "use-default"  # read by fish_greeting

RESET = "\x1b[0m"
ANSI_CODE = re.compile(r"\x1b\[[0-9;]*m")


# --- Conversion ------------------------------------------------------------


def clamp(value, low=0.0, high=1.0):
    return max(low, min(high, value))


def blend(first, second, amount):
    return [a + (b - a) * amount for a, b in zip(first, second)]


def measure_cells(image, columns, rows):
    """Measure brightness, outlines and color of every visible character cell.

    Returns (column, row, tone, edge, saturation, rgb) tuples.
    """
    scaled = image.resize((columns * CELL, rows * CELL), Image.LANCZOS)
    rgb = scaled.convert("RGB")
    gray = rgb.convert("L")
    alpha = scaled.getchannel("A").load()
    smooth = rgb.filter(ImageFilter.MedianFilter(7)).load()
    blurred = gray.filter(ImageFilter.GaussianBlur(9)).load()
    sharp = gray.load()

    area = CELL * CELL
    cells = []
    for row in range(rows):
        for column in range(columns):
            pixels = [(column * CELL + x, row * CELL + y) for y in range(CELL) for x in range(CELL)]
            if sum(alpha[p] > 127 for p in pixels) < area / 2:
                continue  # transparent
            color = [sum(smooth[p][channel] for p in pixels) / area for channel in range(3)]
            saturation = max(color) - min(color)
            edge = sum(max(0, blurred[p] - sharp[p] - 6) for p in pixels) / area
            tone = 0.3 * color[0] + 0.59 * color[1] + 0.11 * color[2] - 0.9 * saturation
            cells.append((column, row, tone, edge, saturation, color))
    return cells


def pick_color(color, saturation, low, high):
    """White for neutral areas, pink for colorful ones, blue for bluish ones."""
    if color[2] > color[0] + 4:
        return BLUE
    if saturation <= high:
        return blend(WHITE, PINK, clamp((saturation - low) / ((high - low) or 1)))
    return blend(PINK, DARK_PINK, min(1, (saturation - high) / 45))


def convert(image, max_columns, max_rows, outline):
    """Return the image as colored ASCII art that fits the given size."""
    ratio = image.height / image.width * CHARACTER_RATIO
    columns = max(8, min(max_columns, int((max_rows + 0.99) / ratio)))
    rows = max(1, min(max_rows, round(columns * ratio)))

    cells = measure_cells(image, columns, rows)
    if not cells:
        sys.exit("The image is empty or fully transparent.")

    def percentile(field, fraction):
        return sorted(cell[field] for cell in cells)[int(len(cells) * fraction)]

    tone_low, tone_high = percentile(2, 0.05), percentile(2, 0.88)
    strong_edge = percentile(3, 0.9) or 1
    saturation_low, saturation_high = percentile(4, 0.12), percentile(4, 0.8)

    grid = [[" "] * columns for _ in range(rows)]
    for column, row, tone, edge, saturation, color in cells:
        level = 0.42 + 0.58 * clamp((tone - tone_low) / ((tone_high - tone_low) or 1))
        level = clamp(level - outline * 0.45 * clamp(edge / strong_edge - 0.12, high=1.6))
        character = CHARACTERS[min(9, int(level * 9.99))]
        if character == " ":
            continue
        shade = 0.72 + 0.28 * level
        ink = pick_color(color, saturation, saturation_low, saturation_high)
        red, green, blue = (min(255, int(channel * shade)) for channel in ink)
        grid[row][column] = f"\x1b[38;2;{red};{green};{blue}m{character}"
    return "\n".join("".join(line) + RESET for line in grid) + "\n"


# --- Saved artwork ---------------------------------------------------------


def artwork(name, large=False):
    """Path of saved artwork; artwork with a single size is used for both."""
    path = FOLDER / f"{name}-large.txt"
    return path if large and path.exists() else FOLDER / f"{name}.txt"


def use(name):
    if name == DEFAULT:
        DEFAULT_MARKER.touch()
        return
    if not artwork(name).exists():
        sys.exit(f"There is no {name}.txt in {FOLDER}")
    shutil.copy(artwork(name), FOLDER / "ascii.txt")
    shutil.copy(artwork(name, large=True), FOLDER / "ascii-large.txt")
    DEFAULT_MARKER.unlink(missing_ok=True)


def saved_names():
    stems = [path.stem for path in FOLDER.glob("*.txt")]
    return [DEFAULT] + sorted(stem for stem in stems if stem != "ascii" and not stem.endswith("-large"))


def is_used(name):
    if DEFAULT_MARKER.exists() or name == DEFAULT:
        return DEFAULT_MARKER.exists() and name == DEFAULT
    current = FOLDER / "ascii.txt"
    return current.exists() and current.read_bytes() == artwork(name).read_bytes()


# --- Browser ---------------------------------------------------------------


def visible_width(lines):
    return max((len(ANSI_CODE.sub("", line)) for line in lines), default=0)


def draw_page(names, index, default_page):
    """Show one entry in full screen."""
    name = names[index]
    columns, rows = os.get_terminal_size()
    if name == DEFAULT:
        content = default_page.replace("\n", "\r\n")
    else:
        lines = artwork(name, large=True).read_text().splitlines()
        if len(lines) > rows - 3 or visible_width(lines) > columns - 2:
            lines = artwork(name).read_text().splitlines()
        content = "".join(f"  {line}{RESET}\r\n" for line in lines[: rows - 3])

    status = "  (in use)" if is_used(name) else ""
    sys.stdout.write(
        f"\x1b[2J\x1b[H\x1b[?7l{content}\x1b[?7h"
        f"\x1b[{rows - 1};1H  \x1b[1;38;2;240;160;190m{name}{RESET}{status}  {index + 1}/{len(names)}"
        f"\x1b[{rows};1H  ← → browse   Enter use   q quit"
    )
    sys.stdout.flush()


def browse():
    names = saved_names()
    if not (sys.stdin.isatty() and sys.stdout.isatty()):
        print("\n".join(names))
        return

    command = ["fastfetch", "-c", "none", "--pipe", "false"]
    default_page = subprocess.run(command, capture_output=True, text=True).stdout
    index = next((i for i, name in enumerate(names) if is_used(name)), 0)
    chosen = None

    terminal = sys.stdin.fileno()
    previous_mode = termios.tcgetattr(terminal)
    try:
        tty.setcbreak(terminal)
        sys.stdout.write("\x1b[?1049h\x1b[?25l")  # separate screen, hidden cursor
        while True:
            draw_page(names, index, default_page)
            key = os.read(terminal, 8)
            if key in (b"\x1b[C", b"\x1bOC", b"\x1b[B", b"\x1bOB", b" "):
                index = (index + 1) % len(names)
            elif key in (b"\x1b[D", b"\x1bOD", b"\x1b[A", b"\x1bOA"):
                index = (index - 1) % len(names)
            elif key in (b"\n", b"\r"):
                chosen = names[index]
                break
            elif key in (b"q", b"Q", b"\x1b"):
                break
    except KeyboardInterrupt:
        pass
    finally:
        termios.tcsetattr(terminal, termios.TCSADRAIN, previous_mode)
        sys.stdout.write("\x1b[?25h\x1b[?1049l")
        sys.stdout.flush()

    if chosen:
        use(chosen)
        announce(chosen)


# --- Command line ----------------------------------------------------------


def announce(name):
    print(f"Now using {name}. Open a new terminal to see it.")


def create(image_path, name, outline, force):
    if not re.fullmatch(r"[A-Za-z0-9_-]+", name) or name in ("ascii", DEFAULT) or name.endswith("-large"):
        sys.exit("NAME may contain letters, digits, - and _, and cannot be 'ascii', 'cachyos' or end in '-large'.")
    targets = {suffix: FOLDER / f"{name}{suffix}.txt" for suffix in SIZES}
    if not force and any(path.exists() for path in targets.values()):
        sys.exit(f"{name} already exists. Choose another name or add --force.")
    try:
        image = Image.open(image_path).convert("RGBA")
    except (OSError, ValueError) as error:
        sys.exit(f"Could not open the image: {error}")

    results = {suffix: convert(image, *size, outline) for suffix, size in SIZES.items()}
    for suffix, text in results.items():
        targets[suffix].write_text(text)
        print("created:", targets[suffix])


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("image", nargs="?")
    parser.add_argument("name", nargs="?")
    parser.add_argument("--apply", action="store_true", help="use the new artwork right away")
    parser.add_argument("--use", metavar="NAME", help="use artwork created earlier")
    parser.add_argument("--browse", action="store_true", help="browse the saved artwork (default)")
    parser.add_argument("--outline", type=float, default=1.5, help="strength of the outlines (default: 1.5)")
    parser.add_argument("--force", action="store_true", help="overwrite existing artwork")
    options = parser.parse_args()

    if options.use:
        use(options.use)
        announce(options.use)
    elif options.browse or not options.image:
        browse()
    elif not options.name:
        parser.error("both IMAGE and NAME are required")
    else:
        create(options.image, options.name, options.outline, options.force)
        if options.apply:
            use(options.name)
            announce(options.name)


if __name__ == "__main__":
    main()
