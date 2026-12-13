#!/usr/bin/env python3
"""Watches the print state. Runs the notify script when a print ends.

Why this watcher: Moonraker's Apprise Matrix path fails against the
finfra.party homeserver (Tuwunel). The script path is proven.
The Apprise notifier section stays in moonraker.conf, commented out.
Remove the comment marks to use Apprise again after a fix.
"""
import json
import subprocess
import time
import urllib.request

QUERY_URL = "http://127.0.0.1:7125/printer/objects/query"
QUERY_BODY = json.dumps({"objects": {"print_stats": ["state"]}}).encode()
NOTIFY = "/home/yornik/scripts/troodon-notify-matrix.sh"

# A print ends when the state leaves 'printing' for one of these states.
END_STATES = {
    "complete": "Print finished.",
    "cancelled": "Print cancelled.",
    "error": "Print error. Check the printer.",
}
POLL_SECONDS = 5


def read_state():
    req = urllib.request.Request(
        QUERY_URL, data=QUERY_BODY, method="POST",
        headers={"Content-Type": "application/json"},
    )
    with urllib.request.urlopen(req, timeout=5) as resp:
        return json.load(resp)["result"]["status"]["print_stats"]["state"]


def main():
    prev = "standby"
    while True:
        try:
            state = read_state()
        except Exception:
            # Moonraker is down. Keep the last state. A state change
            # that happens during the gap still notifies after recovery.
            time.sleep(POLL_SECONDS)
            continue
        if prev == "printing" and state in END_STATES:
            try:
                result = subprocess.run(
                    [NOTIFY, END_STATES[state]], timeout=20,
                    capture_output=True, text=True,
                )
                print(END_STATES[state], result.stdout.strip(), flush=True)
            except Exception as exc:
                print("notify failed:", exc, flush=True)
        prev = state
        time.sleep(POLL_SECONDS)


if __name__ == "__main__":
    print("troodon-print-watch: watching print_stats", flush=True)
    main()
