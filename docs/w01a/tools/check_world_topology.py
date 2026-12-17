#!/usr/bin/env python3
"""Check W01a authored geometry/topology only; no gameplay or rendering."""
import ast
import json
from collections import defaultdict, deque
from pathlib import Path

DATA = Path(__file__).resolve().parents[1] / "data"
W = json.loads((DATA / "world.json").read_text(encoding="utf-8"))
R = json.loads((DATA / "rooms.json").read_text(encoding="utf-8"))
rooms, nodes = R["nodes"], W["nodes"]
edges = {e["id"]: e for e in W["edges"]}
known = set(W["flags"])
if len(edges) != len(W["edges"]) or set(R["cross_zone"]) != set(edges):
    raise ValueError("跨区边必须逐个注册到双侧房间")
if (len(nodes), len(rooms), len(edges), len(R["internal_links"])) != (22, 61, 34, 39):
    raise ValueError("已批准W01a基线的区域、房、边数不符")
for r in rooms.values():
    if r["zone"] not in nodes:
        raise ValueError("房间引用不存在的区域")
def rule(expression, have):
    tree = ast.parse(expression, mode="eval").body
    def walk(n):
        if isinstance(n, ast.Name):
            if n.id == "true":
                return True
            if n.id == "expert":
                return False     # not a proven action input
            if n.id not in known:
                raise ValueError(f"未知条件 {n.id}")
            return n.id in have
        if isinstance(n, ast.BoolOp) and isinstance(n.op, (ast.Or, ast.And)):
            vals = [walk(v) for v in n.values]
            return all(vals) if isinstance(n.op, ast.And) else any(vals)
        raise ValueError(f"未登记的条件格式 {expression}")
    return walk(tree)

adj = defaultdict(list)
ids = set()
def connect(key, a, b, cond):
    if a not in rooms or b not in rooms or key in ids or a == b:
        raise ValueError(f"无效门连接 {key}")
    ids.add(key)
    adj[a].append((b, key, cond))
    adj[b].append((a, key, cond))
for a,b in R["internal_links"]:
    if rooms[a]["zone"] != rooms[b]["zone"]:
        raise ValueError("区内连接跨越了区域")
    connect(f"inside_{a}_{b}",a,b,"true")
for k,(a,b) in R["cross_zone"].items():
    e = edges[k]
    if {rooms[a]["zone"], rooms[b]["zone"]} != {e["a"],e["b"]}:
        raise ValueError(f"{k} 跨区端点与批准的位图不对应")
    rule(e["if"],set())
    connect(k,a,b,e["if"])

def reachable(start, have, ending=None):
    after = W["aftermath"][ending] if ending else {}
    seen, todo = {start}, [start]
    while todo:
        a = todo.pop()
        for b,k,cond in adj[a]:
            zone=rooms[b]["zone"]
            if k in after.get("closed",[]) or zone in after.get("inactive",[]):
                continue
            if ending == "E3" and zone == "N" and b not in {"N01","N02","N05"}:
                continue
            if b not in seen and (k in after.get("public",[]) or rule(cond,have)):
                seen.add(b); todo.append(b)
    return seen

start = reachable("P01",set())
if "P01" not in start or "N05" in start:
    raise ValueError("起点不应已能未经任何调查进入终局座")
if set(rooms) != reachable("P01",known):
    raise ValueError("有房间无法在能力及回路打开后由地图连到")
if set(W["short"]) - set(edges):
    raise ValueError("捷径不对应一条登记的物理边")
for ending in W["ends"]:
    key=ending["id"]
    assert rule(ending["if"],known)
    reachable_after=reachable("N05",known,key)
    if not {"P01","H01","L01"} & reachable_after:
        raise ValueError(f"{key} 终局没有已登记的地面撤路")
    print(f"{key}：设计许可后由N05可检查 {len(reachable_after)} 房（只算数据图）")
print(f"W01a设计复核：{len(nodes)} 区域、{len(rooms)} 房、{len(ids)} 门对、{len(W['short'])} 捷径；未验证实机或艺术。")
