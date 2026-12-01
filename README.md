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

## Zawartość repozytorium

### Skrypty (`bin/` → symlinkowane do `~/.local/bin/`)

| Skrypt | Opis | Jak jest używany |
| :--- | :--- | :--- |
| **`update-colors.sh`** | Synchronizuje aktualną paletę Material You z **Ryoku** jednocześnie do **MPV (UOSC)** oraz wszystkich vaultów **Obsidiana** (`ryoku-colors.css`, 1:1 z tłem terminala Kitty, kompatybilne z motywem *Cupertino* i `encore-fix.css`). | Wyzwalany automatycznie przez `mpv-colors.path` (0 MB RAM w idle, ~100 ms przy zmianie tapety). |
| **`niri-resize-width`** | Zmienia szerokość aktywnej kolumny/okna w **Niri** z twardym limitem **15%–100%** szerokości monitora (nie wypycha okna poza ekran). | Podpięty w `~/.config/niri/user.kdl` pod `Ctrl+Super+Scroll` oraz `Ctrl+Super+Left/Right`. |
| **`seanime-launch`** | On-demand launcher/stopper dla **Seanime**: uruchamia `seanime.service` w tle (bez okna terminala), czeka aż port `43211` wstanie i otwiera `http://127.0.0.1:43211` w przeglądarce; z argumentem `stop` gasi serwer (`0 MB RAM`). | Wywoływany przez ikony **Seanime** i **Stop Seanime** w launcherze (`Super+Space`). |
| **`rpivnc`** | Szybka sesja TigerVNC do `rpi5:5902` z dwukierunkowym, samonaprawiającym się mostkiem schowka Wayland (Niri) ↔ X11 na Raspberry Pi 5. | Uruchamiany z terminala jako `rpivnc`. |

### Usługi `systemd --user` (`systemd/` → `~/.config/systemd/user/`)

| Unit | Stan domyślny | Rola |
| :--- | :---: | :--- |
| **`mpv-colors.path`** | `enabled` | Obserwuje przez `inotify` plik `~/.config/fastfetch/ryoku-colors.json` (zapisywany chwilę po `~/.cache/ryoku/colors.json`) i odpala `mpv-colors.service`. |
| **`mpv-colors.service`** | `static` (oneshot) | Uruchamia `~/.local/bin/update-colors.sh` przy każdej zmianie motywu/tapety w Ryoku. |
| **`seanime.service`** | `disabled` *(on-demand)* | Serwer Seanime z `GOMEMLIMIT=512MiB` (pilnuje zużycia RAM-u przez Go). Nie uruchamia się przy starcie PC — włączany tylko przez `seanime-launch`. |

### Launchery pulpitu (`desktop/` → `~/.local/share/applications/`)

- **`seanime.desktop`** — uruchamia Seanime w tle i otwiera stronę (ma też akcję PPM *Stop Seanime*).
- **`seanime-stop.desktop`** — osobna pozycja w launcherze do szybkiego zatrzymania serwera i zwolnienia RAM-u.

---

## Instalacja

### W ramach pełnego one-click restore (zalecane)
```bash
git clone https://github.com/rem421/dotfiles.git ~/dotfiles && ~/dotfiles/install.sh --all
```

### Samodzielna instalacja `my-scripts`
```bash
git clone https://github.com/rem421/my-scripts.git ~/my-scripts
cd ~/my-scripts && ./install.sh
```

Co robi `./install.sh`:
1. Pobiera świeży `Chinna95P/mpv-anime-build` do `~/.config/mpv`.
2. Tworzy symlinki wszystkich skryptów z `bin/` do `~/.local/bin/` oraz instaluje pliki `.desktop` do `~/.local/share/applications/`.
3. Kopiuje pliki `systemd/` do `~/.config/systemd/user/`, przeładowuje demona i włącza `mpv-colors.path` (`seanime.service` zostaje on-demand).
4. Wykonuje pierwszą synchronizację kolorów MPV i Obsidiana.

---

## Przydatne komendy

```bash
# Ręczne przeładowanie kolorów MPV + Obsidian (np. po edycji update-colors.sh)
systemctl --user start mpv-colors.service

# Podgląd logów ostatniej synchronizacji kolorów
journalctl --user -u mpv-colors.service -n 10 --no-pager

# Status daemona nasłuchującego zmiany kolorów
systemctl --user status mpv-colors.path --no-pager

# Ręczne uruchomienie / zatrzymanie Seanime z CLI
seanime-launch start
seanime-launch stop

# Po edycji plików .service / .path w ~/my-scripts/systemd/
cp ~/my-scripts/systemd/* ~/.config/systemd/user/ && systemctl --user daemon-reload && systemctl --user restart mpv-colors.path
```
