#!/bin/bash
set -ex

# osx: VW's find_external_library(OPENBLAS) globs ${PREFIX}/lib/libopenblas.dylib,
# but some osx conda libopenblas builds ship only the versioned .0.dylib with no
# unversioned symlink -> cmake "list GET given empty list". Create the symlink.
if [ "$(uname)" = "Darwin" ] && [ ! -e "${PREFIX}/lib/libopenblas.dylib" ]; then
    ob=$(cd "${PREFIX}/lib" && ls libopenblas.*.dylib libopenblasp-*.dylib 2>/dev/null | head -1)
    [ -n "$ob" ] && ln -sf "$ob" "${PREFIX}/lib/libopenblas.dylib"
fi

# Mac: the VW CMakeLists.txt sets CMAKE_EXE_LINKER_FLAGS outright, which drops
# conda's LDFLAGS (-L$PREFIX/lib), so the -lomp that -fopenmp adds is not found.
# Append instead. VW after 3.8.0 does this in its source (VW commit b4f10960),
# so this block is then a no-op and can be removed.
if [ "$(uname)" = "Darwin" ]; then
    perl -i -pe 's/^set\(CMAKE_EXE_LINKER_FLAGS "-pthread -lpthread"\)/set(CMAKE_EXE_LINKER_FLAGS "\$\{CMAKE_EXE_LINKER_FLAGS\} -pthread -lpthread")/' CMakeLists.txt
    grep -F 'set(CMAKE_EXE_LINKER_FLAGS "${CMAKE_EXE_LINKER_FLAGS} -pthread -lpthread")' CMakeLists.txt
fi

mkdir -p build && cd build
cmake ..                                         \
    -DCMAKE_PREFIX_PATH=${PREFIX}                \
    -DCMAKE_INSTALL_PREFIX=${PREFIX}             \
    -DASP_DEPS_DIR=${PREFIX}                     \
    -DUSE_OPENEXR=OFF                            \
    -DCMAKE_VERBOSE_MAKEFILE=ON
make -j${CPU_COUNT} install
