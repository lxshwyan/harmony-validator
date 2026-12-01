"""Source scripts/env.sh, install benchmark dependencies, then pass an emulator target and an output directory."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
TARGET, OUT = sys.argv[1:]
OUT = Path(OUT).resolve()
OUT.mkdir(parents=True, exist_ok=True)
HDC = Path(os.environ["DEVECO_SDK_HOME"]) / "default/openharmony/toolchains/hdc"
PACKAGE = "com.hmkit.validator.benchmark"


def device(*args):
    return subprocess.check_output([HDC, "-t", TARGET, *args], text=True, timeout=25).strip()


def run_variant(name, project, log):
    template = ROOT / "external-consumer"
    files = subprocess.check_output(["git", "ls-files", "."], cwd=template, text=True).splitlines()
    for filename in files:
        if filename.endswith("lock.json5"):
            continue
        dest = project / filename
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(template / filename, dest)
    app = project / "AppScope/app.json5"
    app.write_text(app.read_text().replace("com.hmkit.validator.consumer", PACKAGE))
    pages = project / "entry/src/main/ets/pages"
    pages.mkdir(parents=True)
    shutil.copyfile(HERE / "Index.ets", pages / "Index.ets")
    deps = {}
    if name.startswith("hmkit"):
        har = ROOT / "validator/build/default/outputs/default/validator.har"
        deps["@hmkit/validator"] = "file:" + str(har)
        source = (HERE / "hmkit.ets").read_text()
        if name == "hmkit-main":
            source = source.replace("liteV", "v").replace("@hmkit/validator/lite", "@hmkit/validator")
        (pages / "Adapter.ets").write_text(source)
    elif name == "baseline":
        # This variant is only the empty shell for the final HAP size comparison.
        (pages / "Adapter.ets").write_text("export function runCase(i: number, v: Object): number { return -2; }")
    else:
        subprocess.run([HERE / "node_modules/.bin/esbuild", HERE / (name + ".mjs"), "--bundle",
                        "--format=esm", "--target=es2019", "--minify", "--outfile=" + str(pages / "Adapter.js")],
                       check=True, stdout=log, stderr=log)
        (pages / "Adapter.d.ts").write_text("export function runCase(i: number, v: Object): number;")
    manifest = project / "entry/oh-package.json5"
    manifest.write_text(json.dumps(dict(name="entry", version="1.0.0", dependencies=deps)))
    commands = [[os.environ["OHPM"], "install", "--all"],
                ["bash", os.environ["HVIGORW"], "assembleHap", "--mode", "module", "-p", "product=current",
                 "-p", "module=entry@default", "-p", "buildMode=release", "--no-daemon"]]
    for cmd in commands:
        subprocess.run(cmd, cwd=project, stdout=log, stderr=log, check=True, timeout=180)
    hap, = project.glob("entry/build/current/outputs/default/*.hap")
    result = {"hapBytes": hap.stat().st_size}
    if name == "baseline":
        return result
    if "install bundle successfully" not in device("install", "-r", str(hap)):
        raise RuntimeError("emulator install failed")
    launches = []
    pids = set()
    for run in range(3):
        if device("shell", "pidof", PACKAGE):
            stopped = device("shell", "aa", "force-stop", PACKAGE)
            if "success" not in stopped:
                raise RuntimeError(stopped)
            for attempt in range(30):
                if not device("shell", "pidof", PACKAGE):
                    break
                time.sleep(0.1)
            else:
                raise RuntimeError("previous benchmark process still alive")
        launch = device("shell", "aa", "start", "-a", "EntryAbility", "-b", PACKAGE, "-W")
        if "success" not in launch.lower() or "StartMode: Cold" not in launch:
            raise RuntimeError(launch)
        pid = device("shell", "pidof", PACKAGE).split()[0]
        if pid in pids:
            raise RuntimeError("benchmark process was reused")
        pids.add(pid)
        for attempt in range(60):
            output = device("shell", "hilog", "-x", "-P", pid, "-T", "HmkitBench")
            lines = [line.split("RESULT ", 1)[1] for line in output.splitlines() if "RESULT " in line]
            if lines:
                value = lines[-1]
                if value.startswith("FAIL"):
                    raise RuntimeError(value)
                break
            time.sleep(0.25)
        else:
            raise RuntimeError("no benchmark result in application log")
        mem = device("shell", "hidumper", "--mem", pid)
        (OUT / f"{name}-memory-{run}.txt").write_text(mem)
        launches.append({"pid": pid, "start": launch, "batchNs": json.loads(value),
                         "memorySummary": [line.strip() for line in mem.splitlines() if line.strip().startswith("Total ") and line.split()[1].isdigit()]})
    result["launches"] = launches
    return result


if device("shell", "param", "get", "const.product.model") != "emulator":
    sys.exit("Pass an emulator HDC target")
summary = {}
for variant in ["baseline", "hmkit-main", "hmkit-lite", "zod", "valibot"]:
    try:
        with tempfile.TemporaryDirectory(prefix="hmkit-bench-") as tmp, (OUT / (variant + ".log")).open("w") as log:
            summary[variant] = run_variant(variant, Path(tmp), log)
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError) as error:
        summary[variant] = {"error": str(error)}
    (OUT / "results.json").write_text(json.dumps(summary, indent=2) + "\n")
    print(variant, summary[variant].get("hapBytes", summary[variant].get("error")), flush=True)
if any("error" in result for result in summary.values()):
    sys.exit(1)
