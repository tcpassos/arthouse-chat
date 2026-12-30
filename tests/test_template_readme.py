"""TEMPLATE_README.md is the readme of the Runpod template. It is pasted in Runpod's
console, because the REST API cannot write it: `npm run runpod-template` in comfyforge says
when the live text is out of date. The text names no version, so most releases leave it as
it is. The console refuses a readme over its limit, and then the pod's variables too.
Run: python3 -m pytest tests/test_template_readme.py"""
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[1]
README = (ROOT / "TEMPLATE_README.md").read_text(encoding="utf-8")
RUNPOD_LIMIT = 15000   # "Max README length is 15000 characters"
ROOM = 1000
GUIDE_URL = "https://github.com/tcpassos/arthouse-chat/blob/main/GUIDE.md"


def test_fits_runpod_with_room():
    assert len(README) <= RUNPOD_LIMIT - ROOM, (
        f"{len(README)} characters: move details to GUIDE.md")


def test_names_no_version():
    assert not re.search(r"comfyui-cloud-chat:|\bv?0\.\d+\.\d+\b", README)


def test_links_to_the_guide_have_a_heading():
    guide = (ROOT / "GUIDE.md").read_text(encoding="utf-8")
    anchors = {re.sub(r"[^\w\- ]", "", title.lower()).replace(" ", "-")
               for title in re.findall(r"(?m)^#+ (.+)$", guide)}
    links = re.findall(re.escape(GUIDE_URL) + r"#([\w-]+)", README)
    assert len(links) == README.count("GUIDE.md#") > 0
    assert set(links) <= anchors
