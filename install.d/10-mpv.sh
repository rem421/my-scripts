#!/usr/bin/env bash
# Moduł: mpv (Chinna95P/mpv-anime-build + optymalizacja thumbfast pod Wayland/vo=gpu-next)
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

MPV_DIR="$HOME/.config/mpv"
MPV_REPO="https://github.com/Chinna95P/mpv-anime-build.git"

log "[mpv] Instalacja/aktualizacja mpv-anime-build..."
if [ -d "$MPV_DIR/.git" ]; then
    run git -C "$MPV_DIR" pull --ff-only || warn "Nie udało się wykonać fast-forward pull dla $MPV_DIR (zostawiam lokalną wersję)."
else
    if [ -d "$MPV_DIR" ]; then
        run rm -rf "$MPV_DIR"
    fi
    run git clone --depth 1 "$MPV_REPO" "$MPV_DIR"
fi

# Optymalizacja thumbfast pod Linux/Wayland/NVIDIA (vo=gpu-next + disable-cursor-plane):
# 1. Przenosi pliki tymczasowe (.bgra + socket) do RAM (/dev/shm zamiast ext4 /tmp).
# 2. Zmniejsza rozmiar surowej tekstury BGRA (220x220 * scale_factor=1.5 -> ~330px wizualnie, 2.5x mniej uploadu).
# 3. Dodaje throttle (~30 Hz + trailing snap) na przesuwanie overlay-add w thumbfast.lua,
#    żeby mysz 1000 Hz nie zalewała kolejki Vulkan przy przesuwaniu po timelinie.
THUMBFAST_CONF="$MPV_DIR/script-opts/thumbfast.conf"
THUMBFAST_LUA="$MPV_DIR/scripts/thumbfast.lua"
UOSC_CURSOR_LUA="$MPV_DIR/scripts/uosc/lib/cursor.lua"

if [ "$DRY_RUN" = "true" ]; then
    printf '[DRY-RUN] optimize %s (/dev/shm, 220x220, scale_factor=1.5)\n' "$THUMBFAST_CONF"
    printf '[DRY-RUN] patch %s (30 Hz overlay-add reposition throttle)\n' "$THUMBFAST_LUA"
    printf '[DRY-RUN] patch %s (disable 24fps fake overlay-add software pointer)\n' "$UOSC_CURSOR_LUA"
else
    if [ -f "$THUMBFAST_CONF" ]; then
        log "[mpv] Optymalizacja script-opts/thumbfast.conf (/dev/shm, 220x220, scale_factor=1.5)..."
        python3 - "$THUMBFAST_CONF" <<'PY'
import re, sys
from pathlib import Path

path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
newline = "\r\n" if "\r\n" in text else "\n"
lines = text.splitlines()

overrides = {
    "socket": "/dev/shm/thumbfast",
    "thumbnail": "/dev/shm/thumbfast.out",
    "max_height": "220",
    "max_width": "220",
    "scale_factor": "1.5",
}
seen = set()
out = []
for line in lines:
    m = re.match(r"^([a-zA-Z0-9_]+)\s*=", line)
    if m and m.group(1) in overrides:
        key = m.group(1)
        out.append(f"{key}={overrides[key]}")
        seen.add(key)
    else:
        out.append(line)

for key, val in overrides.items():
    if key not in seen:
        out.append(f"{key}={val}")

path.write_text(newline.join(out) + newline, encoding="utf-8")
PY
        ok "[mpv] Zaktualizowano $THUMBFAST_CONF."
    fi

    if [ -f "$THUMBFAST_LUA" ]; then
        log "[mpv] Nakładanie throttle na overlay-add w scripts/thumbfast.lua..."
        python3 - "$THUMBFAST_LUA" <<'PY'
import sys
from pathlib import Path

path = Path(sys.argv[1])
raw = path.read_text(encoding="utf-8")
nl = "\r\n" if "\r\n" in raw else "\n"
MARKER = "-- rem-nixos: throttle overlay-add"

if MARKER in raw:
    print("[OK]   thumbfast.lua już zawiera patch throttle overlay-add.")
    sys.exit(0)

text = raw.replace("\r\n", "\n")

