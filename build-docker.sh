#!/bin/sh
# Builds ColAndreas.so (Linux, static Bullet) and ColAndreas.dll (Windows, mingw) into ./out.
# Run from the repository root:
#   docker run --rm -v "$PWD:/src" i386/debian:bookworm sh /src/build-docker.sh
set -e
apt-get update -qq
apt-get install -y -qq --no-install-recommends cmake make g++ git ca-certificates g++-mingw-w64-i686 >/dev/null

[ -d /bullet ] || git clone -q --depth 1 -b 2.89 https://github.com/bulletphysics/bullet3 /bullet
BOPTS="-DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DBUILD_DEMOS=OFF -DBUILD_UNIT_TESTS=OFF -DBUILD_BULLET2_DEMOS=OFF -DBUILD_EXTRAS=OFF -DBUILD_CPU_DEMOS=OFF -DBUILD_OPENGL3_DEMOS=OFF -DBUILD_PYBULLET=OFF -DBUILD_ENET=OFF -DBUILD_CLSOCKET=OFF -DBUILD_BULLET3=OFF -DINSTALL_LIBS=ON -DUSE_GRAPHICAL_BENCHMARK=OFF"

# --- Linux
cmake -S /bullet -B /bl $BOPTS -DCMAKE_INSTALL_PREFIX=/bl-inst >/dev/null
make -C /bl -j"$(nproc)" install >/dev/null
SRC="/src/src/*.cpp /src/src/SDK/*.cpp"
INC="-I/src/src -I/src/src/SDK -I/src/src/SDK/amx -I/bl-inst/include/bullet"
DEF='-DCA_VERSION="v1.5.0-bw" -DCA_DATABASE_VERSION=2 -DHAVE_STDINT_H -include cstdint -include cstddef'
mkdir -p /src/out
g++ -m32 -O2 -std=c++11 -fPIC -shared -DLINUX $DEF $INC $SRC -Wno-write-strings \
    -L/bl-inst/lib -lBulletDynamics -lBulletCollision -lLinearMath -static-libgcc -static-libstdc++ -s -o /src/out/ColAndreas.so

# --- Windows (mingw)
cmake -S /bullet -B /bw $BOPTS -DCMAKE_SYSTEM_NAME=Windows -DCMAKE_C_COMPILER=i686-w64-mingw32-gcc -DCMAKE_CXX_COMPILER=i686-w64-mingw32-g++ -DCMAKE_INSTALL_PREFIX=/bw-inst >/dev/null
make -C /bw -j"$(nproc)" install >/dev/null
i686-w64-mingw32-g++ -O2 -std=c++11 -shared -DWIN32 -D_WIN32 -D__int32_t=int32_t -D__uint32_t=uint32_t $DEF -I/src/src -I/src/src/SDK -I/src/src/SDK/amx -I/bw-inst/include/bullet $SRC /src/src/ColAndreas.def \
    -L/bw-inst/lib -lBulletDynamics -lBulletCollision -lLinearMath -static -static-libgcc -static-libstdc++ -Wl,--kill-at -s -o /src/out/ColAndreas.dll
ls -la /src/out
