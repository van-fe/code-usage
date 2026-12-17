"""Prepend localized in-app highlights to the existing GitHub Release body."""
import json
from pathlib import Path
import subprocess
import sys

resources = Path(__file__).resolve().parents[1] / "Sources/CodeUsage/Resources"
languages = {
    "en": "English", "zh-Hans": "简体中文", "zh-Hant": "繁體中文",
    "ja": "日本語", "ko": "한국어", "de": "Deutsch", "fr": "Français",
}
sections = [
    ("状态栏展示", "notes.display"), ("notes.credits.title", "notes.credits"),
    ("周末不使用", "notes.weekends"), ("周末定义", "notes.calendar"),
    ("授权钥匙串", "notes.keychain"),
]
start = "<!-- CodeUsage highlights -->"
end = "<!-- /CodeUsage highlights -->"


def render(existing):
    if existing.startswith(start):
        if end not in existing:
            raise ValueError("Incomplete highlights block")
        existing = existing.split(end, 1)[1].lstrip()
    lines = [start]
    for code, language in languages.items():
        path = resources / (code + ".lproj") / "Localizable.strings"
        strings = json.loads(subprocess.check_output(["plutil", "-convert", "json", "-o", "-", str(path)]))
        title = strings["更新说明"]
        if code == "en":
            lines.extend([f"## {title}", ""])
        else:
            lines.extend([f"<details><summary>{language} · {title}</summary>", ""])
        for heading, body in sections:
            lines.append(f"- **{strings[heading]}** {strings[body]}")
        lines.append("")
        if code != "en":
            lines.extend(["</details>", ""])
    return "\n".join([*lines, end, "", existing.rstrip()]).rstrip() + "\n"


if __name__ == "__main__":
    sys.stdout.write(render(sys.stdin.read()))
