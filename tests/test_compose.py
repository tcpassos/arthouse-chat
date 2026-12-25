"""The compose file of the chat on one's own computer, and the settings file beside it.
Run: python3 -m pytest tests/test_compose.py"""
import pathlib
import re

LITE = pathlib.Path(__file__).resolve().parents[1] / "lite"
COMPOSE = (LITE / "compose.yaml").read_text(encoding="utf-8")
EXAMPLE = (LITE / ".env.example").read_text(encoding="utf-8")
START = (LITE / "start.sh").read_text(encoding="utf-8")


def test_both_images_are_of_the_same_fixed_release():
    images = re.findall(r"image: tcpassos/[a-z-]+:\$\{ARTHOUSE_CHAT_VERSION:-(\d+\.\d+\.\d+)\}", COMPOSE)
    assert len(images) == 2 and len(set(images)) == 1


def test_every_setting_is_in_the_example_or_the_guide():
    known = EXAMPLE + (LITE / "README.md").read_text(encoding="utf-8")
    used = set(re.findall(r"\$\{([A-Z_]+)", COMPOSE)) - {"ARTHOUSE_CHAT_VERSION"}
    assert not [name for name in used if name not in known]


def test_the_chat_gets_every_setting_it_reads():
    read = re.search(r"for var in (.*?); do", START, re.S)[1].replace("\\", "").split()
    chat = COMPOSE.split("\n  arthouse:\n")[0]
    assert not [name for name in read if not re.search(rf"^      {name}: ", chat, re.M)]


def test_only_the_llm_has_to_be_filled_in():
    required = set(re.findall(r"\$\{([A-Z_]+):\?", COMPOSE))
    assert required == {"LLM_BASE_URL"}
    first = EXAMPLE.split("# ----- Optional")[0]
    assert re.findall(r"(?m)^([A-Z_]+)=", first) == ["LLM_BASE_URL", "LLM_API_KEY", "LLM_ALIAS"]


def test_the_two_containers_share_the_token_and_not_the_setting():
    chat, arthouse = COMPOSE.split("\n  arthouse:\n", 1)
    folder = re.search(r"ARTHOUSE_TOKEN_FILE:-(/[\w-]+)/token", START)[1]
    assert f'"token:{folder}"' in chat and f"- token:{folder}:ro" in arthouse
    assert f"ARTHOUSE_HTTP_TOKEN_FILE: {folder}/token" in arthouse
    assert "ARTHOUSE_HTTP_TOKEN:" not in arthouse
