# === History ===
HISTSIZE=10000
SAVEHIST=10000
setopt HIST_IGNORE_ALL_DUPS  # keep only the newest copy of a repeated command
setopt HIST_SAVE_NO_DUPS     # never write duplicates to the file
setopt HIST_REDUCE_BLANKS    # remove extra spaces
setopt EXTENDED_HISTORY      # save a timestamp with each command
# Share history between open tabs (SHARE_HISTORY replaces INC_APPEND_HISTORY)
unsetopt INC_APPEND_HISTORY INC_APPEND_HISTORY_TIME
setopt SHARE_HISTORY
