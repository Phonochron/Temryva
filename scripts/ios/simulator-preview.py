"""Coordinate the selected simulator and the UI test on a disposable macOS runner."""
import json
import os
from pathlib import Path
import selectors
import signal
import subprocess
import sys
import time

logs = Path("build-logs")
root = Path("screenshots")
screens = (
    "planner edit-inputs course-management task-management study-availability "
    "feasibility-report what-if settings saved-workload scenario-comparison "
    "over-capacity-preview approved-schedule feasible-schedule large-type-planner "
    "deadline-gap study-time-editor study-time-preview today-deadline-gap"
).split()
dark_targets = {"01-planner", "02-edit-inputs", "09-saved-workload",
                "10-scenario-comparison", "13-feasible-schedule", "15-deadline-gap",
                "16-study-time-editor", "17-study-time-preview", "18-today-deadline-gap"}


def appearances(name):
    return ("light", "dark") if name in dark_targets else ("light",)


def screenshot_targets():
    targets = enumerate(screens, 1)
    if os.environ.get("DEADLINE_GAP_ONLY") == "true":
        return [(i, screen) for i, screen in targets if i >= 15]
    return list(targets)


def sim(*args):
    return subprocess.check_output(["xcrun", "simctl", *args], text=True, timeout=90).strip()


def select():
    inventory = json.loads(sim("list", "-j"))
    (logs / "inventory.json").write_text(json.dumps(inventory, indent=2))
    print([t["name"] for t in inventory["devicetypes"] if t["name"].startswith("iPhone")])
    sdk = subprocess.check_output(["xcrun", "--sdk", "iphonesimulator", "--show-sdk-version"], text=True)
    runtimes = sorted(inventory["runtimes"], key=lambda r: tuple(map(int, r["version"].split("."))), reverse=True)
    for runtime in runtimes:
        if not runtime["name"].startswith("iOS "):
            continue
        print(runtime["name"], runtime["isAvailable"])
        if not runtime["isAvailable"] or not 17 <= int(runtime["version"].split(".")[0]) <= int(sdk.split(".")[0]):
            continue
        for device in inventory["devices"].get(runtime["identifier"], []):
            if device["isAvailable"] and device["name"].startswith("iPhone") and device["state"] == "Shutdown":
                info = dict(model=device["name"], runtime=runtime["name"], uuid=device["udid"])
                print(info)
                (logs / "device.json").write_text(json.dumps(info))
                with open(os.environ["GITHUB_ENV"], "a") as env:
                    print("UDID=" + device["udid"], file=env)
                return
    sys.exit("No shutdown iPhone with available iOS 17+ runtime. Check inventory.json and selected Xcode SDK.")


def capture():
    udid = os.environ["UDID"]
    containers = Path.home() / "Library/Developer/CoreSimulator/Devices" / udid / "data/Containers/Data/Application"
    targets = {f"{i:02}-{s}" for i, s in screenshot_targets()}
    recordings = {"motion-normal", "motion-reduced"}
    recorder = None
    active_name = None

    def stop_recording():
        if recorder is not None and recorder.poll() is None:
            recorder.send_signal(signal.SIGINT)
            recorder.wait(timeout=20)

    def terminate(_signum, _frame):
        raise SystemExit(0)

    signal.signal(signal.SIGTERM, terminate)
    try:
        while True:
            for request in containers.glob("*/Documents/preview-request.txt"):
                name = request.read_text()
                if name in {f"{clip}-start" for clip in recordings} and active_name is None:
                    active_name = name.removesuffix("-start")
                    path = root / "motion" / f"{active_name}.mp4"
                    path.parent.mkdir(parents=True, exist_ok=True)
                    recorder = subprocess.Popen(
                        ["xcrun", "simctl", "io", udid, "recordVideo", "--codec=h264", str(path)],
                        stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                    )
                    deadline = time.monotonic() + 15
                    status = b""
                    with selectors.DefaultSelector() as events:
                        events.register(recorder.stdout, selectors.EVENT_READ)
                        while b"Recording started" not in status:
                            if not events.select(max(0, deadline - time.monotonic())):
                                sys.exit(f"Recorder did not become ready for {active_name}")
                            chunk = os.read(recorder.stdout.fileno(), 4096)
                            if not chunk:
                                sys.exit(f"Could not start recording {active_name}: {status!r}")
                            status += chunk
                    print(status.decode(errors="replace").strip(), flush=True)
                elif active_name and name == f"{active_name}-stop":
                    stop_recording()
                    print(recorder.stdout.read().decode(errors="replace").strip(), flush=True)
                    recorder.stdout.close()
                    path = root / "motion" / f"{active_name}.mp4"
                    if not path.is_file() or path.stat().st_size == 0:
                        sys.exit(f"Missing recording {active_name}")
                    print(path, flush=True)
                    recorder, active_name = None, None
                elif name in targets:
                    for mode in appearances(name):
                        if mode == "dark":
                            sim("ui", udid, "appearance", mode)
                            time.sleep(1)  # Allow the system appearance transition to render.
                        path = root / mode / (name + ".png")
                        path.parent.mkdir(parents=True, exist_ok=True)
                        sim("io", udid, "screenshot", str(path))
                        print(path, flush=True)
                    if name in dark_targets:
                        sim("ui", udid, "appearance", "light")
                else:
                    sys.exit(f"Unexpected capture request {name}")
                request.unlink()
            time.sleep(0.2)
    finally:
        stop_recording()


def manifest():
    root.mkdir(exist_ok=True)
    data = dict(commit=os.environ["GITHUB_SHA"], run=os.environ["GITHUB_RUN_ID"],
                device=json.loads((logs / "device.json").read_text()), screenshots=[],
                limitations="SC-06 shows empty workload. SC-09 through SC-13 use saved fictional data. SC-12 retains an approved over-capacity report. SC-14 uses an accessibility text size.")
    if os.environ.get("DEADLINE_GAP_ONLY") == "true":
        data["limitations"] = "Deadline Gap screens use fictional workload and availability."
    for i, screen in screenshot_targets():
        target = f"{i:02}-{screen}"
        for mode in appearances(target):
            name = f"{mode}/{target}.png"
            path = root / name
            row = dict(screen=f"SC-{i:02}", appearance=mode, filename=name, status="missing")
            data["screenshots"].append(row)
            if path.exists():
                row["status"] = "invalid"
                if path.read_bytes().startswith(b"\x89PNG\r\n\x1a\n"):
                    check = subprocess.run(["sips", "-s", "format", "png", str(path), "--out",
                                            os.environ["RUNNER_TEMP"] + "/decoded.png"])
                    if check.returncode == 0:
                        row["status"] = "captured"
    (root / "manifest.json").write_text(json.dumps(data, indent=2))
    if any(row["status"] != "captured" for row in data["screenshots"]):
        sys.exit("Incomplete capture. Inspect manifest.json and UI test logs.")


if __name__ == "__main__":
    {"select": select, "capture": capture, "manifest": manifest}[sys.argv[1]]()
