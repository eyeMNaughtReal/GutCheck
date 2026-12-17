#!/usr/bin/env python3
"""Read-only Swift declaration/reference triage. Not a compiler or deletion tool."""
import argparse
from collections import Counter, defaultdict
import hashlib
import json
from pathlib import Path
import re
import tempfile

WORD = re.compile(r'\b[A-Za-z_][A-Za-z_0-9]*\b')
DECL = re.compile(r'^(?P<indent>[ \t]*)(?:@[^\n]*?\s+)*(?P<mods>(?:(?:private|fileprivate|internal|public|open|static|class|final|lazy|nonisolated|override|required|mutating|nonmutating|weak|unowned)\s+)*)\b(?P<kind>func|var|let|struct|class|enum|protocol|actor|typealias)\s+(?P<name>[A-Za-z_][A-Za-z_0-9]*)\b', re.M)
IMPLICIT = {'body', 'id', 'description', 'debugDescription', 'hash', 'encode', 'init', 'main', 'allCases', 'rawValue', 'errorDescription', 'localizedDescription', 'preview', 'previews', 'setUp', 'tearDown'}

def scope(path):
    parts = Path(path).parts
    return 'test' if any(p.endswith('Tests') for p in parts) or parts[0] == 'scripts' else 'app'

def audit(root):
    files = sorted(p for p in root.rglob('*.swift') if not set(p.relative_to(root).parts) & {'.git', '.build', 'DerivedData', 'build', 'Pods', 'Carthage', 'SourcePackages'})
    counts = defaultdict(Counter)
    per_file = {}
    declarations = []
    bodies = defaultdict(list)
    for p in files:
        rel = p.relative_to(root).as_posix()
        src = p.read_text(encoding='utf-8')
        words = Counter(WORD.findall(src))
        per_file[rel] = words
        counts[scope(rel)].update(words)
        for m in DECL.finditer(src):
            name, kind, mods = m['name'], m['kind'], m['mods'].split()
            if name == '_':
                continue
            line = src.count('\n', 0, m.start()) + 1
            row = {'file': rel, 'line': line, 'kind': kind, 'name': name, 'scope': scope(rel), 'modifiers': mods}
            declarations.append(row)
            if kind == 'func':
                endline = src.find('\n', m.end())
                if endline < 0:
                    continue
                sig = src[m.end():endline]
                if not sig.rstrip().endswith('{'):
                    continue
                close = re.search(r'^' + re.escape(m['indent']) + r'\}\s*$', src[endline+1:], re.M)
                if close:
                    body = src[endline+1:endline+1+close.start()]
                    normalized = '\n'.join(s.strip() for s in body.splitlines() if s.strip())
                    if len(normalized.splitlines()) >= 4:
                        bodies[hashlib.sha256(normalized.encode()).hexdigest()].append(row)
    candidates = []
    by_name = defaultdict(list)
    for d in declarations:
        name = d['name']
        d.update(file_mentions=per_file[d['file']][name], app_mentions=counts['app'][name], test_mentions=counts['test'][name])
        by_name[(d['kind'], name)].append(d)
        if d['scope'] != 'app' or name in IMPLICIT or name.startswith('test') or 'override' in d['modifiers']:
            continue
        local = ('private' in d['modifiers'] or 'fileprivate' in d['modifiers']) and d['file_mentions'] == 1
        global_only = d['app_mentions'] == 1 and d['test_mentions'] == 0
        if local or global_only:
            candidates.append(dict(d, reason='single_file_private_mention' if local else 'single_repo_mention'))
    duplicates = [v for v in bodies.values() if len(v) > 1]
    same_names = [v for v in by_name.values() if len(v) > 1 and v[0]['name'] not in IMPLICIT]
    return {'swift_files': len(files), 'app_files': sum(scope(p.relative_to(root).as_posix()) == 'app' for p in files), 'declarations': declarations, 'candidates': candidates, 'exact_body_candidates': duplicates, 'same_name_groups': same_names, 'limitations': 'Lexical heuristic only; misses some declarations (including multiple bindings and multiline signatures), counts comments/strings and unrelated names as mentions, can misidentify declarations in multiline strings/comments, cannot resolve overloads, generated code, macros, protocol requirements, Objective-C selectors or target membership. Never delete automatically.'}

def self_test():
    with tempfile.TemporaryDirectory() as tmp:
        p = Path(tmp)
        (p / 'App.swift').write_text('struct Example {\n    private let orphan = 1\n    private func used() {}\n    func caller() { used() }\n    var body: Int { 1 }\n    func copiedA() {\n        first()\n        second()\n        third()\n        fourth()\n    }\n    func copiedB() {\n        first()\n        second()\n        third()\n        fourth()\n    }\n}\n')
        (p / 'ExampleTests').mkdir()
        (p / 'ExampleTests' / 'Sample.swift').write_text('func testExample() { _ = Example() }\n')
        r = audit(p)
        assert r['swift_files'] == 2 and r['app_files'] == 1
        assert any(x['name'] == 'orphan' for x in r['candidates'])
        assert not any(x['name'] in {'used', 'body', 'Example'} for x in r['candidates'])
        assert any({x['name'] for x in group} == {'copiedA', 'copiedB'} for group in r['exact_body_candidates'])
        assert all(x['scope'] == 'app' for x in r['candidates'])
    print('Audit scanner self-test passed (5 assertions).')

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--root', type=Path, default=Path('.'))
    p.add_argument('--json', type=Path)
    p.add_argument('--self-test', action='store_true')
    a = p.parse_args()
    if a.self_test:
        self_test()
        return
    r = audit(a.root.resolve())
    if not r['swift_files']:
        p.error('No Swift files found; supply the repository root')
    if a.json:
        a.json.parent.mkdir(parents=True, exist_ok=True)
        a.json.write_text(json.dumps(r, indent=2) + '\n', encoding='utf-8')
    print(f"Swift files: {r['swift_files']} (app: {r['app_files']}); declarations: {len(r['declarations'])}; candidates: {len(r['candidates'])}; exact body groups: {len(r['exact_body_candidates'])}")
    for d in r['candidates'][:40]:
        print(f"{d['file']}:{d['line']}: {d['kind']} {d['name']} [{d['reason']}]")
    print(r['limitations'])

if __name__ == '__main__':
    main()
