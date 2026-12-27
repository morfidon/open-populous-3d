#!/bin/sh
# Builds game/native/libarmy for the system it runs on (Linux or macOS).
set -e
cd "$(dirname "$0")"
mkdir -p ../game/native
# -ffp-contract=off keeps every rounding step the engine's own.
flags="-std=c++17 -O2 -ffp-contract=off -fPIC -fvisibility=hidden ArmyKernel.cpp Cores.cpp"
case "$(uname -s)" in
Darwin)
	c++ "-ffile-prefix-map=$PWD=." $flags -dynamiclib -arch arm64 -arch x86_64 -mmacosx-version-min=11.0 -Wl,-install_name,@rpath/libarmy.macos.universal.dylib -Wl,-x -o ../game/native/libarmy.macos.universal.dylib ;;
*)
	${CXX:-g++} "-ffile-prefix-map=$PWD=." $flags -shared -static-libstdc++ -static-libgcc -s -o ../game/native/libarmy.linux.x86_64.so ;;
esac
