#!/usr/bin/env bash
set -euo pipefail
TASK_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "${TASK_ROOT}/scripts/env.sh"
cd "${TASK_ROOT}/external-consumer"
"${OHPM}" install --all
HAR="${TASK_ROOT}/validator/build/default/outputs/default/validator.har"
INSTALLED="$(find oh_modules/.ohpm -type f -path '*/@hmkit/validator/ets/modules.abc' -print -quit)"
test -n "${INSTALLED}"
test "$(tar -xOzf "${HAR}" package/ets/modules.abc | shasum -a 256 | awk '{print $1}')" = "$(shasum -a 256 "${INSTALLED}" | awk '{print $1}')"
mkdir -p entry/src/main/ets/pages build
tar -xOzf "${HAR}" package/example/PhoneExample.ets > entry/src/main/ets/pages/PhoneExample.ets
"${NODE_HOME}/bin/node" "${TASK_ROOT}/scripts/model-codegen.mjs" "${TASK_ROOT}/example/models/order.model.json" "${TASK_ROOT}/example/models/Order.generated.ets" --check
cp "${TASK_ROOT}/example/models/Order.generated.ets" entry/src/main/ets/pages/Order.generated.ets
cp "${TASK_ROOT}/example/HttpValidation.ets" entry/src/main/ets/pages/HttpValidation.ets
cp "${TASK_ROOT}/scripts/consumer-network-scenarios.ets" entry/src/main/ets/pages/NetworkScenarios.ets
# Embed the unchanged public API component in both packaged-HAR acceptance pages.
"${NODE_HOME}/bin/node" -e '
  const fs = require("node:fs");
  const schema = fs.readFileSync(process.argv[1], "utf8");
  fs.writeFileSync("entry/src/main/ets/pages/LicenseFixture.ets", "export const licenseJSON: string = " + JSON.stringify(schema) + ";\n");
' "${TASK_ROOT}/example/models/github-license.schema.json"
cp "${TASK_ROOT}/scripts/consumer-scenarios.ets" entry/src/main/ets/pages/ConsumerScenarios.ets
for PRODUCT in default current; do
  for MODE in main lite; do
    cp "${TASK_ROOT}/scripts/consumer-${MODE}.ets" entry/src/main/ets/pages/Index.ets
    bash "${HVIGORW}" assembleHap --mode module \
      -p product="${PRODUCT}" -p module=entry@default -p buildMode=release --no-daemon
    HAP="$(find "entry/build/${PRODUCT}/outputs/default" -type f -name '*.hap' -print -quit)"
    test -n "${HAP}"
    test -s "${HAP}"
    mkdir -p build
    cp "${HAP}" "build/consumer-${PRODUCT}-${MODE}.hap"
    echo "${PRODUCT}/${MODE} consumer HAP bytes: $(wc -c < "${HAP}" | tr -d ' ')"
  done
done
