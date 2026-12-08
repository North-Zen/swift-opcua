#!/usr/bin/env bash
# Fetch/build open62541 from Conan Center and emit pkg-config files into ./.conan
set -euo pipefail
cd "$(dirname "$0")/.."
# On Linux Conan builds with GCC, and open62541 turns on LTO by default. GCC's LTO objects hold GIMPLE bytecode that
# SwiftPM's clang-based link cannot read (every symbol looks "undefined"), so switch IPO off there.
# (A build recipe's package id ignores this setting: if you built before, run `conan remove "open62541/*" -c` first.)
extra=()
[ "$(uname)" = Linux ] && extra=(-c 'tools.cmake.cmaketoolchain:extra_variables={"CMAKE_INTERPROCEDURAL_OPTIMIZATION": "OFF"}')
conan profile detect --exist-ok >/dev/null
conan install . --output-folder=.conan --build=missing -s build_type=Release ${extra[@]+"${extra[@]}"}
echo
echo "Done. Now run:  source scripts/env.sh && swift build"
