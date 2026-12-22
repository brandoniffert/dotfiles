#------------------------------------------------------------------------------
#-- Local & Host Specific Startup ---------------------------------------------
#------------------------------------------------------------------------------
for _rc in $ZDOTDIR/host/${^bti_host_layers}-startup; do
  test -r "$_rc" && source "$_rc"
done
unset _rc

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.config/zsh/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

if [ "$TERM_PROGRAM" = "ghostty" ] && [ -n "${GHOSTTY_RESOURCES_DIR}" ]; then
  builtin source "${GHOSTTY_RESOURCES_DIR}/shell-integration/zsh/ghostty-integration"
fi

#------------------------------------------------------------------------------
#-- Options -------------------------------------------------------------------
#------------------------------------------------------------------------------

setopt AUTO_CD              # Auto cd into directory by name
setopt AUTO_PARAM_SLASH     # Tab completing directory appends a slash
setopt AUTO_PUSHD           # cd automatically pushes old dir onto dir stack
setopt CHASE_LINKS          # Resolve symbolic links to their true values when changing directory
setopt COMBINING_CHARS      # Combine zero-length punc chars (accents) with base
setopt COMPLETE_IN_WORD     # Completion from both ends
setopt CORRECT              # Spell check commands
setopt EXTENDED_HISTORY     # Add timestamps to history
setopt GLOB_DOTS            # Allow hidden files to be matched
setopt HIST_FIND_NO_DUPS    # don't show dups when searching history
setopt HIST_IGNORE_ALL_DUPS # Prevent recording dupes in history
setopt HIST_IGNORE_SPACE    # Do not save commands with leading space to history
setopt HIST_REDUCE_BLANKS   # Remove superfluous blanks from history
setopt HIST_VERIFY          # Prevent auto execute expanded history command
setopt INTERACTIVE_COMMENTS # Allow comments, even in interactive shells
setopt LIST_PACKED          # make completion lists more densely packed
setopt LOCAL_OPTIONS        # Allow functions to have local options
setopt LOCAL_TRAPS          # Allow functions to have local traps
setopt NO_BG_NICE           # Do not nice background tasks
setopt PROMPT_SUBST         # Expansion and substitution performed in prompts
setopt PUSHD_IGNORE_DUPS    # Prevent pushing multiple copies of same dir onto stack
setopt PUSHD_SILENT         # Do not print dir stack after pushing/popping
setopt SHARE_HISTORY        # Share history between sessions

#------------------------------------------------------------------------------
#-- Exports -------------------------------------------------------------------
#------------------------------------------------------------------------------

export HISTFILE="$XDG_DATA_HOME"/zsh/history
[[ -d "${HISTFILE:h}" ]] || mkdir -p "${HISTFILE:h}"
export HISTORY_IGNORE="fg"
export HISTSIZE=120000
export SAVEHIST=100000
export WORDCHARS='*?[]~&;!$%^<>'

# Setup dircolors (cached to skip the dircolors fork on every startup)
() {
  local src="$XDG_CONFIG_HOME/dircolors/dircolors"
  local cache="$XDG_CACHE_HOME/zsh/dircolors.zsh"
  [[ "$OSTYPE" == "darwin"* ]] && local cmd='gdircolors' || local cmd='dircolors'
  command -v "$cmd" >/dev/null && test -r "$src" || return 0
  if [[ ! "$cache" -nt "$src" ]]; then
    mkdir -p "${cache:h}"
    command "$cmd" "$src" > "$cache"
    zcompile "$cache" 2>/dev/null
  fi
  source "$cache"
}

#------------------------------------------------------------------------------
#-- Key Bindings --------------------------------------------------------------
#------------------------------------------------------------------------------

# Use emacs key bindings
bindkey -e

bindkey '^r'   history-incremental-pattern-search-backward # ctrl-r
bindkey '^[k'  kill-line                                   # alt+k
bindkey '^[j'  backward-kill-line                          # alt+j
bindkey '^[[Z' reverse-menu-complete                       # shift-tab
bindkey '^[m'  copy-prev-shell-word                        # alt-m

# Make search up and down work (^[O* variants for keypad application mode)
bindkey '^[[A' up-line-or-search
bindkey '^[OA' up-line-or-search
bindkey '^[[B' down-line-or-search
bindkey '^[OB' down-line-or-search

# Also do history expansion on space
bindkey ' ' magic-space

# Allow C-x C-e to edit command line
autoload -U edit-command-line
zle -N edit-command-line
bindkey '\C-x\C-e' edit-command-line

# Clear the screen if enter is pressed on an empty buffer
function bti-magic-enter () {
  [[ -z $BUFFER ]] && zle clear-screen || zle accept-line
}
zle -N bti-magic-enter
bindkey '^M' bti-magic-enter

