#######################################################################
# p: find any project and cd into it, run it, edit it or open it on GitHub.
#
# The list is built fresh on every call by p_list.py (local repos, folders
# Claude worked in, GitHub repos of every gh account); only the GitHub part
# is cached. Default view is local projects, most recently touched first;
# ctrl-a adds GitHub-only and gone projects. A green ● means the repo has a
# Makefile, so ctrl-r (make run) will work.
#######################################################################

# Resolve the script next to this file, through the ~/.config symlink.
_P_LIST="${${(%):-%x}:A:h}/p_list.py"
# System Python: the pyenv shim adds a noticeable delay to every keypress reload.
_P_PY=/usr/bin/python3; [ -x "$_P_PY" ] || _P_PY=python3
unalias p 2>/dev/null

p() {
  local out key line target url acct
  out=$($_P_PY -I "$_P_LIST" | fzf --ansi --delimiter=$'\t' --with-nth=1,2,3 \
      --query="$*" --tiebreak=index --expect=ctrl-r,ctrl-o,ctrl-g \
      --header='enter cd · ctrl-r run · ctrl-o edit · ctrl-g github · ctrl-a all · ctrl-l local' \
      --bind="ctrl-a:reload($_P_PY -I '$_P_LIST' --all)" \
      --bind="ctrl-l:reload($_P_PY -I '$_P_LIST')" \
      --preview="$_P_PY -I '$_P_LIST' --preview {4} {5}" \
      --preview-window=right:50%:wrap) || return
  key=${out%%$'\n'*}
  line=${out#*$'\n'}
  target=$(cut -f4 <<< "$line")
  url=$(cut -f5 <<< "$line")
  acct=$(cut -f6 <<< "$line")

  if [ "$key" = ctrl-g ]; then
    [ -n "$url" ] && open "$url" || echo "p: no GitHub remote"
    return
  fi

  # Only on GitHub: clone it with the account that owns it, then carry on.
  if [ -z "$target" ]; then
    target="$HOME/Programming/${url:t}"
    echo "p: cloning ${url} into ${target/#$HOME/~}"
    GH_TOKEN=$(gh auth token --user "$acct") gh repo clone "$url" "$target" || return
  fi

  if [ ! -d "$target" ]; then
    echo "p: ${target/#$HOME/~} no longer exists"
    return 1
  fi

  cd "$target" || return
  case "$key" in
    ctrl-o) "$EDITOR" . ;;
    ctrl-r)
      if [ -f Makefile ]; then make run
      elif [ -f package.json ] && grep -q '"dev"' package.json; then npm run dev
      elif [ -f package.json ]; then npm start
      else echo "p: no Makefile or package.json here, nothing to run"
      fi ;;
  esac
}
