# Shared by the session hooks. Session files are named sessions/<date>_<nn>.md: the day's
# n-th session, two digits, counted from 01 (user, 2026-10-06). Every older
# SESSION_<date>[_<HHMM>].md file was renamed to that scheme on 2026-10-06; the SESSION_
# pattern below is only a fallback for a stray one.

# Every session file, oldest first. On one day the old SESSION_ files come before the
# numbered ones (the numbering started after them), and _10 sorts after _9.
sessions_sorted() {
  local dir=${1:-sessions}
  find "$dir" -maxdepth 1 \( -name 'SESSION_[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]*.md' \
       -o -name '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]_*.md' \) 2>/dev/null \
    | sed 's|^\./||' \
    | awk '{ b = $0; sub(/.*\//, "", b); sub(/\.md$/, "", b)
             if (b ~ /^SESSION_/) { sub(/^SESSION_/, "", b); k = substr(b, 1, 10) " 0 " substr(b, 12) }
             else                 { k = substr(b, 1, 10) sprintf(" 1 %06d", substr(b, 12) + 0) }
             print k "\t" $0 }' \
    | sort | cut -f2
}

# Next free sessions/<date>_<nn>.md for today.
next_session_file() {
  local dir=${1:-sessions} today n=0 f m
  today=$(date +%F)
  for f in "$dir/${today}"_*.md; do
    [[ -e "$f" ]] || continue
    m=$(basename "$f" .md); m=${m#"${today}_"}
    [[ "$m" =~ ^[0-9]+$ ]] && (( 10#$m > n )) && n=$((10#$m))
  done
  printf '%s/%s_%02d.md\n' "$dir" "$today" $((n + 1))
}
