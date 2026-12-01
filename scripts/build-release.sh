#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
source "${SCRIPT_DIR}/env.sh"

cd "${PROJECT_DIR}"
bash "${HVIGORW}" --mode module \
  -p product=default -p module=validator@default -p buildMode=release \
  assembleHar --no-daemon

HAR="validator/build/default/outputs/default/validator.har"
if [[ ! -f "${HAR}" ]]; then
  echo "Release HAR not found: ${HAR}" >&2
  exit 1
fi
# OHPM scores examples in the HAR root. Include the standalone consumer sample.
stage="$(mktemp -d)"
packed="$(mktemp "${HAR}.XXXXXX")"
trap 'rm -rf "${stage}"; rm -f "${packed}"' EXIT
# Keep Hvigor's entry order. Drop any previous example on incremental builds.
COPYFILE_DISABLE=1 tar --format ustar -cf "${stage}/base.tar" --exclude 'package/example' @"${HAR}"
mkdir -p "${stage}/package/example"
cp example/quickstart/{README.md,PhoneExample.ets} "${stage}/package/example/"
COPYFILE_DISABLE=1 tar -rf "${stage}/base.tar" -C "${stage}" package/example
gzip -nc -9 "${stage}/base.tar" > "${packed}"
chmod 644 "${packed}"
mv "${packed}" "${HAR}"
# BuildProfile.ets is generated and changes with buildMode; keep it out of source control.
rm -f validator/BuildProfile.ets
echo "Release HAR: ${PROJECT_DIR}/${HAR}"
