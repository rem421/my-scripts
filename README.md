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

Każdy program / narzędzie ma własny, niezależny skrypt instalacyjny w `install.d/`, a główny `./install.sh` automatycznie je wykrywa i uruchamia w kolejności:

```text
~/my-scripts/
├── install.sh                 # Główny orkiestrator (--dry-run, --list, --only, --skip)
├── lib/common.sh              # Wspólne helpery (link_bin, install_desktop, install_systemd_user)
├── install.d/                 # Osobne instalatory per program
│   ├── 10-mpv.sh              # mpv-anime-build (~/.config/mpv)
│   ├── 20-ryoku-colors.sh     # update-colors.sh + mpv-colors.{path,service}
│   ├── 30-seanime.sh          # seanime-launch + launchery + seanime.service (on-demand)
│   ├── 40-niri.sh             # niri-resize-width
│   ├── 50-rpi.sh              # rpivnc
│   ├── 60-waifu2x.sh          # wrapper waifu2x-ncnn-vulkan (ścieżki modeli NixOS)
│   └── 70-pseye.sh            # pseye-reset + launcher .desktop
├── bin/                       # Skrypty CLI (symlinkowane do ~/.local/bin/)
├── desktop/                   # Launchery .desktop (-> ~/.local/share/applications/)
└── systemd/                   # Usługi systemd --user (-> ~/.config/systemd/user/)
```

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