old_draw_anchor = """local function draw(w, h, script)
    if not w or not show_thumbnail then return end"""

new_draw_anchor = """-- rem-nixos: throttle overlay-add reposition calls to ~30 Hz (prevents vo=gpu-next/Vulkan cursor lag)
local draw_min_interval = 1/30
local last_draw_time = 0
local draw_timer = nil

local function draw(w, h, script)
    if draw_timer then draw_timer:kill() end
    if not w or not show_thumbnail then return end
    last_draw_time = mp.get_time()"""

old_clear_anchor = """local function clear()
    file_timer:kill()
    seek_timer:kill()"""

new_clear_anchor = """local function clear()
    file_timer:kill()
    seek_timer:kill()
    if draw_timer then draw_timer:kill() end
    last_draw_time = 0"""

old_thumb_block = """    if last_x ~= x or last_y ~= y or not show_thumbnail then
        show_thumbnail = true
        last_x, last_y = x, y
        draw(real_w, real_h, script)
    end"""

new_thumb_block = """    if last_x ~= x or last_y ~= y or not show_thumbnail then
        local first_show = not show_thumbnail
        show_thumbnail = true
        last_x, last_y = x, y
        local now = mp.get_time()
        local elapsed = now - last_draw_time
        if first_show or elapsed >= draw_min_interval then
            draw(real_w, real_h, script)
        elseif real_w then
            if not draw_timer then
                draw_timer = mp.add_timeout(draw_min_interval, function()
                    draw(real_w, real_h, script_name)
                end)
                draw_timer:kill()
            end
            if not draw_timer:is_enabled() then
                draw_timer.timeout = math.max(0.005, draw_min_interval - elapsed)
                draw_timer:resume()
            end
        end
    end"""

for label, needle in [
    ("draw", old_draw_anchor),
    ("clear", old_clear_anchor),
    ("thumb", old_thumb_block),
]:
    if needle not in text:
        print(f"[WARN] Nie znaleziono kotwicy '{label}' w {path} — pomijam patch.", file=sys.stderr)
        sys.exit(0)

text = text.replace(old_draw_anchor, new_draw_anchor, 1)
text = text.replace(old_clear_anchor, new_clear_anchor, 1)
text = text.replace(old_thumb_block, new_thumb_block, 1)

path.write_text(text.replace("\n", nl), encoding="utf-8")
print(f"[OK]   Nałożono patch throttle overlay-add na {path}.")
PY
    fi

    if [ -f "$UOSC_CURSOR_LUA" ]; then
        log "[mpv] Wyłączanie fałszywego kursora overlay-add w scripts/uosc/lib/cursor.lua..."
        python3 - "$UOSC_CURSOR_LUA" <<'PY'
import re, sys
from pathlib import Path

path = Path(sys.argv[1])
raw = path.read_text(encoding="utf-8")
MARKER = "-- rem-nixos: keep native Wayland cursor"

# Napraw ewentualny błędny wcześniejszy patch na linii `function cursor:load_system_pointer()`
bad_pattern = re.compile(
    r"function\s+-- rem-nixos: keep native Wayland cursor[^\n]*\n--\s*cursor:load_system_pointer\(\)"
)
if bad_pattern.search(raw):
    raw = bad_pattern.sub("function cursor:load_system_pointer()", raw, count=1)

if MARKER in raw:
    path.write_text(raw, encoding="utf-8")
    print("[OK]   uosc/lib/cursor.lua już używa natywnego kursora systemowego.")
    sys.exit(0)

call_pattern = re.compile(r"(?m)^cursor:load_system_pointer\(\)\s*$")
if not call_pattern.search(raw):
    print(f"[WARN] Nie znaleziono wywołania cursor:load_system_pointer() w {path} — pomijam patch.", file=sys.stderr)
    sys.exit(0)

patched = call_pattern.sub(
    f"{MARKER} (avoid 24fps overlay-add software pointer lag)\n-- cursor:load_system_pointer()",
    raw,
    count=1,
)
path.write_text(patched, encoding="utf-8")
print(f"[OK]   Wyłączono fałszywy kursor overlay-add w {path}.")
PY
    fi
fi

ok "[mpv] Gotowe."
