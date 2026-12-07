#!/bin/bash
# Uso: ./build_ships.sh ["TEXTO"]  ->  build/ships.rom   (naves que construyen el logo a disparos)
set -e
cd "$(dirname "$0")"
mkdir -p build
python3 src/gen_ships.py "$@"
tools/n80/N80 src/ships.asm build/ships.rom | grep -E "ERROR|written"
