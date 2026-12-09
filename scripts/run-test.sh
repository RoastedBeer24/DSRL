#!/usr/bin/env bash
# 게임을 가상 화면에서 띄워 단계(--test)를 실행한다. 사용: scripts/run-test.sh "<단계>" [창크기] [추가 인자...]
# 단계 문법은 game/core/tester.gd 참고. Godot 실행 파일은 GODOT 환경 변수(기본 /opt/godot/godot).
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STEPS="$1"; SIZE="${2:-540x960}"; shift; shift || true
timeout "${TEST_TIMEOUT:-90}" xvfb-run -a -s "-screen 0 1920x1200x24" "${GODOT:-/opt/godot/godot}" --path "$ROOT" --rendering-driver opengl3 "$@" -- --size="$SIZE" --test="$STEPS" 2>&1 \
  | grep -vE "ALSA|audio_driver|audio_server|^$|Godot Engine|OpenGL API"
