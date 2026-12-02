#!/usr/bin/env bash
# Platform-aware dotfiles installer (GNU Stow)
#
# Structure:
#   shared/   → installed on every platform
#   macos/    → installed on Darwin
#   linux/    → installed on Linux (including WSL)
#   windows/  → reserved (WSL uses linux/, native support TBD)
#   server/   → headless Linux profile (Ubuntu/Debian with no graphical session installed)
#
# Profiles: macos · linux (Arch desktop) · server (headless). `install` autodetects;
# `./install.sh server` forces the server profile; DOTFILES_PROFILE=<p> overrides.
#
# Usage: ./install.sh [install|server|unstow|restow|list|jupyter|claude|help]

set -e

DOTFILES="$(cd "$(dirname "$0")" && pwd)"

# ── Output helpers ──────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
info()    { echo -e "${BLUE}[INFO]${NC} $1"; }
success() { echo -e "${GREEN}[OK]${NC} $1"; }
warning() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error()   { echo -e "${RED}[ERROR]${NC} $1"; }

# ── Platform detection ──────────────────────────────────────
detect_platform() {
    case "$(uname -s)" in
        Darwin) echo "macos" ;;
        Linux)
            # WSL treated as linux for now; native Windows path reserved
            echo "linux"
            ;;
        MSYS*|MINGW*|CYGWIN*)
            echo "windows/native"
            ;;
        *)
            error "Unsupported OS: $(uname -s)"
            exit 1
            ;;
    esac
}

is_wsl() {
    grep -qiE "microsoft|wsl" /proc/version 2>/dev/null
}

# Headless server profile: Linux whose /etc/os-release is Ubuntu/Debian AND that has
# no graphical session installed (no display manager, no xsessions/wayland-sessions).
# NOT based on $DISPLAY/$WAYLAND_DISPLAY (the Arch desktop is driven over ssh/ET, where
# they are empty) nor on `systemctl get-default` (cofoundy-hq, Ubuntu Server, reports
# graphical.target with no DM at all — measured 2026-09-28). Arch (ID=arch) never matches.
is_headless_server() {
    [[ "$(uname -s)" == "Linux" ]] || return 1
    is_wsl && return 1
    local ids
    ids=$(. /etc/os-release 2>/dev/null; echo "${ID:-} ${ID_LIKE:-}")
    [[ "$ids" =~ (ubuntu|debian) ]] || return 1
    [[ -e /etc/systemd/system/display-manager.service ]] && return 1
    compgen -G '/usr/share/xsessions/*.desktop' >/dev/null && return 1
    compgen -G '/usr/share/wayland-sessions/*.desktop' >/dev/null && return 1
    return 0
}

detect_profile() {
    if [[ -n "${DOTFILES_PROFILE:-}" ]]; then echo "$DOTFILES_PROFILE"; return; fi
    local platform
    platform=$(detect_platform)
    if [[ "$platform" == "linux" ]] && is_headless_server; then
        echo "server"
    else
        echo "$platform"
    fi
}

# Server profile: what it stows from shared/ and linux/.
#   shared/ghostty → GUI terminal, nothing to render on a headless box
#   shared/zsh     → not a stow package (sourced by absolute repo path)
#   shared/claude  → handled by `./install.sh claude` (stowing it drops
#                    settings.template.json + skills/ loose into $HOME)
SERVER_SKIP_SHARED=(ghostty zsh claude)
# linux/ is the Arch desktop (hyprland, waybar, kitty, dunst, chrome-guardian…);
# the server only takes the zsh user layer. server/zsh supplies the loader that
# HyDE provides on Arch.
SERVER_LINUX_PKGS=(zsh)

# ── Preflight ───────────────────────────────────────────────
require_stow() {
    if ! command -v stow &>/dev/null; then
        error "GNU Stow not installed"
        case "$(uname -s)" in
            Darwin) info "Install: brew install stow" ;;
            Linux)  info "Install: sudo pacman -S stow   (or apt/dnf equivalent)" ;;
        esac
        exit 1
    fi
}

# ── Package discovery ───────────────────────────────────────
# Lists package directories under a group (shared, macos, linux, windows/wsl).
list_packages() {
    local group=$1
    local dir="$DOTFILES/$group"
    [[ -d "$dir" ]] || return 0
    find "$dir" -maxdepth 1 -mindepth 1 -type d -exec basename {} \; | sort
}

