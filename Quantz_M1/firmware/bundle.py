"""A single source blob is switched atomically, including its matching web UI."""
from pathlib import Path

RADIO = Path(__file__).resolve().parent / "radio"


def bundle():
    page = (RADIO / "dashboard.html").read_text()
    app = (RADIO / "main.py").read_text()
    return ("PAGE = " + repr(page) + "\n" + app).encode()
