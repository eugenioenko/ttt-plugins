"""Submitted messages wrap and remain scrollable after a merge failure."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
from smoke import FAKE_GH

with tempfile.TemporaryDirectory(prefix='ttt-review-preview-') as tmp:
    root = Path(tmp)
    config = root / 'config'
    config.mkdir()
    (config / 'state.json').write_text(json.dumps({'sidebarWidth': 48}))
    gh = root / 'gh'
    gh.write_text('#!' + sys.executable + '\n' + FAKE_GH)
    gh.chmod(0o755)
    log = root / 'calls.jsonl'
    env = dict(os.environ, PATH=tmp + os.pathsep + os.environ['PATH'], TTT_CONFIG_DIR=str(config),
               TTT_REVIEW_SCENARIO='retry-merge', TTT_REVIEW_LOG=str(log))
    paragraphs = ['long review text ' * 8 + 'WRAPPED END'] + [f'Paragraph {i}' for i in range(12)] + ['FINAL MESSAGE LINE']
    commands = ['exec "PR Review TS: Show"', 'type https://github.com/example/repo/pull/7', 'key Enter',
                'wait-for "PR #7: Fixture change"', 'exec "PR Review TS: Review"']
    for i, text in enumerate(paragraphs):
        if i: commands += ['key Enter', 'key Enter']
        commands += ['type ' + text]
    commands += ['key Tab', 'key Space', 'key Tab', 'key Tab', 'key Tab', 'key Enter',
                 'wait-for "merge failed: CI still running"', 'key Escape',
                 'exec "PR Review TS: Review"', 'wait-for "Submitted message preview"',
                 f'screenshot {root / "top.txt"}'] + ['click 103 13'] * 12 + [f'screenshot {root / "bottom.txt"}', 'quit']
    result = subprocess.run([sys.argv[1], '--plugin', str(Path(__file__).resolve().parents[1] / 'init.lua'), '--size', '140x40',
                    '--exec', '; '.join(commands)], cwd=root, env=env, capture_output=True, timeout=25)
    assert result.returncode == 0, result.stderr.decode()
    top, bottom = (root / 'top.txt').read_text(), (root / 'bottom.txt').read_text()
    assert 'WRAPPED END' in top, top
    assert 'FINAL MESSAGE LINE' not in top and 'FINAL MESSAGE LINE' in bottom, bottom
    calls = [json.loads(line) for line in log.read_text().splitlines()]
    posts = [call for call in calls if call['method'] == 'POST']
    assert len(posts) == 1 and posts[0]['body']['body'] == '\n\n'.join(paragraphs), posts
print('submitted message preview: passed')
