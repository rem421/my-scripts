#!/usr/bin/env bash
set -euo pipefail

FASTFETCH_JSON="$HOME/.config/fastfetch/ryoku-colors.json"
RYOKU_COLORS_JSON="$HOME/.cache/ryoku/colors.json"
RYOKU_SHELL_JSON="$HOME/.config/ryoku/shell.json"
MPV_CONFIG_FILE="$HOME/.config/mpv/script-opts/uosc.conf"
MPV_MAIN_CONF="$HOME/.config/mpv/mpv.conf"
OBSIDIAN_CONFIG="$HOME/.config/obsidian/obsidian.json"
OBSIDIAN_SNIPPET_NAME="ryoku-colors"

# Funkcja zamieniająca format "R;G;B" z Ryoku na format "RRGGBB" HEX dla UOSC
rgb_to_hex() {
    local r g b
    IFS=';' read -r r g b <<< "$1"
    printf "%02x%02x%02x" "$r" "$g" "$b"
}

# Funkcja zamieniająca "#RRGGBB" na "H S% L%" dla zmiennych akcentu Obsidiana
hex_to_hsl() {
    local hex="${1#\#}"
    local r=$((16#${hex:0:2}))
    local g=$((16#${hex:2:2}))
    local b=$((16#${hex:4:2}))
    awk -v r="$r" -v g="$g" -v b="$b" 'BEGIN {
        r /= 255; g /= 255; b /= 255;
        max = (r > g ? (r > b ? r : b) : (g > b ? g : b));
        min = (r < g ? (r < b ? r : b) : (g < b ? g : b));
        d = max - min;
        l = (max + min) / 2;
        if (d == 0) {
            h = 0; s = 0;
        } else {
            s = (l > 0.5) ? d / (2 - max - min) : d / (max + min);
            if (max == r)      h = (g - b) / d + (g < b ? 6 : 0);
            else if (max == g) h = (b - r) / d + 2;
            else               h = (r - g) / d + 4;
            h *= 60;
        }
        printf "%.0f %.0f%% %.0f%%\n", h, s * 100, l * 100;
    }'
}

sync_mpv() {
    if [ ! -d "$(dirname "$MPV_CONFIG_FILE")" ]; then
        echo "Ostrzeżenie: Brak katalogu konfiguracji MPV — pomijam MPV."
        return 0
    fi

    local fg fg_text bg bg_text border curtain success error match_col new_colors
    if [ -f "$RYOKU_COLORS_JSON" ]; then
        # Pełna paleta Material You z Ryoku (1:1 z Kitty, Obsidianem i paskiem Ryoku)
        fg=$(jq -r '.primary // "#d9b9ff"' "$RYOKU_COLORS_JSON" | tr -d '#')
        fg_text=$(jq -r '.onPrimary // .surface // "#16121b"' "$RYOKU_COLORS_JSON" | tr -d '#')
        bg=$(jq -r '.surface // .background // "#16121b"' "$RYOKU_COLORS_JSON" | tr -d '#')
        bg_text=$(jq -r '.onSurface // .foreground // "#e9dfed"' "$RYOKU_COLORS_JSON" | tr -d '#')
        border=$(jq -r '.outlineVariant // .surfaceVariant // "#4c4354"' "$RYOKU_COLORS_JSON" | tr -d '#')
        curtain=$(jq -r '.surfaceContainerLowest // .surface // "#110c16"' "$RYOKU_COLORS_JSON" | tr -d '#')
        success=$(jq -r '.tertiary // .primary // "#ffb77c"' "$RYOKU_COLORS_JSON" | tr -d '#')
        error=$(jq -r '.error // "#ffb4ab"' "$RYOKU_COLORS_JSON" | tr -d '#')
        match_col="$success"
        new_colors="color=foreground=$fg,foreground_text=$fg_text,background=$bg,background_text=$bg_text,window_border=$border,curtain=$curtain,success=$success,error=$error,match=$match_col,heatmap=$fg"
    elif [ -f "$FASTFETCH_JSON" ]; then
        fg=$(rgb_to_hex "$(jq -r '.keys' "$FASTFETCH_JSON")")
        fg_text="16121b"
        bg=$(rgb_to_hex "$(jq -r '.rule' "$FASTFETCH_JSON")")
        bg_text=$(rgb_to_hex "$(jq -r '.title' "$FASTFETCH_JSON")")
        success=$(rgb_to_hex "$(jq -r '.percent.green' "$FASTFETCH_JSON")")
        error=$(rgb_to_hex "$(jq -r '.percent.red' "$FASTFETCH_JSON")")
        new_colors="color=foreground=$fg,foreground_text=$fg_text,background=$bg,background_text=$bg_text,curtain=$bg,success=$success,error=$error"
    else
        echo "Ostrzeżenie: Nie znaleziono plików z kolorami Ryoku — pomijam MPV."
        return 0
    fi

    if [ -f "$MPV_CONFIG_FILE" ] && grep -q "^color=" "$MPV_CONFIG_FILE"; then
        sed -i "s/^color=.*/$new_colors/" "$MPV_CONFIG_FILE"
    else
        echo "$new_colors" >> "$MPV_CONFIG_FILE"
    fi

    # Synchronizuj czcionkę UI MPV (uosc + OSD) z aktywną czcionką Ryoku
    local ryoku_font=""
    if [ -f "$RYOKU_SHELL_JSON" ] && [ -f "$MPV_MAIN_CONF" ]; then
        ryoku_font=$(jq -r '.fontFamily // empty' "$RYOKU_SHELL_JSON" 2>/dev/null || true)
        if [ -n "$ryoku_font" ]; then
            if grep -q "^osd-font=" "$MPV_MAIN_CONF"; then
                sed -i "s|^osd-font=.*|osd-font=\"$ryoku_font\"|" "$MPV_MAIN_CONF"
            else
                echo "osd-font=\"$ryoku_font\"" >> "$MPV_MAIN_CONF"
            fi
        fi
    fi

    # Live-reload kolorów i czcionki we wszystkich aktualnie otwartych oknach MPV przez IPC
    local color_val="${new_colors#color=}"
    if command -v python3 >/dev/null 2>&1; then
        python3 - "$color_val" "$ryoku_font" <<'PY' || true
import glob, json, os, socket, sys

color_val, ryoku_font = sys.argv[1], sys.argv[2]
candidates = glob.glob("/tmp/mpvSockets/*") + glob.glob("/tmp/mpv_socket_*") + ["/tmp/mpvsocket"]
seen = set()
reloaded = 0

for path in candidates:
    real = os.path.realpath(path)
    if real in seen or not os.path.exists(real):
        continue
    seen.add(real)
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(0.25)
    try:
        s.connect(real)
        cmds = [
            {"command": ["change-list", "script-opts", "append", f"uosc-color={color_val}"]},
        ]
        if ryoku_font:
            cmds.append({"command": ["set_property", "osd-font", ryoku_font]})
        payload = "".join(json.dumps(c) + "\n" for c in cmds).encode("utf-8")
        s.sendall(payload)
        reloaded += 1
    except OSError:
        pass
    finally:
        s.close()

if reloaded:
    print(f"Live-reload kolorów wysłany do otwartych okien MPV: {reloaded}.")
PY
    fi

    echo "Sukces! Kolory i czcionka UOSC (MPV) zsynchronizowane z obecnym motywem Ryoku."
}

sync_obsidian() {
    if [ ! -f "$RYOKU_COLORS_JSON" ]; then
        echo "Ostrzeżenie: Nie znaleziono pełnej palety Ryoku ($RYOKU_COLORS_JSON) — pomijam Obsidiana."
        return 0
    fi
    if [ ! -f "$OBSIDIAN_CONFIG" ]; then
        echo "Ostrzeżenie: Nie znaleziono konfiguracji Obsidiana ($OBSIDIAN_CONFIG) — pomijam Obsidiana."
        return 0
    fi

    local surface sc_lowest sc_low sc_default sc_high sc_highest
    local outline outline_variant on_surface on_surface_variant
    local primary on_primary primary_container secondary tertiary error_col
    local accent_h accent_s accent_l

    surface=$(jq -r '.surface // .background' "$RYOKU_COLORS_JSON")
    sc_lowest=$(jq -r '.surfaceContainerLowest // .surface // .background' "$RYOKU_COLORS_JSON")
    sc_low=$(jq -r '.surfaceContainerLow // .surface // .background' "$RYOKU_COLORS_JSON")
    sc_default=$(jq -r '.surfaceContainer // .surfaceContainerLow // .surface' "$RYOKU_COLORS_JSON")
    sc_high=$(jq -r '.surfaceContainerHigh // .surfaceContainer // .surface' "$RYOKU_COLORS_JSON")
    sc_highest=$(jq -r '.surfaceContainerHighest // .surfaceContainerHigh // .surface' "$RYOKU_COLORS_JSON")
    outline=$(jq -r '.outline // .onSurfaceVariant' "$RYOKU_COLORS_JSON")
    outline_variant=$(jq -r '.outlineVariant // .surfaceVariant // .surfaceContainerHighest' "$RYOKU_COLORS_JSON")
    on_surface=$(jq -r '.onSurface // .foreground' "$RYOKU_COLORS_JSON")
    on_surface_variant=$(jq -r '.onSurfaceVariant // .outline' "$RYOKU_COLORS_JSON")
    primary=$(jq -r '.primary' "$RYOKU_COLORS_JSON")
    on_primary=$(jq -r '.onPrimary // .surface' "$RYOKU_COLORS_JSON")
    primary_container=$(jq -r '.primaryContainer // .primary' "$RYOKU_COLORS_JSON")
    secondary=$(jq -r '.secondary // .primary' "$RYOKU_COLORS_JSON")
    tertiary=$(jq -r '.tertiary // .primary' "$RYOKU_COLORS_JSON")
    error_col=$(jq -r '.error // "#ffb4ab"' "$RYOKU_COLORS_JSON")

    read -r accent_h accent_s accent_l <<< "$(hex_to_hsl "$primary")"

    local css_content
    css_content=$(cat <<EOF
/* Auto-generated by update-colors.sh from Ryoku Material You palette */
/* Specyficzność (0,5,1) przebija linuksowy blok Adwaita z końca Cupertino/theme.css */
body.theme-dark.theme-dark.theme-dark.theme-dark.theme-dark,
body.theme-light.theme-light.theme-light.theme-light.theme-light {
  /* 1:1 z tłem terminala Kitty (czyste surface / surfaceContainer* z Ryoku) */
  --ryoku-bg-primary: ${surface};
  --ryoku-bg-primary-alt: ${sc_low};
  --ryoku-bg-secondary: ${sc_low};
  --ryoku-bg-secondary-alt: ${sc_lowest};
  --ryoku-bg-container: ${sc_default};
  --ryoku-bg-container-high: ${sc_high};
  --ryoku-bg-container-highest: ${sc_highest};

  /* Base color ramp (used by Obsidian core & Cupertino) */
  --color-base-00: var(--ryoku-bg-primary);
  --color-base-05: var(--ryoku-bg-secondary-alt);
  --color-base-10: var(--ryoku-bg-primary-alt);
  --color-base-20: var(--ryoku-bg-container);
  --color-base-25: var(--ryoku-bg-container-high);
  --color-base-30: var(--ryoku-bg-container-highest);
  --color-base-35: ${outline_variant};
  --color-base-40: ${outline_variant};
  --color-base-50: ${outline};
  --color-base-60: color-mix(in srgb, ${outline} 50%, ${on_surface_variant});
  --color-base-70: ${on_surface_variant};
  --color-base-100: ${on_surface};

  /* Backgrounds & surfaces */
  --background-primary: var(--ryoku-bg-primary);
  --background-primary-alt: var(--ryoku-bg-primary-alt);
  --background-secondary: var(--ryoku-bg-secondary);
  --background-secondary-alt: var(--ryoku-bg-secondary-alt);
  --background-modifier-form-field: var(--ryoku-bg-container);
  --background-modifier-border: color-mix(in srgb, ${primary} 16%, ${outline_variant});
  --background-modifier-border-hover: ${outline};
  --background-modifier-border-focus: ${primary};
  --background-modifier-hover: color-mix(in srgb, ${primary} 12%, transparent) !important;
  --background-modifier-active-hover: color-mix(in srgb, ${primary} 20%, transparent);
  --background-modifier-error: ${error_col};
  --modal-background: var(--ryoku-bg-primary) !important;
  --setting-items-background: var(--ryoku-bg-container);
  --prompt-background: var(--ryoku-bg-container);
  --code-background: var(--ryoku-bg-primary-alt);

  /* Accent HSL + semantic accents */
  --accent-h: ${accent_h};
  --accent-s: ${accent_s};
  --accent-l: ${accent_l};
  --color-accent: ${primary};
  --color-accent-1: color-mix(in srgb, ${primary} 85%, ${on_surface});
  --color-accent-2: color-mix(in srgb, ${primary} 65%, ${on_surface});
  --interactive-normal: var(--ryoku-bg-container);
  --interactive-hover: var(--ryoku-bg-container-high);
  --interactive-accent: ${primary};
  --interactive-accent-hover: color-mix(in srgb, ${primary} 85%, ${on_surface});

  /* Text, links & selection */
  --text-normal: ${on_surface};
  --text-muted: ${on_surface_variant};
  --text-faint: ${outline};
  --text-on-accent: ${on_primary};
  --text-on-accent-inverted: ${primary};
  --text-accent: ${primary};
  --text-accent-hover: ${tertiary};
  --text-error: ${error_col};
  --text-selection: color-mix(in srgb, ${primary_container} 55%, transparent);
  --text-highlight-bg: color-mix(in srgb, ${tertiary} 28%, transparent);
  --link-color: ${primary};
  --link-color-hover: ${tertiary};
  --link-external-color: ${tertiary};
  --link-external-color-hover: ${primary};

  /* UI details */
  --blockquote-border-color: ${primary};
  --checkbox-color: ${primary};
  --checkbox-color-hover: color-mix(in srgb, ${primary} 85%, ${on_surface});
  --checkbox-marker-color: ${on_primary};
  --tag-color: ${primary};
  --tag-background: color-mix(in srgb, ${primary} 14%, transparent);
  --tag-background-hover: color-mix(in srgb, ${primary} 24%, transparent);
  --tag-border-color: color-mix(in srgb, ${primary} 22%, transparent);
  --nav-item-background-active: color-mix(in srgb, ${primary} 16%, transparent);
  --nav-item-color-active: ${primary};
  --tab-text-color-focused-active: ${on_surface};
  --tab-text-color-focused-active-current: ${primary};

  /* Graph view */
  --graph-line: ${outline_variant};
  --graph-node: ${outline};
  --graph-node-focused: ${primary};
  --graph-node-tag: ${tertiary};
  --graph-node-attachment: ${secondary};
}

/* Tło zewnętrznej ramki/przerw między kafelkami (kompatybilne z encore-fix.css) */
html body,
html body:not(.is-mobile) .app-container {
  background: var(--background-secondary-alt) !important;
}
EOF
)

    local vault count=0
    while IFS= read -r vault; do
        [ -d "$vault" ] || continue

        local obs_dir="$vault/.obsidian"
        local snippets_dir="$obs_dir/snippets"
        local snippet_file="$snippets_dir/${OBSIDIAN_SNIPPET_NAME}.css"
        local appearance_file="$obs_dir/appearance.json"

        mkdir -p "$snippets_dir"

        # Atomowy zapis snippetu, żeby Obsidian przeładował gotowy plik bez pół-zapisu
        local tmp_css
        tmp_css=$(mktemp "${snippets_dir}/.${OBSIDIAN_SNIPPET_NAME}.XXXXXX")
        printf '%s\n' "$css_content" > "$tmp_css"
        chmod 644 "$tmp_css"
        mv -f "$tmp_css" "$snippet_file"

        # Jednorazowo dopisz snippet do enabledCssSnippets (nie nadpisuj jeśli już włączony)
        if [ -f "$appearance_file" ]; then
            if ! jq -e --arg s "$OBSIDIAN_SNIPPET_NAME" '(.enabledCssSnippets // []) | index($s) != null' "$appearance_file" >/dev/null 2>&1; then
                local tmp_app
                tmp_app=$(mktemp "${obs_dir}/.appearance.XXXXXX")
                jq --arg s "$OBSIDIAN_SNIPPET_NAME" '.enabledCssSnippets = ((.enabledCssSnippets // []) + [$s] | unique)' "$appearance_file" > "$tmp_app"
                chmod 644 "$tmp_app"
                mv -f "$tmp_app" "$appearance_file"
            fi
        else
            jq -n --arg s "$OBSIDIAN_SNIPPET_NAME" '{enabledCssSnippets: [$s]}' > "$appearance_file"
        fi

        count=$((count + 1))
    done < <(jq -r '.vaults[]?.path // empty' "$OBSIDIAN_CONFIG")

    echo "Sukces! Kolory Obsidiana zsynchronizowane z Ryoku (vaulty: $count)."
}

sync_mpv
sync_obsidian
