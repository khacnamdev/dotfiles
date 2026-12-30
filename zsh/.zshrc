# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time Oh My Zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
# ZSH_THEME="robbyrussell"
ZSH_THEME="powerlevel10k/powerlevel10k"

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
# HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
# zstyle ':omz:update' mode reminder  # just remind me to update when it's time

# Uncomment the following line to change how often to auto-update (in days).
# zstyle ':omz:update' frequency 13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
# COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
# HIST_STAMPS="mm/dd/yyyy"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(git zsh-autosuggestions zsh-syntax-highlighting zsh-completions zsh-history-substring-search zsh-nvm fast-syntax-highlighting you-should-use)

source $ZSH/oh-my-zsh.sh

# User configuration

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='vim'
# else
#   export EDITOR='mvim'
# fi

# Compilation flags
# export ARCHFLAGS="-arch x86_64"

# Set personal aliases, overriding those provided by Oh My Zsh libs,
# plugins, and themes. Aliases can be placed here, though Oh My Zsh
# users are encouraged to define aliases within a top-level file in
# the $ZSH_CUSTOM folder, with .zsh extension. Examples:
# - $ZSH_CUSTOM/aliases.zsh
# - $ZSH_CUSTOM/macos.zsh
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"

export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion
export PATH=$PATH:/home/ubuntu/Documents/WebStorm-243.21565.180/bin

nvm use default > /dev/null

# my alias for an easier life

alias s='gnome-control-center'

alias wstorm='/home/ubuntu/Documents/WebStorm-243.21565.180/bin/webstorm.sh'
alias w='/opt/WebStorm-243.26053.12/bin/webstorm.sh'
alias i='/opt/idea/bin/idea.sh'
alias d='/opt/datagrip/bin/datagrip.sh'
alias c='/opt/cursor.AppImage'
alias cu='nohup /opt/cursor.AppImage >/dev/null 2>&1 &'
alias au="/home/ubuntu/augment-vip/.venv/bin/augment-vip"
alias au-clean="/home/ubuntu/augment-vip/augment-vip/.venv/bin/augment-vip clean"
alias au-modify-ids="/home/ubuntu/augment-vip/augment-vip/.venv/bin/augment-vip modify-ids"
alias au-all="/home/ubuntu/augment-vip/augment-vip/.venv/bin/augment-vip all "
# Mở tab mới
alias wt='wezterm cli spawn --cwd "$PWD" >/dev/null 2>&1 || (setsid wezterm start --cwd "$PWD" >/dev/null 2>&1 &)'
# Chia pane sang phải
alias wtr='wezterm cli split-pane --right --cwd "$PWD" >/dev/null 2>&1 || (setsid wezterm start --cwd "$PWD" >/dev/null 2>&1 &)'
# Chia pane xuống dưới
alias wtb='wezterm cli split-pane --bottom --cwd "$PWD" >/dev/null 2>&1 || (setsid wezterm start --cwd "$PWD" >/dev/null 2>&1 &)'

alias run1='yarn start:rs'
# alias run='npm run start:rs'
# alias build='yarn build:rs'
alias runbuild='npx serve -s build'
alias runbuildhttpserver='npx serve -s build'
alias run='pnpm run dev --host'
# sbt clean compile dist
# unzip target/universal/ten-app-1.0.zip
# cd ten-app-1.0
# bin/ten-app -Dhttp.port=9000

# run project 
# rm -rf /home/namnk/vht_os/build-vtracking/vtracking-1.0-SNAPSHOT && \
# unzip ./target/universal/vtracking-1.0-SNAPSHOT.zip -d /home/namnk/vht_os/build-vtracking && \
# cd /home/namnk/vht_os/build-vtracking/vtracking-1.0-SNAPSHOT && \
# chmod +x bin/vtracking && \
# bin/vtracking -Dhttp.port=4442

# alias build='sbt clean compile dist'
# alias runbuild='/home/namnk/vht_os/build-vtracking/deploy.sh'
# alias iconbuild='/home/namnk/vht_os/icon-vtracking/deploy.sh'
alias build='pnpm build --mode production'
alias runbuild='pnpm run preview'
alias iconbuild='/home/namnk/vht_os/icon-vtracking/deploy.sh'

