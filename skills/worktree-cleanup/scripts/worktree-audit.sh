#!/usr/bin/env bash
# Read-only worktree prune audit. Classifies every git worktree by size, merge
# state, uncommitted work, remote/PR state, whether a process runs in it, and
# the most recent Claude Code or opencode session that worked in it. Emits a
# table sorted by size with a suggested bucket. Never deletes anything;
# deletion stays a gated step in the worktree-cleanup skill. Linux and macOS.
#
# Usage: worktree-audit.sh [-b|--base <ref>] [repo-path]
#   repo-path defaults to the current repo.
#   -b sets the ref the MERGED column checks against (e.g. origin/integration).
#   Without it the base is origin/HEAD, then origin/main, then origin/master.
#   origin/HEAD is the remote's default branch, not necessarily the branch PRs
#   merge into; pass -b when they differ.
set -u

base=""
while [ $# -gt 0 ]; do
	case "$1" in
	-b|--base) [ $# -ge 2 ] || { echo "error: $1 needs a ref" >&2; exit 2; }; base="$2"; shift 2 ;;
	-h|--help) sed -n '2,/^set -u/p' "$0" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
	-*) echo "error: unknown option: $1" >&2; exit 2 ;;
	*) break ;;
	esac
done

repo="${1:-$(git rev-parse --show-toplevel 2>/dev/null)}"
[ -z "$repo" ] && { echo "not in a git repo; pass a repo path" >&2; exit 1; }
cd "$repo" || exit 1
git rev-parse --git-dir >/dev/null 2>&1 || { echo "error: not a git repo: $repo" >&2; exit 1; }

# Main worktree is the first entry; everything else is a candidate.
main_wt=$(git worktree list --porcelain | sed -n 's/^worktree //p' | head -1)

if [ -z "$base" ]; then
	for cand in "$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null)" origin/main origin/master; do
		[ -n "$cand" ] && git rev-parse --verify --quiet "$cand^{commit}" >/dev/null && { base="$cand"; break; }
	done
	[ -z "$base" ] && { echo "error: no base ref (origin/HEAD, origin/main, origin/master all missing); pass -b <ref>" >&2; exit 1; }
	echo "warn: no -b given; MERGED checks against $base" >&2
fi

