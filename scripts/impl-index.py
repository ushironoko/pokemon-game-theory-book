# docs/ の「## 実装を読む: <リポジトリ> <ファイル> <名前...>」の見出しを集めて、
# 付録「実装の索引」(docs/appendix/impl-index.md)を生成する。生成物を直接編集しない。
import glob, os, re, collections
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))

def chapter_of(path):
    m = re.search(r'/(\d\d)-[^/]+\.md$', path)
    return int(m.group(1)) if m else None

def title_of(path):
    src = open(path).read()
    m = re.search(r'^title:\s*(.+)$', src, re.M)
    return m.group(1).strip().strip('"\'') if m else path

def slug_of(heading):
    return heading

rows = collections.defaultdict(list)  # (repo, file) -> [(names, ch, link, title)]
for path in sorted(glob.glob('docs/*/*.md')):
    ch = chapter_of(path)
    if ch is None:
        continue
    link = '/' + path[len('docs/'):-len('.md')] + '/'
    title = title_of(path)
    for line in open(path):
        m = re.match(r'^## 実装を読む:\s*(\S+)\s+(\S+)\s*(.*)$', line.rstrip('\n'))
        if not m:
            continue
        repo, file, names = m.group(1), m.group(2), m.group(3).strip()
        rows[(repo, file)].append((names, ch, link, title))

out = ['---', 'title: 実装の索引',
       'description: 本文の「実装を読む」の節で読んだ nash-mbt と pkdx のファイルと関数を、読んでいる章へのリンク付きでまとめる。',
       'sidebar:', '  label: 実装の索引', '---', '',
       '本文の「実装を読む」の節で読んだファイルと関数の一覧です。',
       '読んだ版は nash-mbt 0.1.1 と pkdx の commit dbded21 です。リポジトリごとに、ファイル名の順に並べています。', '']
REPO_NOTE = {
    'nash-mbt': 'nash-mbt は、零和2人行列ゲームの均衡を計算する MoonBit のライブラリです。',
    'pkdx': 'pkdx は、nash-mbt を使ってポケモン対戦の選出の均衡などを計算するツールです。ファイルはすべて `src/payoff/` にあります。',
}
for repo in ['nash-mbt', 'pkdx']:
    keys = sorted(k for k in rows if k[0] == repo)
    if not keys:
        continue
    out += [f'## {repo}', '', REPO_NOTE[repo], '', '| ファイル | 関数など | 章 |', '| --- | --- | --- |']
    for key in keys:
        for names, ch, link, title in sorted(rows[key], key=lambda r: r[1]):
            disp = ' / '.join(f'`{n}`' for n in names.split(' / ')) if names else ''
            out.append(f'| `{key[1]}` | {disp} | [{ch}章 {title}]({link}) |')
    out.append('')
unknown = [k for k in rows if k[0] not in REPO_NOTE]
if unknown:
    raise SystemExit(f'unknown repo in heading: {unknown}')
open('docs/appendix/impl-index.md', 'w').write('\n'.join(out))
print('impl-index:', sum(len(v) for v in rows.values()), 'entries')
