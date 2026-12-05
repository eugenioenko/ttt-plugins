"""Exercise replies and resolution against fake GitHub, including payload assertions."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
from smoke import FAKE_GH as BASE_GH

FAKE_GH = BASE_GH.replace('elif "--paginate" in args:', '''elif "graphql" in args and "--paginate" not in args:
    print(json.dumps({"data": {}})); sys.exit(0)
elif "--paginate" in args:''').replace('"path": "example.go", "line": 3, "comments":', '"path": "example.go", "line": 3, "viewerCanReply": True, "viewerCanResolve": True, "comments":')

FAKE_GH = FAKE_GH.replace('"body": "Inline fixture message"', '"body": "Inline fixture message", "createdAt": "2026-10-19T12:00:00Z"').replace('"body": kind + " fixture message"', '"submitted_at": "2026-10-19T11:00:00Z", "body": kind + " fixture message"')

def run(binary, action):
    with tempfile.TemporaryDirectory(prefix="ttt-ts-threads-") as tmp:
        root = Path(tmp)
        (root / 'config').mkdir()
        (root / 'config/state.json').write_text(json.dumps({'sidebarWidth': 48}))
        gh = root / 'gh'
        fixture = FAKE_GH.replace('Inline fixture message', r'Inline fixture message déjà\n\nThread body marker') if action == 'disclosure' else FAKE_GH
        gh.write_text('#!' + sys.executable + '\n' + fixture)
        gh.chmod(0o755)
        log = root / 'calls.jsonl'
        env = dict(os.environ, PATH=tmp + os.pathsep + os.environ['PATH'], TTT_CONFIG_DIR=str(root / 'config'),
                   TTT_REVIEW_SCENARIO=action, TTT_REVIEW_LOG=str(log))
        artifacts = Path('/tmp/ttt-pr-review-ts-threads')
        artifacts.mkdir(exist_ok=True)
        commands = ['exec "PR Review TS: Show"', 'type https://github.com/example/repo/pull/7', 'key Enter',
                    'wait-for "PR #7: Fixture change"', 'exec "PR Review TS: Comments"',
                    'wait-for "Inline fixture message"', 'wait-for "Review fixture message"', 'wait-for "Discussion fixture message"']
        if action == 'disclosure':
            commands += ['wait-for "Thread body marker"', 'click 51 10',
                         'screenshot ' + str(artifacts / 'collapsed-one.txt'), 'click 129 4',
                         'wait-for "Thread body marker"', 'screenshot ' + str(artifacts / 'expanded-all.txt'),
                         'click 129 4']
        elif action == 'reply':
            commands += ['click 121 15', 'click 70 16', 'type Fixture reply', 'click 132 20', 'wait-for "Fixture reply"', 'wait-for "just now"']
        else:
            commands += ['click 132 15', 'wait-for "Resolved"']
        commands += ['screenshot ' + str(artifacts / (action + '.txt')), 'quit']
        subprocess.run([binary, '--plugin', str(Path(__file__).resolve().parents[1] / 'init.lua'), '--size', '140x40',
                        '--exec', '; '.join(commands)], cwd=root, env=env, check=True, timeout=20)
        calls = [json.loads(line) for line in log.read_text().splitlines()]
        writes = [c['args'] for c in calls if 'graphql' in c['args'] and '--paginate' not in c['args']]
        if action == 'disclosure':
            assert not writes, calls
            assert 'Thread body marker' not in (artifacts / 'collapsed-one.txt').read_text()
            assert 'Thread body marker' in (artifacts / 'expanded-all.txt').read_text()
            text = (artifacts / 'disclosure.txt').read_text()
            assert 'Thread body marker' not in text and 'déjà' in text, text
            print(action + ': passed')
            return
        assert len(writes) == 1, calls
        assert 'id=thread' in writes[0], writes
        if action == 'reply':
            assert 'body=Fixture reply' in writes[0] and any('addPullRequestReviewThreadReply' in a for a in writes[0]), writes
        else:
            assert any('resolveReviewThread' in a for a in writes[0]), writes
        print(action + ': passed')

if __name__ == '__main__':
    for action in ['reply', 'resolve', 'disclosure']: run(str(Path(sys.argv[1]).resolve()), action)
