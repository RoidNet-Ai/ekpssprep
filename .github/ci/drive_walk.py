#!/usr/bin/env python3
"""External walk driver for the ekpssprep App Review recording.

Drives the installed app on the iOS simulator from OUTSIDE with idb
tap/swipe while `simctl io recordVideo` records. No integration test
runs inside the app: no test banners, no red tap crosshair, no host
cursor. Ad hosts are blocked in /etc/hosts by the workflow, so the UMP
consent form never loads, and ATT is pre-granted via simctl privacy;
if a native consent/ATT dialog still appears, it is dismissed with a
real idb tap. Starts on the Home Screen, taps the app icon.

Layout coordinates are for iPhone Pro Max (440x956 pt); checkpoints use
`idb ui describe-all` substring label matching.
"""
import json
import re
import os
import subprocess
import sys
import time

UDID = os.environ["UDID"]
W, H = 440, 956
BUNDLE = "com.roidnet.ekpssprep"


def run(cmd, timeout=90):
    return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)


def idb(*args, timeout=90):
    return run(["idb", *args, "--udid", UDID], timeout=timeout)


def describe():
    r = idb("ui", "describe-all")
    if r.returncode != 0:
        print("describe failed:", (r.stdout + r.stderr)[-300:], flush=True)
        return []
    try:
        data = json.loads(r.stdout)
    except Exception:
        data = []
        for line in r.stdout.splitlines():
            line = line.strip()
            if line.startswith("{"):
                try:
                    data.append(json.loads(line))
                except Exception:
                    pass
    if isinstance(data, dict):
        data = data.get("elements", [data])
    return data


def label_of(e):
    return (e.get("AXLabel") or e.get("label") or e.get("AXValue") or "").strip()


def frame_of(e):
    f = e.get("frame") or {}
    return (float(f.get("x", 0)), float(f.get("y", 0)),
            float(f.get("width", 0)), float(f.get("height", 0)))


def center(e):
    x, y, w, h = frame_of(e)
    return x + w / 2, y + h / 2


def find(elements, text):
    out = []
    for e in elements:
        if text in label_of(e):
            x, y, w, h = frame_of(e)
            if w > 0 and h > 0:
                out.append(e)
    return out


def hold(sec):
    time.sleep(sec)


def tap_xy(x, y, settle=1.3, what=""):
    print(f"STEP tap {what} at {x:.0f},{y:.0f}", flush=True)
    r = idb("ui", "tap", str(int(x)), str(int(y)))
    if r.returncode != 0:
        print("tap failed:", (r.stdout + r.stderr)[-200:], flush=True)
    hold(settle)


def swipe(dist, duration, up=True):
    x = W / 2
    y1 = H * 0.68 if up else H * 0.32
    y2 = y1 - dist if up else y1 + dist
    print(f"STEP swipe {'up' if up else 'down'} {dist} over {duration}s",
          flush=True)
    r = idb("ui", "swipe", "--duration", str(duration),
            str(int(x)), str(int(y1)), str(int(x)), str(int(y2)))
    if r.returncode != 0:
        print("swipe failed:", (r.stdout + r.stderr)[-200:], flush=True)
    hold(1.15)


# Bottom NavigationBar: Practice, Mock exam, Study cards, Progress, Settings.
TAB = {"Practice": (44, 914), "Mock exam": (132, 914),
       "Study cards": (220, 914), "Progress": (308, 914),
       "Settings": (396, 914)}


def dismiss_native_dialogs(els):
    """Dismiss UMP pre-prompt / ATT with real taps if they appear."""
    labels = [label_of(e) for e in els]
    joined = " | ".join(labels)
    if "stay free" in joined or "Do not consent" in joined or \
            "Manage options" in joined:
        for text in ("Continue", "Consent", "Do not consent"):
            hits = [e for e in els if label_of(e) == text]
            if hits:
                x, y = center(hits[0])
                tap_xy(x, y, settle=2.2, what=f"UMP {text}")
                return True
        tap_xy(W / 2, H * 0.61, settle=2.2, what="UMP Continue coords")
        return True
    if "Ask App Not to Track" in joined:
        hits = [e for e in els if label_of(e) == "Allow"]
        if hits:
            x, y = center(hits[0])
            tap_xy(x, y, settle=2.0, what="ATT Allow")
            return True
    return False