# The base drives the merge check. The fetch is best-effort (stale is fine for
# a first pass) and runs before the check, since -b may name a branch not
# fetched yet. The explicit refspec creates it even in a single-branch clone.
case "$base" in
origin/*) git fetch origin "+refs/heads/${base#origin/}:refs/remotes/$base" --quiet 2>/dev/null \
	|| echo "warn: could not fetch $base; merged column may be stale" >&2 ;;
esac
git rev-parse --verify --quiet "$base^{commit}" >/dev/null 2>&1 || { echo "error: base ref not found: $base" >&2; exit 1; }

# GNU coreutils (Linux, Homebrew gnubin) reads `stat -f` as file system status
# and `date -r` as a file, so pick the stat and date flags once.
if stat -c %Y / >/dev/null 2>&1; then
	stat_fmt=(-c '%Y %n'); fmt_day() { date -d "@$1" '+%Y-%m-%d'; }
else
	stat_fmt=(-f '%m %N'); fmt_day() { date -r "$1" '+%Y-%m-%d'; }
fi

# PR state by branch, fetched once as [{number, state, head}] with a lowercase
# state. Empty when gh can't read this repo's PRs.
prs=$(mktemp)
if raw=$(gh pr list --author "@me" --state all --limit 1000 \
	--json number,state,headRefName 2>/dev/null); then
	printf '%s' "$raw" | jq '[.[] | {number, state: (.state | ascii_downcase), head: .headRefName}]' > "$prs" 2>/dev/null
fi
[ -s "$prs" ] || echo "[]" > "$prs"

# Claude Code keeps transcripts in ~/.claude/projects/<path with every
# character that isn't a letter or digit turned into ->/.
# A session started in the main checkout that works in a worktree names the
# worktree path in its transcript; one started in the worktree has its own dir.
cc_dir() { printf '%s/.claude/projects/%s' "$HOME" "$(printf '%s' "$1" | sed 's/[^a-zA-Z0-9]/-/g')"; }
transcripts=$(cc_dir "$main_wt")
# opencode v2 keeps sessions in a SQLite database with each session's directory.
oc_db="${XDG_DATA_HOME:-$HOME/.local/share}/opencode/opencode.db"
now=$(date +%s)

# Newest mtime (epoch seconds) of the files given on stdin, or nothing.
newest_mtime() { xargs stat "${stat_fmt[@]}" 2>/dev/null | sort -rn | head -1 | awk '{print $1}'; }

# Yes when any process has its working directory inside the worktree.
in_use() {
	if [ -d /proc ]; then
		for c in /proc/[0-9]*/cwd; do
			t=$(readlink "$c" 2>/dev/null) || continue
			case "$t" in "$1" | "$1"/*) echo yes; return ;; esac
		done
	elif command -v lsof >/dev/null 2>&1; then
		lsof -a -d cwd -Fn 2>/dev/null | sed -n 's/^n//p' | while read -r t; do
			case "$t" in "$1" | "$1"/*) echo yes; break ;; esac
		done | grep -q yes && { echo yes; return; }
	fi
	echo no
}

echo "# base: $base"
printf "SIZE\tAGE\tMERGED\tDIRTY\tREMOTE\tPR\tIN_USE\tLAST_CHAT\tBUCKET\tWORKTREE\n"

git worktree list --porcelain | sed -n 's/^worktree //p' | while IFS= read -r wt; do
	[ "$wt" = "$main_wt" ] && continue

	size=$(du -sh "$wt" 2>/dev/null | awk '{print $1}')
	head=$(git -C "$wt" rev-parse HEAD 2>/dev/null)
	head_ts=$(git -C "$wt" log -1 --format='%ct' HEAD 2>/dev/null || echo 0)
	age=$([ "$head_ts" -gt 0 ] 2>/dev/null && echo "$(( (now - head_ts) / 86400 ))d" || echo "?")

	# Squash-merged branches are not ancestors of the base, so PR state is the
	# real signal; merge-base only catches fast-forward/rebase merges.
	git merge-base --is-ancestor "$head" "$base" 2>/dev/null && merged=YES || merged=no

	# Distinguish real WIP (tracked edits) from disposable untracked scratch.
	porcelain=$(git -C "$wt" status --porcelain 2>/dev/null)
	if [ -z "$porcelain" ]; then dirty=clean
	elif printf '%s\n' "$porcelain" | grep -qv '^??'; then
		dirty="wip:$(printf '%s\n' "$porcelain" | grep -cv '^??')"
	else dirty="scratch:$(printf '%s\n' "$porcelain" | grep -c '^??')"; fi

	branch=$(git -C "$wt" symbolic-ref --quiet --short HEAD 2>/dev/null || echo "")
	if [ -z "$branch" ]; then remote=detached
	elif git -C "$wt" show-ref --verify --quiet "refs/remotes/origin/$branch"; then
		[ "$(git -C "$wt" rev-parse "origin/$branch" 2>/dev/null)" = "$head" ] \
			&& remote=pushed \
			|| remote="ahead$(git -C "$wt" rev-list --count "origin/$branch..HEAD" 2>/dev/null)"
	else remote=no-remote; fi

	pr=$([ -n "$branch" ] && jq -r --arg b "$branch" \
		'.[] | select(.head==$b) | "#\(.number)/\(.state)"' "$prs" 2>/dev/null | head -1)
	[ -z "$pr" ] && pr="-"

	# Most recent session that worked in this worktree. Match the path followed
	# by "/" or a quote so glint-482 does not match glint-482-r37.
	last="-"; last_ts=0; oc_failed=no
	cands=""
	if [ -d "$transcripts" ] && command -v grep >/dev/null; then
		t=$(grep -rlF -e "${wt}/" -e "${wt}\"" "$transcripts" --include='*.jsonl' 2>/dev/null | newest_mtime)
		cands="$cands ${t:-0}"
	fi
	own=$(cc_dir "$wt")
	if [ -d "$own" ]; then
		t=$(find "$own" -name '*.jsonl' 2>/dev/null | newest_mtime)
		cands="$cands ${t:-0}"
	fi
	if [ -f "$oc_db" ]; then
		esc=$(printf '%s' "$wt" | sed "s/'/''/g")
		t=$(sqlite3 -readonly "$oc_db" "select max(time_updated)/1000 from session_v2 where directory = '$esc' or directory like '$esc/%'") || oc_failed=yes
		cands="$cands ${t:-0}"
	fi
	for t in $cands; do [ "$t" -gt "$last_ts" ] 2>/dev/null && last_ts=$t; done
	[ "$last_ts" -gt 0 ] && last=$(fmt_day "$last_ts" 2>/dev/null)
	use=$(in_use "$wt")
	recent=$([ "$last_ts" -gt 0 ] 2>/dev/null && [ $(( (now - last_ts) / 86400 )) -le 4 ] && echo yes || echo no)
	# A failed query can hide a recent chat, so it must not lead to "safe".
	[ "$oc_failed$recent" = yesno ] && { last=unknown; recent=yes; }

	case "$dirty$use" in wip:*) bucket=hold-wip ;; *yes) bucket=hold-in-use ;; *)
		case "$pr" in */open|*/draft) bucket=hold-open-pr ;; *)
			if [ "$recent" = yes ]; then bucket=verify-recent-chat
			elif [ "$merged" = YES ] || [ "$pr" != "-" ]; then bucket=safe
			else bucket=review; fi ;;
		esac ;;
	esac

	printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
		"$size" "$age" "$merged" "$dirty" "$remote" "$pr" "$use" "$last" "$bucket" "$wt"
done | sort -t$'\t' -k1,1 -rh

rm -f "$prs"