alias swap='sudo swapoff -a && sudo swapon -a'

alias ogc='google-chrome'
alias os='code ~/.zshrc'
alias ss='source ~/.zshrc'
alias ow='code ~/.wezterm.lua'
alias ob='code ~/.byobu'
alias bs='byobu-source'
alias cur='cursor'
alias cm='cat ~/commands.md'

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# git clone https://github.com/zsh-users/zsh-autosuggestions \
#   ~/.oh-my-zsh/custom/plugins/zsh-autosuggestions

# git clone https://github.com/zsh-users/zsh-syntax-highlighting \
#   ~/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting

# git clone https://github.com/zsh-users/zsh-completions \
#   ~/.oh-my-zsh/custom/plugins/zsh-completions

# git clone https://github.com/zsh-users/zsh-history-substring-search \
#   ~/.oh-my-zsh/custom/plugins/zsh-history-substring-search

# git clone https://github.com/lukechilds/zsh-nvm \
#   ~/.oh-my-zsh/custom/plugins/zsh-nvm

# git clone https://github.com/zdharma-continuum/fast-syntax-highlighting \
#   ~/.oh-my-zsh/custom/plugins/fast-syntax-highlighting

# git clone https://github.com/MichaelAquilina/zsh-you-should-use \
#   ~/.oh-my-zsh/custom/plugins/you-should-use

# git clone --depth=1 https://github.com/romkatv/powerlevel10k.git \
#   ~/.oh-my-zsh/custom/themes/powerlevel10k

# git config --global core.editor "code --wait"
# git config --global core.editor "code --wait --reuse-window"
# git config --global core.editor "vim"
# git config --global core.editor "nano"

# git config --global --list  

#  vmware-hgfsclient
#sudo fusermount -u /mnt/hgfs
# sudo mount -t fuse.vmhgfs-fuse .host:/ /mnt/hgfs -o allow_other
# ls /mnt/hgfs

# git update-index --skip-worktree .vscode/settings.json
# git rm --cached .vscode/settings.json
# git ls-files .vscode/settings.json
# git update-index --skip-worktree .gitignore
# git ls-files -v | grep '^S' // xem danh sách đã skip worktree
# git update-index --no-skip-worktree .gitignore

# git update-index --no-skip-worktree .gitignore
# git config credential.helper 'cache --timeout=43200'

# git checkout staging

# git update-index --skip-worktree .gitignore

# git branch -a | grep <branch-name> 
# git branch -D feature/user-management
# git push origin --delete feature/user-management

# nvm alias default 20

# fuser -k 4442/tcp
# lsof -i :4442

# java -version
# javac -version
# echo $JAVA_HOME
# sudo update-alternatives --config java
# sudo update-alternatives --config javac
alias ws='webstorm'
alias ij='idea'


# Added by Antigravity CLI installer
export PATH="/home/namnk/.local/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"
#agy -c
#agy conversations list --sort age --limit 50
#agy --conversation <conver_id>
#~/.gemini/antigravity-cli/

#THIS MUST BE AT THE END OF THE FILE FOR SDKMAN TO WORK!!!
export SDKMAN_DIR="$HOME/.sdkman"
[[ -s "$HOME/.sdkman/bin/sdkman-init.sh" ]] && source "$HOME/.sdkman/bin/sdkman-init.sh"

export PATH="$PATH:/opt/nvim-linux-x86_64/bin"

# pnpm
export PNPM_HOME="/home/namnk/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac
# pnpm end
___MY_VMOPTIONS_SHELL_FILE="${HOME}/.jetbrains.vmoptions.sh"; if [ -f "${___MY_VMOPTIONS_SHELL_FILE}" ]; then . "${___MY_VMOPTIONS_SHELL_FILE}"; fi

export HISTTIMEFORMAT="%Y-%m-%d %H:%M:%S "

fpath=(~/.zsh/completions $fpath)
autoload -U compinit && compinit
