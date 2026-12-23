"""The TS plugin and original Lua plugin must load together without ID collisions."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

with tempfile.TemporaryDirectory(prefix='ttt-review-coexist-') as tmp:
    root = Path(tmp)
    repo = Path(__file__).resolve().parents[2]
    config = root / 'config'
    approvals = []
    for name in ['pr-review', 'pr-review-ts']:
        dest = config / 'plugins' / name
        dest.mkdir(parents=True)
        for file in ['plugin.ttt.json', 'init.lua']:
            shutil.copyfile(repo / name / file, dest / file)
        manifest = json.loads((dest / 'plugin.ttt.json').read_text())
        approvals.append(dict(name=name, version=manifest['version'], enabled=True, grantsVersion=2, permissions=manifest['permissions']))
    (config / 'plugins.ttt.json').write_text(json.dumps(approvals))
    debug = root / 'state.json'
    subprocess.run([sys.argv[1], '--exec', f'exec "PR Review: Show"; exec "PR Review TS: Show"; debug {debug}; quit'],
                   cwd=root, env=dict(os.environ, TTT_CONFIG_DIR=str(config)), check=True, capture_output=True, timeout=15)
    state = json.loads(debug.read_text())
    assert 'plugin.pr-review' in state['sidebar']['panels'], state
    assert 'plugin.pr-review-ts' in state['sidebar']['panels'], state
    assert state['sidebar']['active'] == 'plugin.pr-review-ts', state
    assert not state['output'], state['output']
print('coexistence: passed')