# ── Stow operations ─────────────────────────────────────────
stow_pkg() {
    local action=$1  # --stow, --delete, --restow
    local group=$2
    local pkg=$3

    # Skip if the package dir has no stowable contents (e.g., only .gitkeep)
    local content_count
    content_count=$(find "$DOTFILES/$group/$pkg" -mindepth 1 ! -name '.gitkeep' ! -name 'README.md' ! -name '.stow-local-ignore' 2>/dev/null | wc -l)
    if [[ "$content_count" -eq 0 ]]; then
        info "Skipping $group/$pkg (empty placeholder)"
        return 0
    fi

    if stow --dir="$DOTFILES/$group" --target="$HOME" --no-folding "$action" "$pkg" 2>&1; then
        success "$action $group/$pkg"
    else
        warning "Stow conflict on $group/$pkg — resolve manually or use --adopt"
        return 1
    fi
}

in_list() { local x=$1; shift; local y; for y in "$@"; do [[ "$x" == "$y" ]] && return 0; done; return 1; }

for_server_packages() {
    local action=$1
    info "Profile: server (headless)"

    info "── shared/ (skip: ${SERVER_SKIP_SHARED[*]}) ──"
    while IFS= read -r pkg; do
        in_list "$pkg" "${SERVER_SKIP_SHARED[@]}" && continue
        stow_pkg "$action" shared "$pkg" || true
    done < <(list_packages shared)

    info "── linux/ (only: ${SERVER_LINUX_PKGS[*]}) ──"
    local pkg
    for pkg in "${SERVER_LINUX_PKGS[@]}"; do
        stow_pkg "$action" linux "$pkg" || true
    done

    info "── server/ ──"
    while IFS= read -r pkg; do
        stow_pkg "$action" server "$pkg" || true
    done < <(list_packages server)
}

for_all_packages() {
    local action=$1
    if [[ "$(detect_profile)" == "server" ]]; then
        for_server_packages "$action"
        return
    fi
    local platform
    platform=$(detect_platform)
    info "Platform: $platform$(is_wsl && echo ' (WSL)')"

    info "── shared/ ──"
    while IFS= read -r pkg; do
        stow_pkg "$action" shared "$pkg" || true
    done < <(list_packages shared)

    info "── $platform/ ──"
    while IFS= read -r pkg; do
        stow_pkg "$action" "$platform" "$pkg" || true
    done < <(list_packages "$platform")
}

install_dotfiles() { require_stow; for_all_packages --stow; success "Install complete"; }
unstow_dotfiles() { require_stow; for_all_packages --delete; success "Unstow complete"; }
restow_dotfiles() { require_stow; for_all_packages --restow; success "Restow complete"; }

list_all() {
    if [[ "$(detect_profile)" == "server" ]]; then
        echo "Profile: server"
        echo "Shared packages:"
        list_packages shared | while read -r p; do in_list "$p" "${SERVER_SKIP_SHARED[@]}" || echo "  $p"; done
        echo ""
        echo "linux packages:"
        printf '  %s\n' "${SERVER_LINUX_PKGS[@]}"
        echo ""
        echo "server packages:"
        list_packages server | sed 's/^/  /'
        return
    fi
    local platform
    platform=$(detect_platform)
    echo "Shared packages:"
    list_packages shared | sed 's/^/  /'
    echo ""
    echo "$platform packages:"
    list_packages "$platform" | sed 's/^/  /'
}

# ── Jupyter env (optional extra) ────────────────────────────
setup_jupyter() {
    info "Setting up global Jupyter environment..."
    if ! command -v uv &>/dev/null; then
        warning "uv not installed. Install: curl -LsSf https://astral.sh/uv/install.sh | sh"
        return 1
    fi

    local jupyter_env="$HOME/.jupyter-env"
    if [[ -d "$jupyter_env" ]]; then
        info "Jupyter env exists at $jupyter_env"
        read -r -p "Recreate? (y/N): " reply
        [[ "$reply" =~ ^[Yy]$ ]] || { info "Skipping"; return 0; }
        rm -rf "$jupyter_env"
    fi

    cd "$HOME" && uv venv "$jupyter_env"
    uv pip install --python "$jupyter_env/bin/python" \
        ipykernel jupyter jupyterlab \
        pandas numpy matplotlib seaborn scikit-learn
    "$jupyter_env/bin/python" -m ipykernel install --user \
        --name=jupyter-global --display-name="Python (Global Jupyter)"
    success "Jupyter ready. Activate: source ~/.jupyter-env/bin/activate"
}

