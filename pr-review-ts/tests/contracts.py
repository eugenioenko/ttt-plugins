"""Drive controlled asynchronous completions inside the real Lua sandbox."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile

plugin = Path(__file__).resolve().parents[1]
subprocess.run(['node', 'node_modules/typescript-to-lua/dist/tstl.js', '-p', 'tests/tsconfig.json'], cwd=plugin, check=True)
with tempfile.TemporaryDirectory(prefix='ttt-pr-ts-contract-') as tmp:
    screen = Path(tmp) / 'screen.txt'
    subprocess.run([sys.argv[1], '--plugin', str(plugin / '.test-build/contracts.lua'), '--exec',
                    f'exec "Lifecycle contracts"; screenshot {screen}; quit'], cwd=tmp,
                   env=dict(os.environ, TTT_CONFIG_DIR=tmp), check=True, capture_output=True, timeout=20)
    assert 'PR Review TS lifecycle contracts passed' in screen.read_text(), screen.read_text()
print('lifecycle contracts: passed')
