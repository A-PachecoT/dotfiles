"""El CLAUDE.md global se carga en cada sesión: su tope es un máximo con test, no una meta."""

import json
from pathlib import Path

CLAUDE = Path(__file__).resolve().parents[2] / "shared" / "claude"


def test_claude_md_bajo_su_tope():
    assert len((CLAUDE / "CLAUDE.md").read_text()) <= 9000


def test_output_style_del_template_existe():
    style = json.loads((CLAUDE / "settings.template.json").read_text())["outputStyle"]
    md = (CLAUDE / "output-styles" / f"{style}.md").read_text()
    assert f"name: {style}" in md and "keep-coding-instructions: true" in md