# ── Claude Code hooks ───────────────────────────────────────
setup_claude_hooks() {
    info "Setting up Claude Code hooks..."

    local template="$DOTFILES/shared/claude/settings.template.json"
    local claude_dir="$HOME/.claude"
    local settings="$claude_dir/settings.json"

    if [[ ! -f "$template" ]]; then
        error "Template not found: $template"
        return 1
    fi

    mkdir -p "$claude_dir" "$HOME/.claude-pending"

    # Substitute __DOTFILES__ placeholder with actual absolute path
    local hooks_config
    hooks_config=$(sed "s|__DOTFILES__|$DOTFILES|g" "$template")

    if [[ -f "$settings" ]]; then
        info "Merging hooks into existing settings.json..."
        if command -v jq &>/dev/null; then
            local new_hooks
            new_hooks=$(echo "$hooks_config" | jq '.hooks')
            jq --argjson hooks "$new_hooks" --argjson cpd "$(echo "$hooks_config" | jq '.cleanupPeriodDays // 365')" \
                --argjson style "$(echo "$hooks_config" | jq '.outputStyle')" \
                '.hooks = $hooks | .cleanupPeriodDays = $cpd | .outputStyle = $style' "$settings" > "$settings.tmp"
            mv "$settings.tmp" "$settings"
            success "Hooks merged"
        else
            warning "jq missing — using python fallback"
            cp "$settings" "$settings.backup"
            python3 <<EOF
import json
with open("$settings") as f: existing = json.load(f)
tpl = json.loads('''$hooks_config''')
existing["hooks"] = tpl["hooks"]
existing["cleanupPeriodDays"] = tpl.get("cleanupPeriodDays", 365)
existing["outputStyle"] = tpl.get("outputStyle")
with open("$settings", "w") as f: json.dump(existing, f, indent=2)
EOF
            success "Hooks updated (backup: settings.json.backup)"
        fi
    else
        info "Creating new settings.json with hooks..."
        if command -v jq &>/dev/null; then
            echo "$hooks_config" | jq '.' > "$settings"
        else
            echo "$hooks_config" > "$settings"
        fi
        success "Created settings.json"
    fi

    # Symlink the global CLAUDE.md (SSOT = shared/claude/CLAUDE.md — same brain on
    # every box; reconciled 2026-07-12 after Arch/macOS drifted for 3 weeks).
    # A pre-existing REGULAR file is backed up, never clobbered.
    local claude_md_src="$DOTFILES/shared/claude/CLAUDE.md"
    local claude_md_dst="$claude_dir/CLAUDE.md"
    if [[ -f "$claude_md_src" ]]; then
        if [[ -f "$claude_md_dst" && ! -L "$claude_md_dst" ]]; then
            mv "$claude_md_dst" "$claude_md_dst.pre-dotfiles.$(date +%Y%m%d%H%M%S)"
            warning "Existing CLAUDE.md backed up (~/.claude/CLAUDE.md.pre-dotfiles.*)"
        fi
        ln -sfn "$claude_md_src" "$claude_md_dst"
        success "Linked global CLAUDE.md → shared/claude/CLAUDE.md"
    fi

    # Los worktrees de herdr viven en ~/.herdr/worktrees/, FUERA de ~/cofoundy/, y Claude
    # Code carga los CLAUDE.md por la cadena de directorios del cwd: sin este link, ninguna
    # sesión de herdr ve las reglas del workspace (medido 2026-09-14: 17 de 29 worktrees de
    # inbox-ai; el CLAUDE.md del repo creció 31k→172k chars con la regla vigente).
    # → core/docs/decision-log.md#2026-09-14-workspace-claude-md-fuera-de-la-cadena
    local ws_claude="$HOME/cofoundy/CLAUDE.md"
    local herdr_claude="$HOME/.herdr/CLAUDE.md"
    if [[ -d "$HOME/.herdr" && -e "$ws_claude" ]]; then
        if [[ -f "$herdr_claude" && ! -L "$herdr_claude" ]]; then
            mv "$herdr_claude" "$herdr_claude.pre-dotfiles.$(date +%Y%m%d%H%M%S)"
            warning "Existing ~/.herdr/CLAUDE.md backed up"
        fi
        ln -sfn "$ws_claude" "$herdr_claude"
        success "Linked ~/.herdr/CLAUDE.md → ~/cofoundy/CLAUDE.md (herdr worktrees load the workspace rules)"
    fi

    # Output styles (modo André): the template's outputStyle names one of these.
    local styles_src="$DOTFILES/shared/claude/output-styles"
    if [[ -d "$styles_src" ]]; then
        mkdir -p "$claude_dir/output-styles"
        for style in "$styles_src"/*.md; do
            ln -sfn "$style" "$claude_dir/output-styles/$(basename "$style")"
            success "Linked output style: $(basename "$style" .md)"
        done
    fi

    # Symlink personal skills from dotfiles into ~/.claude/skills/
    local skills_src="$DOTFILES/shared/claude/skills"
    local skills_dst="$claude_dir/skills"
    if [[ -d "$skills_src" ]]; then
        mkdir -p "$skills_dst"
        for skill_path in "$skills_src"/*/; do
            [[ -d "$skill_path" ]] || continue
            local skill_name
            skill_name=$(basename "$skill_path")
            ln -sfn "${skill_path%/}" "$skills_dst/$skill_name"
            success "Linked skill: $skill_name"
        done
        # A skill that left dotfiles (e.g. herdr → cofoundy-toolkit, 2026-11-13) leaves a dangling link.
        for link in "$skills_dst"/*; do
            [[ -L "$link" && ! -e "$link" && "$(readlink "$link")" == "$skills_src"/* ]] || continue
            rm "$link"
            success "Removed stale skill link: $(basename "$link")"
        done
    fi

    info "Restart Claude Code to apply hooks"
}

# ── Eternal Terminal (Linux server) ─────────────────────────
# et = re-connectable remote shell with mosh-like IP roaming that, UNLIKE mosh,
# carries OSC52 — so tmux copy reaches the LOCAL clipboard over the network.
# This sets up the Linux SERVER side. On macOS just install the client: brew install et
setup_et() {
    if [[ "$(detect_platform)" != "linux" ]]; then
        warning "et server setup is Linux-only. On macOS install the client: brew install et"
        return 0
    fi
    info "Setting up Eternal Terminal server..."

    # 1. Install the et server/client package
    if ! command -v etserver &>/dev/null; then
        if command -v yay &>/dev/null; then
            info "Installing eternalterminal from AUR..."
            yay -S --noconfirm eternalterminal
        else
            warning "Install an AUR helper (yay/paru) or follow https://eternalterminal.dev/download/"
            return 1
        fi
    else
        success "eternalterminal present ($(et --version 2>&1 | head -1))"
    fi

    # 2. Ghostty terminfo: et passes the client's real TERM=xterm-ghostty, which
    #    many Linux boxes lack (garbles output). Alias it to xterm-256color.
    if ! infocmp xterm-ghostty &>/dev/null; then
        info "Installing xterm-ghostty terminfo alias..."
        printf 'xterm-ghostty|ghostty alias to xterm-256color,\n\tuse=xterm-256color,\n' \
            | sudo tic -x -o /usr/share/terminfo - && success "terminfo alias installed"
    else
        success "xterm-ghostty terminfo already present"
    fi

    # 3. Disable telemetry + enable the service (listens on :2022)
    [[ -f /etc/et.cfg ]] && sudo sed -i 's/^telemetry = true/telemetry = false/' /etc/et.cfg
    sudo systemctl enable --now et.service && success "etserver running on port 2022"

    info "From macOS: brew install et  &&  etc   (clipboard works over the network)"
}

# ── Usage ───────────────────────────────────────────────────
usage() {
    cat <<EOF
Usage: $0 [command]

Commands:
  install   Stow shared/* + {platform}/* (default; autodetects the server profile)
  server    Force the headless server profile (Ubuntu: run server/bootstrap-ubuntu.sh first)
  unstow    Remove all symlinks
  restow    Reinstall symlinks (useful after pulls)
  list      Show packages that would be stowed on this platform
  jupyter   Create global Jupyter env at ~/.jupyter-env
  claude    Configure Claude Code hooks from shared/claude/
  et        Set up Eternal Terminal server (Linux): clipboard-friendly mosh alt
  help      Show this help

Platform detected: $(detect_platform)$(is_wsl && echo ' (WSL)') · profile: $(detect_profile)
Dotfiles root: $DOTFILES
EOF
}

# ── Main ────────────────────────────────────────────────────
case "${1:-install}" in
    install)  install_dotfiles ;;
    server)   DOTFILES_PROFILE=server install_dotfiles ;;
    unstow)   unstow_dotfiles ;;
    restow)   restow_dotfiles ;;
    list)     list_all ;;
    jupyter)  setup_jupyter ;;
    claude)   setup_claude_hooks ;;
    et)       setup_et ;;
    help|-h|--help) usage ;;
    *)
        error "Unknown command: $1"
        usage
        exit 1
        ;;
esac
