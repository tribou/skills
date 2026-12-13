#!/usr/bin/env bats

setup() {
  load 'test_helper/common_setup'
  common_setup
  REPO="$(cd "$REPO_ROOT" && pwd -P)"
  abi="$("$REPO/evals/confine" --abi)"
  [ "$abi" -ge 4 ] || skip "this kernel has no Landlock 4"
  ROOT="$BATS_TEST_TMPDIR"
  mkdir -p "$ROOT/allowed" "$ROOT/readonly" "$ROOT/elsewhere"
  echo secret > "$ROOT/elsewhere/answer"
  echo tool > "$ROOT/readonly/tool"
}

@test "confine: a confined command reads and writes where it is allowed" {
  run "$REPO/evals/confine" --rw "$ROOT/allowed" --ro "$ROOT/readonly" -- \
    bash -c "cat '$ROOT/readonly/tool' && echo made > '$ROOT/allowed/new' && cat '$ROOT/allowed/new'"
  [ "$status" -eq 0 ]
  [ "$output" = "tool
made" ]
}

@test "confine: a confined command cannot read or list a folder it was not given" {
  run "$REPO/evals/confine" --rw "$ROOT/allowed" -- cat "$ROOT/elsewhere/answer"
  [ "$status" -ne 0 ]
  [[ "$output" == "cat: $ROOT/elsewhere/answer: Permission denied" ]]
  run "$REPO/evals/confine" --rw "$ROOT/allowed" -- ls "$ROOT/elsewhere"
  [ "$status" -ne 0 ]
  [[ "$output" == *"Permission denied"* ]]
  [[ "$output" != *Traceback* ]]
}

@test "confine: a read-only path cannot be written" {
  run "$REPO/evals/confine" --ro "$ROOT/readonly" -- bash -c "echo x > '$ROOT/readonly/tool'"
  [ "$status" -ne 0 ]
  [[ "$output" == *"$ROOT/readonly/tool: Permission denied"* ]]
  [ "$(cat "$ROOT/readonly/tool")" = tool ]
}

@test "confine: a confined command cannot open a Unix or MPTCP socket, so it cannot ask an unconfined service to read for it" {
  py="$(python3 -c 'import sys; print(sys.base_prefix)')"
  run "$REPO/evals/confine" --ro "$py" -- python3 -c 'import socket; socket.socket(socket.AF_UNIX)'
  [ "$status" -ne 0 ]
  [[ "$output" == *PermissionError* ]]
  run "$REPO/evals/confine" --ro "$py" -- python3 -c 'import socket; socket.socket(socket.AF_INET, socket.SOCK_STREAM, 262)'
  [ "$status" -ne 0 ]
  [[ "$output" == *PermissionError* ]]
  run "$REPO/evals/confine" --ro "$py" -- python3 -c 'import socket
socket.socket(socket.AF_INET)
socket.socket(socket.AF_INET6, socket.SOCK_DGRAM)
socket.socket(socket.AF_NETLINK, socket.SOCK_RAW)
print("ok")'
  [ "$output" = ok ]
}

@test "confine: a confined command connects over TCP only to the ports it is given" {
  py="$(python3 -c 'import sys; print(sys.base_prefix)')"
  python3 -c 'import socket,time; s=socket.socket(); s.bind(("127.0.0.1",0)); s.listen(); print(s.getsockname()[1], flush=True); time.sleep(30)' > "$ROOT/port" &
  listener=$!
  until [ -s "$ROOT/port" ]; do :; done
  port="$(cat "$ROOT/port")"
  run "$REPO/evals/confine" --tcp 443 -- bash -c "exec 3<>/dev/tcp/127.0.0.1/$port"
  blocked="$status $output"
  run "$REPO/evals/confine" --tcp "$port" -- bash -c "exec 3<>/dev/tcp/127.0.0.1/$port && echo connected"
  kill "$listener"
  [[ "$blocked" == 1*"Permission denied"* ]]
  [ "$output" = connected ]
}
