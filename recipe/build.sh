#!/bin/bash

set -euxo pipefail

export CFLAGS="${CFLAGS} -DNDEBUG"
export CXXFLAGS="${CXXFLAGS} -DNDEBUG"

# The bazel package ships its install base with mtimes set far in the
# future; bazel treats the files as corrupt once those dates come too close.
find "${BUILD_PREFIX}/share/bazel/install" -type f -exec touch -m -t "$(( $(date +%Y) + 10 ))01010000" {} +

source gen-bazel-toolchain

cat >> .bazelrc <<EOF
build --crosstool_top=//bazel_toolchain:toolchain
build --logging=6
build --verbose_failures
build --toolchain_resolution_debug
build --local_cpu_resources=${CPU_COUNT}"
EOF

if [[ "${target_platform}" == "osx-arm64" ]]; then
  echo "build --cpu=${TARGET_CPU}" >> .bazelrc
fi

if [[ "${target_platform}" == osx-* ]]; then
  echo "build --linkopt=-Wl,-undefined,dynamic_lookup" >> .bazelrc
fi

cat .bazelrc

$PYTHON -m pip install . -vv --no-deps

# Clean up to speedup postprocessing
pushd build
bazel clean
popd

bazel shutdown