def checkpoint(texts, timeout=35):
    """Poll describe until any label containing one of texts appears."""
    if isinstance(texts, str):
        texts = [texts]
    deadline = time.time() + timeout
    while time.time() < deadline:
        els = describe()
        if dismiss_native_dialogs(els):
            continue
        for text in texts:
            if find(els, text):
                print(f"STEP checkpoint visible: {text}", flush=True)
                return els
        hold(0.5)
    print(f"STEP checkpoint TIMEOUT: {texts}", flush=True)
    return []


def log_plans(els, where):
    plans = [p for p in ["Weekly", "Monthly", "Yearly", "Lifetime"]
             if find(els, p)]
    prices = sorted({label_of(e) for e in els
                     if "$" in label_of(e) or "₺" in label_of(e)})
    print(f"PAYWALL {where} plans={plans} prices={prices} "
          f"welcome={bool(find(els, 'One-time welcome offer'))}", flush=True)


def tap_from(els, text, settle=1.6, exact=False):
    hits = [e for e in els if label_of(e) == text] if exact else find(els, text)
    if not hits:
        print(f"STEP tap-missing in checkpoint: {text}", flush=True)
        return False
    x, y = center(hits[0])
    tap_xy(x, y, settle=settle, what=text)
    return True


REC = None


def start_recording():
    global REC
    REC = subprocess.Popen(
        ["xcrun", "simctl", "io", UDID, "recordVideo", "--codec=h264",
         "/tmp/review_raw.mov"])
    hold(1.4)
    print(f"REC_START_EPOCH={time.time():.2f}", flush=True)
    print("STEP recording started", flush=True)


def stop_recording():
    if REC is not None:
        REC.send_signal(2)
        try:
            REC.wait(timeout=30)
        except Exception:
            REC.kill()
    print("STEP recording stopped", flush=True)


def close_paywall(els, what="paywall"):
    """Close X is top-right; a one-time welcome offer may follow."""
    tap_xy(396, 92, settle=2.6, what=f"close {what}")
    els = checkpoint("One-time welcome offer", timeout=8)
    if els:
        hold(3.4)
        log_plans(els, "welcome")
        swipe(400, 0.9)
        hold(2.6)
        swipe(470, 0.9, up=False)
        hold(1.9)
        tap_xy(396, 92, settle=2.4, what="close welcome")
    return els