# Make CTRL-Z background things and unbackground them
function bti-fg-bg() {
  if [[ $#BUFFER -eq 0 ]]; then
    fg &> /dev/null
  else
    zle push-input
  fi
}
zle -N bti-fg-bg
bindkey '^Z' bti-fg-bg

#------------------------------------------------------------------------------
#-- Aliases -------------------------------------------------------------------
#------------------------------------------------------------------------------

alias e="$EDITOR"
alias dc='docker compose'
alias dcr='docker compose run --rm'
alias dcu='docker compose pull && docker compose up -d --force-recreate'
alias g='git'
alias grep='grep --color'
alias lg='lazygit'
alias l='tree -L 1'
alias ll='tree -L 2'
alias lll='tree -L 3'
alias llll='tree -L 4'
alias ls='ls --color=auto'
alias lls='ls --color=auto -al'
alias m='mise'
alias nv="nvim"
alias nvd="nvim -d"
alias q=exit
alias sudoedit='sudo -e'
alias se='sudo -e'
alias t='tmux'
alias tkill='tmux kill-server'
alias v=view

#------------------------------------------------------------------------------
#-- Functions -----------------------------------------------------------------
#------------------------------------------------------------------------------

# Load common and host-specific functions
for _dir in $ZDOTDIR/functions/common $ZDOTDIR/functions/host/${^bti_host_layers}; do
  _fns=($_dir/*(N))
  if (( $#_fns )); then
    fpath=("$_dir" $fpath)
    autoload -Uz $_fns
  fi
done
unset _dir _fns

#------------------------------------------------------------------------------
#-- Completion ----------------------------------------------------------------
#------------------------------------------------------------------------------

[[ -d ${ZDOTDIR:-~}/.antidote ]] ||
  git clone https://github.com/mattmc3/antidote ${ZDOTDIR:-~}/.antidote

# Only pay for antidote (~45ms) when the plugin list changes; the static
# bundle is sourced directly in the Plugins section, after compinit
if [[ ! "$ZDOTDIR/.zsh_plugins.zsh" -nt "$ZDOTDIR/.zsh_plugins.txt" ]]; then
  source ${ZDOTDIR:-~}/.antidote/antidote.zsh
  antidote bundle < "$ZDOTDIR/.zsh_plugins.txt" > "$ZDOTDIR/.zsh_plugins.zsh"
fi

# zsh-completions is kind:fpath, so it must be in fpath before compinit runs.
# Glob the antidote cache dir (mirrors antidote's get_cachedir) instead of
# `antidote path`, which would need antidote sourced + a subshell
if [[ "$OSTYPE" == "darwin"* ]]; then
  _antidote_cache="${ANTIDOTE_HOME:-$HOME/Library/Caches/antidote}"
else
  _antidote_cache="${ANTIDOTE_HOME:-${XDG_CACHE_HOME:-$HOME/.cache}/antidote}"
fi
fpath=($_antidote_cache/*zsh-completions/src(N) $fpath)
unset _antidote_cache

# Docker Desktop's generated completions; must precede brew's static _docker
fpath=($HOME/.docker/completions(N/) $fpath)

fpath=($ZDOTDIR/completions $fpath)

autoload -Uz compinit
[[ -d "$XDG_CACHE_HOME/zsh" ]] || mkdir -p "$XDG_CACHE_HOME/zsh"
# compaudit costs ~20ms; run full compinit only when the dump is >24h old or
# the plugin list changed, otherwise -C trusts the existing dump
() {
  setopt local_options extended_glob
  local zcd="$XDG_CACHE_HOME/zsh/zcompdump"
  if [[ -n $zcd(#qN.mh-24) && "$zcd" -nt "$ZDOTDIR/.zsh_plugins.txt" ]]; then
    compinit -C -d "$zcd"
  else
    compinit -u -d "$zcd"
    touch "$zcd"  # compinit may not rewrite the dump; reset the 24h clock
  fi
  [[ "$zcd.zwc" -nt "$zcd" ]] || zcompile "$zcd" 2>/dev/null
}

# Make completion:
# - Try exact (case-sensitive) match first.
# - Then fall back to case-insensitive.
# - Accept abbreviations after . or _ or - (ie. f.b -> foo.bar).
# - Substring complete (ie. bar -> foobar).
zstyle ':completion:*' matcher-list '' '+m:{[:lower:]}={[:upper:]}' '+m:{[:upper:]}={[:lower:]}' '+m:{_-}={-_}' 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'

# Allow completion of ..<Tab> to ../ and beyond.
zstyle -e ':completion:*' special-dirs '[[ $PREFIX = (../)#(..) ]] && reply=(..)'

# Use caching to make completion for commands such as dpkg and apt usable.
zstyle ':completion::complete:*' use-cache on
zstyle ':completion::complete:*' cache-path "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompcache"

# fzf-tab setup
zstyle ':completion:*' menu no
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*:descriptions' format '[%d]'
zstyle ':fzf-tab:*' fzf-bindings '`:toggle'
zstyle ':fzf-tab:*' switch-group '<' '>'
zstyle ':fzf-tab:*' fzf-flags --color "$BTI_FZF_COLORS" --bind=tab:accept --border sharp --info=inline --prompt=' ' --marker='• ' --height=~40

# Disable completion of users
zstyle ':completion:*' users

# Only use Host value for ssh completion
if [[ -r "$HOME/.ssh/config" ]]; then
  zstyle ':completion:*:(ssh|scp|ftp|sftp):*' hosts ${${${(@M)${(f)"$(cat $HOME/.ssh/config)"}:#Host *}#Host }:#*[*?]*}
  zstyle ':completion:*:(ssh|scp|ftp|sftp):argument-1:*' tag-order hosts
fi

#------------------------------------------------------------------------------
#-- Plugins/Scripts -----------------------------------------------------------
#------------------------------------------------------------------------------

# Bundle is regenerated in the Completion section when .zsh_plugins.txt
# changes; fzf-tab (in the bundle) needs compinit to have run first
source "$ZDOTDIR/.zsh_plugins.zsh"

ZSH_AUTOSUGGEST_CLEAR_WIDGETS+=bti-magic-enter
ZSH_AUTOSUGGEST_MANUAL_REBIND=1

[[ -r "$ZDOTDIR/themes/catppuccin_mocha-zsh-syntax-highlighting.zsh" ]] &&
  source "$ZDOTDIR/themes/catppuccin_mocha-zsh-syntax-highlighting.zsh"

# Linux fzf script dir varies by distro: Arch, Debian/Ubuntu, Fedora
_fzf_dir=(/usr/share/{fzf,doc/fzf/examples,fzf/shell}/key-bindings.zsh(N:h))

# Using fzf-tab so don't use the default fzf completion
if grep -q "fzf-tab" ${ZDOTDIR:-~}/.zsh_plugins.txt; then
  if [[ "$OSTYPE" == "darwin"* ]]; then
    if [[ ! "$PATH" == */opt/homebrew/opt/fzf/bin* ]]; then
      PATH="${PATH:+${PATH}:}/opt/homebrew/opt/fzf/bin"
    fi
    [[ -r "/opt/homebrew/opt/fzf/shell/key-bindings.zsh" ]] &&
      source "/opt/homebrew/opt/fzf/shell/key-bindings.zsh"
  else
    (( $#_fzf_dir )) && source "$_fzf_dir[1]/key-bindings.zsh"
  fi
else
  if [[ "$OSTYPE" == "darwin"* ]]; then
    source "${XDG_CONFIG_HOME}/fzf/fzf.zsh"
  else
    (( $#_fzf_dir )) && source "$_fzf_dir[1]/key-bindings.zsh"
    [[ -r "$_fzf_dir[1]/completion.zsh" ]] && source "$_fzf_dir[1]/completion.zsh"
  fi
fi
unset _fzf_dir

if command -v zoxide &> /dev/null; then
  eval "$(zoxide init zsh)"
fi

if command -v mise &> /dev/null; then
  eval "$(mise activate zsh)"
fi

# Use fd (https://github.com/sharkdp/fd) instead of the default find
# command for listing path candidates.
# - The first argument to the function ($1) is the base path to start traversal
# - See the source code (completion.{bash,zsh}) for the details.
function _fzf_compgen_path() {
  fd --hidden --follow --exclude ".git" . "$1"
}

# Use fd to generate the list for directory completion
function _fzf_compgen_dir() {
  fd --type d --hidden --follow --exclude ".git" . "$1"
}

#------------------------------------------------------------------------------
#-- Local & Host Specific Options ---------------------------------------------
#------------------------------------------------------------------------------

# Source host-specific rc files
for _rc in $ZDOTDIR/host/${^bti_host_layers}; do
  test -r "$_rc" && source "$_rc"
done
unset _rc

local_rc="$HOME/.zshrc.local"
test -r "$local_rc" && source "$local_rc"
unset local_rc

#------------------------------------------------------------------------------
#-- Prompt --------------------------------------------------------------------
#------------------------------------------------------------------------------

SPROMPT="zsh: correct %F{red}'%R'%f to %F{green}'%r'%f [%B%Uy%u%bes, %B%Un%u%bo, %B%Ue%u%bdit, %B%Ua%u%bbort]? "

[[ ! -f "$ZDOTDIR/.p10k.zsh" ]] || source "$ZDOTDIR/.p10k.zsh"

# Report cwd (OSC 7) so new splits open here. precmd, not chpwd: returning from
# a subshell (e.g. scratch) must re-report the unchanged parent cwd
_osc7_cwd() {
  local LC_ALL=C url c
  for c in ${(s::)${_osc7_dir:-$PWD}}; do
    [[ $c == [[:alnum:]/._~-] ]] && url+=$c || url+=$(printf '%%%02X' "'$c")
  done
  printf '\e]7;file://%s%s\e\\' "$HOST" "$url"
}
autoload -Uz add-zsh-hook
add-zsh-hook precmd _osc7_cwd

#------------------------------------------------------------------------------
#-- Private Mode --------------------------------------------------------------
#------------------------------------------------------------------------------
source "$ZDOTDIR/private.zsh"
