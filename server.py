#!/usr/bin/env python3
"""Serves the landing page and saves form requests to data/requests.csv.

Run:  python3 server.py          then open http://localhost:8000
No packages to install. Only the site/ folder is public; data/ is never served.
"""
import csv, json, re, sys, threading
from datetime import datetime
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent
CSV_PATH = ROOT / "data" / "requests.csv"
FIELDS = ["request_type", "name", "business_name", "city", "email", "phone", "website_url", "notes"]
REQUIRED = ["name", "business_name", "email"]
LOCK = threading.Lock()


def clean(value):
    text = str(value or "").strip()[:1000]
    # A leading = + - @ would run as a formula when the CSV opens in Excel or Sheets.
    return "'" + text if text[:1] in ("=", "+", "-", "@") else text


def save(data):
    row = {"received_at": datetime.now().astimezone().isoformat(timespec="seconds")}
    row.update({f: clean(data.get(f)) for f in FIELDS})
    with LOCK:
        CSV_PATH.parent.mkdir(exist_ok=True)
        new = not CSV_PATH.exists() or CSV_PATH.stat().st_size == 0
        with CSV_PATH.open("a", newline="", encoding="utf-8") as fh:
            writer = csv.DictWriter(fh, fieldnames=["received_at", *FIELDS])
            if new:
                writer.writeheader()
            writer.writerow(row)


class Handler(SimpleHTTPRequestHandler):
    def reply(self, status, body):
        raw = json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def do_POST(self):
        if self.path != "/api/request":
            return self.reply(404, {"error": "Not found"})
        try:
            size = int(self.headers.get("Content-Length", 0))
            if not 0 < size <= 20000:
                return self.reply(413, {"error": "That message is too long."})
            data = json.loads(self.rfile.read(size))
            if not isinstance(data, dict):
                raise ValueError
        except ValueError:
            return self.reply(400, {"error": "We couldn't read that request."})
        if data.get("company_fax"):  # hidden field: only bots fill it in
            return self.reply(200, {"ok": True})
        if any(not str(data.get(f) or "").strip() for f in REQUIRED):
            return self.reply(400, {"error": "Please add your name, business name and email."})
        if not re.fullmatch(r"[^@\s]+@[^@\s]+\.[^@\s]+", str(data["email"]).strip()):
            return self.reply(400, {"error": "That email address doesn't look right."})
        try:
            save(data)
        except OSError as err:
            print("Could not save request:", err, file=sys.stderr)
            return self.reply(500, {"error": "We couldn't save your request. Please try again."})
        self.reply(200, {"ok": True})


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8000
    print(f"Open http://localhost:{port}  (requests save to {CSV_PATH})")
    ThreadingHTTPServer(("127.0.0.1", port), partial(Handler, directory=str(ROOT / "site"))).serve_forever()
