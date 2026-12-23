"""Run all PR Review TS contracts against a supplied ttt binary."""
import os
from pathlib import Path
import subprocess
import sys

binary = os.environ.get('TTT_BIN')
if not binary:
    raise SystemExit('Set TTT_BIN to an absolute path to the ttt binary')
for name in ['contracts.py', 'smoke.py', 'review_preview.py', 'ci.py', 'timeline.py', 'threads.py', 'coexist.py']:
    subprocess.run([sys.executable, str(Path(__file__).with_name(name)), binary], check=True)