def main():
    idb("ui", "button", "HOME")
    hold(1.8)
    els = describe()
    print("STEP springboard labels:",
          [label_of(e) for e in els if label_of(e)][:25], flush=True)
    icon = find(els, "EKPSS")
    start_recording()
    if icon:
        x, y = center(icon[0])
        tap_xy(x, y, settle=0.4, what="app icon EKPSS Prep")
    else:
        print("STEP icon not found, launching by bundle id", flush=True)
        run(["xcrun", "simctl", "launch", UDID, BUNDLE])
    hold(4.5)

    # 1) Onboarding, three pages.
    els = checkpoint("Study at your pace", timeout=45)
    if not els:
        print("FATAL onboarding not reached", flush=True)
        stop_recording()
        return 1
    hold(3.0)
    if not tap_from(els, "Next", settle=2.6, exact=True):
        tap_xy(220, 872, settle=2.6, what="Next fallback")
    els = checkpoint("Every question explained", timeout=20)
    hold(3.2)
    if not tap_from(els, "Next", settle=2.6, exact=True):
        tap_xy(220, 872, settle=2.6, what="Next fallback 2")
    els = checkpoint("Mock exams", timeout=20)
    hold(3.0)
    if not tap_from(els, "Start", settle=3.0, exact=True):
        tap_xy(220, 872, settle=3.0, what="Start fallback")

    # First-open paywall may be pushed once offerings load.
    els = checkpoint(["Practice questions", "EKPSS Prep Pro"], timeout=40)
    if els and find(els, "EKPSS Prep Pro") and \
            not find(els, "Practice questions"):
        hold(3.6)
        log_plans(els, "first-open")
        swipe(430, 0.9)
        hold(2.8)
        swipe(500, 0.95, up=False)
        hold(2.2)
        close_paywall(els, "first-open paywall")
        els = checkpoint("Practice questions", timeout=25)
    if not els:
        print("FATAL home not reached", flush=True)
        stop_recording()
        return 1
    print(f"HOME_EPOCH={time.time():.2f}", flush=True)

    # 2) Subjects with free counts.
    hold(3.0)
    swipe(470, 0.85)
    hold(2.7)
    swipe(470, 0.9)
    hold(2.9)
    swipe(560, 0.9, up=False)
    hold(1.4)
    swipe(560, 0.9, up=False)
    hold(2.2)
    els = describe()
    dismiss_native_dialogs(els)
    print("STEP home labels:",
          [label_of(e)[:60] for e in els if label_of(e)][:20], flush=True)
    if not tap_from(els, "Turkish", settle=2.8):
        tap_xy(220, 330, settle=2.8, what="Turkish subject fallback")

    # 3) First free question, answer it, read the explanation.
    els = checkpoint(["Free version", "questions unlocked"], timeout=25)
    hold(2.8)
    swipe(430, 0.9)
    hold(2.5)
    swipe(500, 0.9, up=False)
    hold(2.0)
    els = describe()
    print("STEP subject labels:",
          [(label_of(e)[:50], [round(v) for v in frame_of(e)])
           for e in els if label_of(e)][:25], flush=True)
    tiles = []
    for e in els:
        x, y, fw, fh = frame_of(e)
        # Question tiles only: numbered label, tall row. (The free
        # banner row above them is short and must not be tapped.)
        if fw > W * 0.7 and fh >= 60 and 180 < y < 820 and \
                re.match(r"^\d+\n", label_of(e)):
            tiles.append((y, e))
    tiles.sort(key=lambda t: t[0])
    print("STEP tile candidates:",
          [(round(y), label_of(e)[:40]) for y, e in tiles[:6]], flush=True)
    if tiles:
        x, y = center(tiles[0][1])
        tap_xy(x, y, settle=2.8, what="first free question")
    else:
        tap_xy(220, 300, settle=2.8, what="first question fallback")
    els = checkpoint("Question 1 of", timeout=25)
    print("STEP question labels:",
          [(label_of(e)[:50], [round(v) for v in frame_of(e)])
           for e in els if label_of(e)][:25], flush=True)
    hold(3.6)
    choices = []
    for e in els:
        x, y, fw, fh = frame_of(e)
        lab = label_of(e)
        if fw > W * 0.62 and 240 < y < 840 and lab:
            choices.append((y, e))
    choices.sort(key=lambda t: t[0])
    print("STEP choice candidates:",
          [(round(y), label_of(e)[:40]) for y, e in choices], flush=True)
    if len(choices) >= 2:
        x, y = center(choices[1][1])
        tap_xy(x, y, settle=2.4, what="answer choice B")
    elif choices:
        x, y = center(choices[0][1])
        tap_xy(x, y, settle=2.4, what="answer choice")
    els = checkpoint("Why:", timeout=20)
    if not els:
        print("FATAL explanation did not appear", flush=True)
        stop_recording()
        return 1
    hold(3.0)
    swipe(420, 0.9)
    hold(3.8)
    tap_xy(28, 108, settle=2.2, what="back to subject")
    hold(1.6)
    tap_xy(28, 108, settle=2.4, what="back to subjects")
    hold(1.8)

    # 4) Mock exam is Pro-locked; open the paywall from it.
    tap_xy(*TAB["Mock exam"], settle=2.4, what="Mock exam tab")
    els = checkpoint("Mock exams are part of Pro", timeout=25)
    if not els:
        els = describe()
        print("STEP mock labels:",
              [label_of(e)[:60] for e in els if label_of(e)][:20],
              flush=True)
    hold(3.0)
    if not tap_from(els, "Unlock Pro", settle=3.2):
        if not tap_from(els, "See Pro", settle=3.2):
            tap_xy(220, 620, settle=3.2, what="unlock fallback")
    els = checkpoint(["EKPSS Prep Pro", "Weekly", "Monthly"], timeout=30)
    if not els:
        print("FATAL paywall did not open", flush=True)
        stop_recording()
        return 1
    hold(4.0)
    log_plans(els, "main")
    swipe(450, 0.9)
    hold(3.2)
    swipe(450, 0.9)
    hold(3.2)
    els = describe()
    log_plans(els, "main-scrolled")
    swipe(560, 0.95, up=False)
    hold(1.6)
    swipe(560, 0.95, up=False)
    hold(2.4)
    els = describe()
    if find(els, "Monthly"):
        tap_from(els, "Monthly", settle=2.2)
    close_paywall(els, "paywall")
    hold(1.8)

    # 5) Settings.
    tap_xy(*TAB["Settings"], settle=2.4, what="Settings tab")
    els = checkpoint(["Language", "Settings"], timeout=20)
    hold(3.4)
    swipe(440, 0.9)
    hold(3.2)
    print(f"END_EPOCH={time.time():.2f}", flush=True)
    print("STEP walk complete", flush=True)
    hold(2.4)
    stop_recording()
    return 0


if __name__ == "__main__":
    sys.exit(main())
