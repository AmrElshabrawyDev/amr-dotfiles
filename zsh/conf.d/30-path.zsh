# === PATH ===
# Keep each entry once, and drop folders that do not exist (a missing folder
# still costs a lookup for every command). (N-/) keeps existing folders only.
typeset -U path
[[ -d $HOME/scoop/shims ]] && path=("$HOME/scoop/shims" $path)
path=(${^path}(N-/))
export PATH
