<div align="center">

# my-scripts

**Narzędzia CLI, automatyzacje `systemd` i launchery `.desktop` dla NixOS + Ryoku**

![Bash](https://img.shields.io/badge/Shell-Bash-4EAA25?style=flat-square&logo=gnubash&logoColor=white)
![Systemd](https://img.shields.io/badge/Automation-systemd%20--user-FCC624?style=flat-square&logo=linux&logoColor=black)
![Niri](https://img.shields.io/badge/WM-Niri-89B4FA?style=flat-square)
![Obsidian](https://img.shields.io/badge/Sync-MPV%20%2B%20Obsidian-7C3AED?style=flat-square&logo=obsidian&logoColor=white)

</div>

---

Część 3-repozytoriowego setupu: **[`rem-nixos`](https://github.com/rem421/rem-nixos)** · **`my-scripts`** · **[`dotfiles`](https://github.com/rem421/dotfiles)**.

## Architektura modułowa (`install.d/`)

Każdy program / narzędzie ma własny, niezależny skrypt instalacyjny w `install.d/`, a główny `./install.sh` automatycznie je wykrywa i uruchamia w kolejności (diagram aktualizowany automatycznie przez `update-repo-mermaid` oraz GitHub Actions):

<!-- MERMAID:STRUCTURE:START -->
```mermaid
flowchart LR
  inst["install.sh (orchestrator)"]
  lib["lib/common.sh"]
  inst --> lib
  subgraph modules["install.d/ (per program)"]
    mod_10_mpv["10-mpv.sh"]
    mod_20_ryoku_colors["20-ryoku-colors.sh"]
    mod_30_seanime["30-seanime.sh"]
    mod_40_niri["40-niri.sh"]
    mod_50_rpi["50-rpi.sh"]
    mod_60_waifu2x["60-waifu2x.sh"]
    mod_70_pseye["70-pseye.sh"]
    mod_80_repo_mermaid["80-repo-mermaid.sh"]
  end
  subgraph bins["bin/ (-> ~/.local/bin)"]
    bin_niri_resize_width["niri-resize-width"]
    bin_pseye_reset["pseye-reset"]
    bin_rpivnc["rpivnc"]
    bin_seanime_launch["seanime-launch"]
    bin_update_colors_sh["update-colors.sh"]
    bin_update_repo_mermaid["update-repo-mermaid"]
    bin_waifu2x_ncnn_vulkan["waifu2x-ncnn-vulkan"]
  end
  subgraph desktops["desktop/ (-> applications)"]
    desk_pseye_reset_desktop["pseye-reset.desktop"]
    desk_seanime_stop_desktop["seanime-stop.desktop"]
    desk_seanime_desktop["seanime.desktop"]
  end
  subgraph units["systemd/ (-> systemd --user)"]
    unit_mpv_colors_path["mpv-colors.path"]
    unit_mpv_colors_service["mpv-colors.service"]
    unit_seanime_service["seanime.service"]
  end
  inst --> mod_10_mpv
  inst --> mod_20_ryoku_colors
  mod_20_ryoku_colors --> bin_update_colors_sh
  mod_20_ryoku_colors --> unit_mpv_colors_path
  mod_20_ryoku_colors --> unit_mpv_colors_service
  inst --> mod_30_seanime
  mod_30_seanime --> bin_seanime_launch
  mod_30_seanime --> desk_seanime_desktop
  mod_30_seanime --> desk_seanime_stop_desktop
  mod_30_seanime --> unit_seanime_service
  inst --> mod_40_niri
  mod_40_niri --> bin_niri_resize_width
  inst --> mod_50_rpi
  mod_50_rpi --> bin_rpivnc
  inst --> mod_60_waifu2x
  mod_60_waifu2x --> bin_waifu2x_ncnn_vulkan
  inst --> mod_70_pseye
  mod_70_pseye --> bin_pseye_reset
  mod_70_pseye --> desk_pseye_reset_desktop
  inst --> mod_80_repo_mermaid
  mod_80_repo_mermaid --> bin_update_repo_mermaid
```
<!-- MERMAID:STRUCTURE:END -->

## Zawartość repozytorium

### Skrypty (`bin/` → symlinkowane do `~/.local/bin/`)

| Skrypt | Opis | Jak jest używany |
| :--- | :--- | :--- |
| **`update-colors.sh`** | Synchronizuje aktualną paletę Material You z **Ryoku** jednocześnie do **MPV (UOSC)** oraz wszystkich vaultów **Obsidiana** (`ryoku-colors.css`, 1:1 z tłem terminala Kitty, kompatybilne z motywem *Cupertino* i `encore-fix.css`). | Wyzwalany automatycznie przez `mpv-colors.path` (0 MB RAM w idle, ~100 ms przy zmianie tapety). |
| **`niri-resize-width`** | Zmienia szerokość aktywnej kolumny/okna w **Niri** z twardym limitem **15%–100%** szerokości monitora (nie wypycha okna poza ekran). | Podpięty w `~/.config/niri/user.kdl` pod `Ctrl+Super+Scroll` oraz `Ctrl+Super+Left/Right`. |
| **`seanime-launch`** | On-demand launcher/stopper dla **Seanime**: uruchamia `seanime.service` w tle (bez okna terminala), czeka aż port `43211` wstanie i otwiera `http://127.0.0.1:43211` w przeglądarce; z argumentem `stop` gasi serwer (`0 MB RAM`). | Wywoływany przez ikony **Seanime** i **Stop Seanime** w launcherze (`Super+Space`). |
| **`rpivnc`** | Szybka sesja TigerVNC do `rpi5:5902` z dwukierunkowym, samonaprawiającym się mostkiem schowka Wayland (Niri) ↔ X11 na Raspberry Pi 5. | Uruchamiany z terminala jako `rpivnc`. |
| **`waifu2x-ncnn-vulkan`** | Wrapper pod NixOS poprawiający hardcodowaną przez Ryoshot ścieżkę modeli `-m /usr/share/waifu2x-ncnn-vulkan/...` na właściwy katalog w `/nix/store`. | Automatycznie przesłania binarkę w `PATH` dzięki `~/.local/bin`. |
| **`pseye-reset`** | Programowy reset USB (`usbreset` + `authorized 0->1`) i przywrócenie profilu `pro-audio` w PipeWire dla mikrofonu **Sony PlayStation Eye** (`1415:2000`). | Z terminala (`pseye-reset`, `--soft`, `--status`) lub z launchera **Reset PS3 Eye Mic**. |
| **`update-repo-mermaid`** | Generuje aktualny diagram struktury Mermaid w `README.md` dla `my-scripts`, `dotfiles`, `rem-nixos` (albo dowolnego repo). | Uruchamiany ręcznie (`update-repo-mermaid --all`), przez skille przed commitem oraz przez GitHub Actions. |

### Usługi `systemd --user` (`systemd/` → `~/.config/systemd/user/`)

| Unit | Stan domyślny | Rola |
| :--- | :---: | :--- |
| **`mpv-colors.path`** | `enabled` | Obserwuje przez `inotify` plik `~/.config/fastfetch/ryoku-colors.json` i odpala `mpv-colors.service`. |
| **`mpv-colors.service`** | `static` (oneshot) | Uruchamia `~/.local/bin/update-colors.sh` przy każdej zmianie motywu/tapety w Ryoku. |
| **`seanime.service`** | `disabled` *(on-demand)* | Serwer Seanime z `GOMEMLIMIT=512MiB`. Nie uruchamia się przy starcie PC — włączany tylko przez `seanime-launch`. |

---

## Instalacja

### W ramach pełnego one-click restore (zalecane)
```bash
git clone https://github.com/rem421/dotfiles.git ~/dotfiles && ~/dotfiles/install.sh --all
```

### Samodzielna instalacja (wszystko albo wybrane programy)
```bash
git clone https://github.com/rem421/my-scripts.git ~/my-scripts
cd ~/my-scripts

./install.sh                    # Wszystkie moduły
./install.sh --list             # Lista dostępnych modułów
./install.sh --only pseye       # Tylko wybrany program
./install.sh --skip mpv         # Wszystko poza wybranym programem
./install.sh --dry-run          # Podgląd na sucho bez zmian
```
