# =============================================================================
# .zshrc — Zsh configuration
# =============================================================================

# --- Prompt (Starship) ----------------------------------------------------
# Real path, not the ~/.config symlink: windows_starship (git_status on /mnt/c) cannot follow it.
export STARSHIP_CONFIG="$HOME/dotfiles/starship/.config/starship.toml"
eval "$(starship init zsh)"

# --- Zoxide (smart cd) ----------------------------------------------------
eval "$(/usr/bin/zoxide init zsh)"

# --- Zsh options ----------------------------------------------------------
setopt extendedglob       # Enable extended globbing (#~^) for powerful pattern matching
setopt autopushd          # Make cd push the old directory onto the directory stack
                          # (cd -<TAB> to autocomplete from stack; popd to go back; dirs -v to list)
setopt histignorealldups  # Drop older duplicates of a command anywhere in history
setopt histfindnodups     # Skip duplicates when searching history (Up arrow, Ctrl-R)
setopt histignorespace    # Skip commands starting with a space (privacy/scratch)
setopt histreduceblanks   # Squeeze multiple blanks out of history entries
setopt incappendhistory   # Append to history file immediately, not at shell exit
setopt sharehistory       # Share history across all running zsh sessions
setopt histfcntllock      # Use file-locking (fcntl) for history, avoid corruption

HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000

# Don't save commands that don't exist (typos like "gti status") to history
zshaddhistory() {
  local -a words=(${(z)${1%%$'\n'}})
  while [[ $words[1] == [[:alnum:]_]##=* ]]; do shift words; done   # skip VAR=value prefixes
  (( $#words == 0 )) || [[ $words[1] == '(' ]] || whence -- $words[1] >/dev/null || return 1
}

# --- Completions ----------------------------------------------------------
autoload -Uz compinit && compinit

LS_COLORS="$LS_COLORS:ow=01;34:tw=30;44"
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}' 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'

# --- Editor ---------------------------------------------------------------
bindkey -e                 # Emacs-style line editing (explicit: zsh auto-picks vi mode when $EDITOR is nvim)
bindkey "^[[3~" delete-char

# --- fzf key bindings (Ctrl-R / Ctrl-T / Alt-C) ---------------------------
# (fzf's **<Tab> trigger is overridden by fzf-tab below)
# Load order matters: keymap → fzf --zsh → fzf-tab (takes over Tab) → widget-wrapping plugins
source <(fzf --zsh)

# --- fzf-tab (fuzzy Tab completion with previews) ---------------------------
source ~/.zsh/plugins/fzf-tab/fzf-tab.plugin.zsh
zstyle ':fzf-tab:*' fzf-flags '--height=50%'
zstyle ':fzf-tab:complete:*:*' fzf-preview '
  mime=$(file --mime-type -b ${(Q)realpath})
  if [[ -d ${(Q)realpath} ]]; then
    eza --tree --level=2 --color=always --icons ${(Q)realpath}
  elif [[ $mime == image/* ]]; then
    kitty icat --clear --transfer-mode=memory --stdin=no --place=${FZF_PREVIEW_COLUMNS}x${FZF_PREVIEW_LINES}@0x0 ${(Q)realpath}
  else
    bat --style=numbers --color=always --line-range=:500 ${(Q)realpath}
  fi'

# --- Plugins (must load last: they wrap the widgets above) ----------------
source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# --- Default editor -------------------------------------------------------
if command -v nvim &>/dev/null; then
  export EDITOR="nvim"
  export VISUAL="nvim"
fi

# --- PATH -----------------------------------------------------------------
path=(~/.local/bin ~/bin $path)

# =============================================================================
# Aliases & functions
# =============================================================================

# --- File system ----------------------------------------------------------
if command -v eza &>/dev/null; then
  alias ls='eza -lh --group-directories-first --icons=auto'
  alias la='eza -a --group-directories-first --icons=auto'
  alias lsa='ls -a'
  alias lt='eza --tree --level=2 --long --icons --git'
  alias lta='lt -a'
fi

# --- Directory shortcuts --------------------------------------------------
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'

# --- Git ------------------------------------------------------------------
alias g='git'
alias gcm='git commit -m'
alias gcam='git commit -a -m'
alias gcad='git commit -a --amend'

# --- Tools ----------------------------------------------------------------
alias c='opencode'
alias cx='printf "\033[2J\033[3J\033[H" && claude --permission-mode auto'
alias t='tmux attach || tmux new -s Work'
alias y='yazi'
n() { if [ "$#" -eq 0 ]; then command nvim .; else command nvim "$@"; fi; }

# --- cd override with zoxide ----------------------------------------------
if command -v zoxide &>/dev/null; then
  alias cd="zd"
  zd() {
    if (($# == 0)); then
      builtin cd ~ || return
    elif [[ -d $1 ]]; then
      builtin cd "$1" || return
    else
      if ! z "$@"; then
        echo "Error: Directory not found"
        return 1
      fi
      printf "\U000F17A9 "
      pwd
    fi
  }
  compdef zd=cd   # Complete zd (the cd alias) like cd: directories only
fi

# --- FZF preview ----------------------------------------------------------
if [[ "$TERM" == "xterm-kitty" ]]; then
  alias ff="fzf --preview 'case \$(file --mime-type -b {}) in image/*) kitty icat --clear --transfer-mode=memory --stdin=no --place=\${FZF_PREVIEW_COLUMNS}x\${FZF_PREVIEW_LINES}@0x0 {} ;; *) bat --style=numbers --color=always {} ;; esac'"
else
  alias ff="fzf --preview 'bat --style=numbers --color=always {}'"
fi
alias eff='$EDITOR "$(ff)"'
