"""汇总 RIME 中文状态的预编辑快照；不读取上屏文本。"""
import argparse
import sqlite3
from collections import Counter
from pathlib import Path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('log', type=Path)
    parser.add_argument('--depth', type=int, default=6, help='显示层数，默认 6')
    parser.add_argument('--min-count', type=int, default=1)
    args = parser.parse_args()
    if args.depth < 1 or args.min_count < 1:
        parser.error('depth 和 min-count 必须大于零')
    if not args.log.exists():
        parser.exit(0, '暂无记录。请先部署 mac 配置，再使用中文模式输入。\n')
    events, nodes, commits = Counter(), Counter(), Counter()
    # 只读连接；汇总脚本不创建或修改记录库。
    with sqlite3.connect(args.log.resolve().as_uri() + '?mode=ro', uri=True) as db:
        for event, text, count in db.execute(
                'SELECT event, input, count(*) FROM events GROUP BY event, input'):
            events[event] += count
            if event == 'commit':
                commits[text] += count
            elif event != 'cancel':
                nodes[text] += count
    print('中文状态预编辑统计（也可能含中文状态输入的英文编码）')
    print('、'.join(f'{label}：{events[key]}' for key, label in [
        ('start', '开始'), ('append', '追加'), ('delete', '退格'),
        ('edit', '改写／选词后剩余编码'), ('commit', '提交事件'), ('cancel', '清空')]))
    print('前缀树：次数为该完整编码被实际观察到的次数；不是词频或按键次数。')
    children = {}
    for text in nodes.keys() | commits.keys():
        for i in range(min(len(text), args.depth)):
            children.setdefault(text[:i], set()).add(text[:i + 1])
    def show(prefix):
        for child in sorted(children.get(prefix, ())):
            count = nodes[child]
            descendants = any(k.startswith(child) and v >= args.min_count for k, v in nodes.items())
            if not descendants and commits[child] < args.min_count:
                continue
            print('  ' * len(prefix) + repr(child[-1]) + f'  {count} 次，提交 {commits[child]} 次')
            show(child)
    show('')


if __name__ == '__main__':
    main()
