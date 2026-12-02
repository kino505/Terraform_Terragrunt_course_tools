#!/usr/bin/env python3
"""Turn Terragrunt `dag graph` DOT output into grouped Mermaid flowcharts.

Only Python's standard library is needed. This is a deliberately narrow DOT parser
for the output shape Terragrunt emits, not a full Graphviz DOT implementation.
"""
from __future__ import annotations

import argparse
import hashlib
import re
import sys
from collections import defaultdict
from pathlib import Path

# Terragrunt's DOT uses quoted path nodes and quoted path-to-path edges.
EDGE = re.compile(r'^\s*"((?:\\.|[^"\\])*)"\s*->\s*"((?:\\.|[^"\\])*)"\s*;?\s*$')
NODE = re.compile(r'^\s*"((?:\\.|[^"\\])*)"\s*;?\s*$')


def unescape(value: str) -> str:
    # DOT path values seen from Terragrunt normally need no escaping.
    return value.replace(r'\\', '\\').replace(r'\"', '"')


def parse_dot(source: str) -> tuple[set[str], set[tuple[str, str]]]:
    nodes: set[str] = set()
    edges: set[tuple[str, str]] = set()
    for line in source.splitlines():
        m = EDGE.match(line)
        if m:
            src, dst = (unescape(x) for x in m.groups())
            nodes.update((src, dst))
            edges.add((src, dst))
            continue
        m = NODE.match(line)
        if m:
            nodes.add(unescape(m.group(1)))
    if not nodes:
        raise ValueError('No quoted DAG nodes found. Supply `terragrunt dag graph` DOT output.')
    return nodes, edges


def path_parts(path: str) -> list[str]:
    """Translate .terragrunt-stack/foo/.terragrunt-stack/bar into [foo, bar]."""
    chunks = path.split('/')
    parts: list[str] = []
    for idx in range(len(chunks) - 1):
        if chunks[idx] == '.terragrunt-stack' and chunks[idx + 1]:
            parts.append(chunks[idx + 1])
    return parts


def unique_id(prefix: str, path: str) -> str:
    return prefix + hashlib.sha1(path.encode('utf-8')).hexdigest()[:10]


def mermaid_label(label: str) -> str:
    return label.replace('&', '&amp;').replace('"', '&quot;').replace('<', '&lt;').replace('>', '&gt;').replace('\n', ' ')


def render(nodes: set[str], edges: set[tuple[str, str]], direction: str = 'BT', invert: bool = False) -> str:
    paths = {p: tuple(path_parts(p)) for p in nodes if p != '.'}
    # A path is a Stack when it has a generated child, otherwise a Unit.
    stack_paths: set[str] = set()
    for p, parts in paths.items():
        if parts and any(len(other) > len(parts) and other[:len(parts)] == parts for other in paths.values()):
            stack_paths.add(p)
    # Any intermediate nesting missing from the DOT is still a group.
    stacks: set[tuple[str, ...]] = set()
    for p, parts in paths.items():
        for i in range(1, len(parts)):
            stacks.add(parts[:i])
        if p in stack_paths:
            stacks.add(parts)

    # Node may have no .terragrunt-stack in the path (standalone terragrunt.hcl).
    units = {p: parts for p, parts in paths.items() if p not in stack_paths}
    children: dict[tuple[str, ...], list[tuple[str, ...]]] = defaultdict(list)
    for s in stacks:
        children[s[:-1]].append(s)
    grouped_units: dict[tuple[str, ...], list[str]] = defaultdict(list)
    for p, parts in units.items():
        grouped_units[parts[:-1] if parts else ()].append(p)

    lines = ['flowchart ' + direction]
    if invert:
        lines.append('    %% Arrows show execution order (dependencies -> dependents).')
    else:
        lines.append('    %% Arrows show dependencies (dependent -> dependency).')

    def emit(level: tuple[str, ...], indentation: str):
        for child in sorted(children[level]):
            group_id = unique_id('S', '/'.join(child))
            lines.append(f'{indentation}subgraph {group_id}["{mermaid_label(child[-1])} · Stack"]')
            emit(child, indentation + '    ')
            lines.append(indentation + 'end')
        for p in sorted(grouped_units[level]):
            parts = units[p]
            name = parts[-1] if parts else Path(p).name
            node_id = unique_id('U', p)
            lines.append(f'{indentation}{node_id}["{mermaid_label(name)}"]')

    emit((), '    ')
    for src, dst in sorted(edges):
        if src not in units or dst not in units:
            continue  # DOT's container vertices don't represent executable Units.
        a, b = (dst, src) if invert else (src, dst)
        lines.append(f'    {unique_id("U", a)} -.-> {unique_id("U", b)}')
    lines.append('    classDef unit fill:#e7f0ff,stroke:#4477aa,color:#1b3550')
    if units:
        lines.append('    class ' + ','.join(unique_id('U', p) for p in sorted(units)) + ' unit')
    return '\n'.join(lines) + '\n'


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('dot', nargs='?', help='DOT file; omit or use - for stdin')
    parser.add_argument('-o', '--output', help='Write Mermaid to file instead of stdout')
    parser.add_argument('--direction', choices=['TB', 'BT', 'LR', 'RL'], default='BT')
    parser.add_argument('--execution-order', action='store_true', help='Reverse dependency arrows to show execution order')
    args = parser.parse_args()
    try:
        data = sys.stdin.read() if not args.dot or args.dot == '-' else Path(args.dot).read_text(encoding='utf-8')
        result = render(*parse_dot(data), direction=args.direction, invert=args.execution_order)
        if args.output:
            Path(args.output).write_text(result, encoding='utf-8')
        else:
            sys.stdout.write(result)
    except (ValueError, OSError) as exc:
        print(f'tg-graph: {exc}', file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    raise SystemExit(main())