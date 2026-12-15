#!/bin/bash

set -euxo pipefail

export CFLAGS="${CFLAGS} -DNDEBUG"
export CXXFLAGS="${CXXFLAGS} -DNDEBUG"

# The bazel package ships its install base with mtimes set far in the
# future; bazel treats the files as corrupt once those dates come too close.
find "${BUILD_PREFIX}/share/bazel/install" -type f -exec touch -m -t "$(( $(date +%Y) + 10 ))01010000" {} +

source gen-bazel-toolchain

# bazel-toolchain >=0.5 loads @rules_cc and @platforms, which labmaze's
# WORKSPACE does not provide.
cat > MODULE.bazel <<EOF
bazel_dep(name = "platforms", version = "1.0.0")
bazel_dep(name = "rules_cc", version = "0.2.15")
EOF

cat >> .bazelrc <<EOF
build --crosstool_top=//bazel_toolchain:toolchain
build --platforms=//bazel_toolchain:target_platform
build --host_platform=//bazel_toolchain:build_platform
build --extra_toolchains=//bazel_toolchain:cc_cf_toolchain
build --extra_toolchains=//bazel_toolchain:cc_cf_host_toolchain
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
