set -e fish_user_paths
set -U fish_user_paths /usr/local/bin/ $HOME/.cargo/bin $HOME/.pub-cache/bin $HOME/.local/bin $HOME/Developments/flutter/sdk/flutter/bin $HOME/.yarn/bin:$HOME/.config/yarn/global/node_modules/.bin:$PATH $fish_user_paths

set fish_greeting ""
set fish_history ""
set -gx TERM xterm-256color
# Set EDITOR/VISUAL as emacs
# set EDITOR emacsclient -c -a emacs
# set VISUAL emacsclient -c -a emacs
# `alias vim nvim` does not reach $EDITOR, and there is no ~/.vimrc on this box —
# git and reviewr were both opening bare vim.
set -gx EDITOR nvim
set -gx VISUAL nvim
set -gx ANDROID_HOME $HOME/Android/Sdk/
set -gx PATH $ANDROID_HOME/platform-tools $PATH
set -gx CHROME_EXECUTABLE /usr/bin/chromium
set -gx PATH /usr/bin $PATH

# theme
set -g theme_color_scheme terminal-dark
set -g fish_prompt_pwd_dir_lenght 1
set -g theme_display_user yes
set -g theme_hide_hostname no
set -g theme_hostname always

set -g fish_cursor_default block
set -g fish_cursor_insert block
set -g fish_cursor_replace block
set -g fish_cursor_visual block

function fish_user_key_bindings
    fish_vi_key_bindings
end

# herdr numbers its tabs; name each one after the directory of the pane that last
# cd'd in it, like tmux's automatic-rename. A name set with prefix+r sticks: only
# a bare number or the name this hook set last gets replaced.
if set -q HERDR_PANE_ID
    function __herdr_tab_name --on-variable PWD
        # Look the tab up each time: HERDR_TAB_ID goes stale if the pane is moved
        set -l tab (herdr pane get $HERDR_PANE_ID 2>/dev/null | jq -r '.result.pane.tab_id // empty')
        test -n "$tab"; or return
        set -l label (herdr tab get $tab 2>/dev/null | jq -r '.result.tab.label // empty')
        set -l mark $XDG_RUNTIME_DIR/herdr-tab-names/(string replace -a : _ $tab)
        set -l name (path basename -- $PWD)
        test "$PWD" = "$HOME"; and set name '~'
        test "$label" = "$name"; and return
        if string match -qr '^\d+$' -- $label; or test "$label" = "$(cat $mark 2>/dev/null)"
            herdr tab rename $tab $name >/dev/null 2>&1
            mkdir -p (path dirname $mark)
            echo $name >$mark
        end
    end
    __herdr_tab_name
end

function zd
    set -l dir (find ~/Projects/ -mindepth 1 -maxdepth 1 -type d -print 2> /dev/null | fzf-tmux -p --reverse)
    if test -n "$dir"
        cd "$dir"
    end
end

function dump
    set -l dir (find ~/dumps -mindepth 1 -maxdepth 1 -type d -print 2> /dev/null | fzf-tmux -p --reverse)
    if test -n "$dir"
        cd "$dir"
    end
end

function til
    set -l selection (find ~/Documents/til/ -mindepth 1 -maxdepth 2 \( -type d -o -type f \) -print 2> /dev/null | fzf-tmux -p --reverse)
    if test -n "$selection"
        nvim "$selection"
    end
end

# aliases
alias ls 'eza -l --color=always --group-directories-first --icons=auto'
alias la 'eza -aG --color=always --group-directories-first --icons=auto'
alias ll 'eza -al --color=always --group-directories-first --icons=auto'
alias vim nvim
alias nw nvim-watch
# alias vim lvim
alias em '/usr/bin/emacs -nw'
# alias rm 'rm -rf'
alias rm trash
alias mv 'mv -f'
alias cp 'cp -rf'
alias gs 'git status -s'
alias gc 'git commit '
alias ga 'git add '
alias gl 'git log --oneline'
alias gp 'git push'
alias gd 'git diff'
alias youtube-dl-music 'youtube-dl --extract-audio --audio-format mp3'
# alias mpvid 'devour mpv'
# alias sxiv 'devour sxiv'
# alias zathura 'devour zathura'
# alias clear 'clear && colorscript -e 35'
alias checkupdates 'checkupdates | less'
alias . 'tmux new-session -s 1'
# alias how-old-am-i "sudo dumpe2fs $(mount | grep 'on \/ ' | awk '{print $1}') | grep 'Filesystem created:'"
# alias xampp-start 'sudo xampp startapache; sudo xampp startmysql'
# alias dev 'tmux new-session \; split-window -v -l 30% \; split-window -h'
alias z yazi
alias gg lazygit
alias zz 'du -sh'
alias doominstall '~/.config/emacs/bin/doom install'

# if status --is-login
#   if test -z "$DISPLAY" -a $XDG_VTNR = 1
#     exec startx -- -keeptty 
#   end
# end

# Package name: shell-color-scripts
# colorscript -r

# fisher install IlanCosman/tide@v5 (Fish prompt)
# Remove comment below if not using custom prompt (fisher/tide)
starship init fish | source
