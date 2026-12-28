"""Measure facial landmarks in local PMX references without exporting mesh data.

python -B tools/tide_mage/measure_face_reference.py model1.pmx model2.pmx
Assumes a centered upright face in PMX coordinates, looking toward -Z.
Distances use the neutral iris midline to chin as 100 units. Positive Y is up.
Expressions are individual vertex morphs at weight 1, without bone animation.
Only metrics available in every input contribute to the shared min/max.
"""

import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
from statistics import mean
import struct
import sys


def read_pmx(file):
    """Read geometry and named vertex displacements from a PMX 2.0/2.1 stream."""
    def unpack(fmt):
        layout = struct.Struct("<" + fmt)
        return layout.unpack(file.read(layout.size))

    def count():
        n, = unpack("i")
        if n < 0 or n > size - file.tell():
            raise ValueError("invalid PMX length")
        return n

    def skip(n):
        if file.seek(n, 1) > size:
            raise ValueError("truncated PMX")

    def string():
        return file.read(count()).decode(encoding)

    size = file.seek(0, 2)
    file.seek(0)
    magic, version, header_len = unpack("4sfB")
    if magic != b"PMX " or round(version, 1) not in (2.0, 2.1) or header_len != 8:
        raise ValueError("expected PMX 2.0 or 2.1")
    codec, uv, vi, ti, mi, bi, morph_i, ri = unpack("8B")
    encoding = ("utf-16le", "utf-8")[codec]
    if uv > 4 or any(i not in (1, 2, 4) for i in (vi, ti, mi, bi, morph_i, ri)):
        raise ValueError("invalid PMX index or UV size")
    vertex_index = {1: "B", 2: "H", 4: "I"}[vi]
    for _ in range(4):
        skip(count())  # model names and notes

    vertices = []
    weights = (bi, 2 * bi + 4, 4 * bi + 16, 2 * bi + 40, 4 * bi + 16)
    for _ in range(count()):
        vertices.append(unpack("3f"))
        skip(20 + 16 * uv)  # normals, UVs
        kind, = unpack("B")
        skip(weights[kind] + 4)

    triangles = unpack(f"{count()}{vertex_index}")
    for _ in range(count()):
        skip(count())  # texture paths
    materials = defaultdict(list)
    offset = 0
    for _ in range(count()):
        name = string().strip().casefold()
        english = string().strip().casefold()
        skip(66 + 2 * ti)
        shared_toon, = unpack("B")
        skip(1 if shared_toon else ti)
        skip(count())
        length, = unpack("i")
        if length < 0 or length % 3 or offset + length > len(triangles):
            raise ValueError("invalid material triangles")
        materials[name or english].extend(triangles[offset:offset + length])
        offset += length

    # Bone records vary in length depending on the optional axes and IK flags.
    for _ in range(count()):
        skip(count())
        skip(count())
        skip(16 + bi)
        flags, = unpack("H")
        skip(bi if flags & 1 else 12)
        for flag, length in ((0x300, bi + 4), (0x400, 12), (0x800, 24), (0x2000, 4)):
            if flags & flag:
                skip(length)
        if flags & 0x20:
            skip(bi + 8)
            for _ in range(count()):
                skip(bi)
                limited, = unpack("B")
                if limited:
                    skip(24)

    morphs = {}
    record_sizes = [morph_i + 4, 0, bi + 28] + [vi + 16] * 5 + [mi + 113, morph_i + 4, ri + 25]
    for _ in range(count()):
        name = string()
        english = string()
        _, kind = unpack("BB")
        n = count()
        if kind != 1:
            skip(n * record_sizes[kind])
            continue
        deltas = {}
        for _ in range(n):
            i, dx, dy, dz = unpack(vertex_index + "3f")
            deltas[i] = (dx, dy, dz)
        morphs[name or english] = deltas
    return vertices, materials, morphs


def openings(vertices, face):
    """Join coincident seam vertices, then keep simple closed boundary loops."""
    weld = {}
    indices = [weld.setdefault(tuple(round(c, 4) for c in vertices[i]), i) for i in face]
    edges = Counter()
    for a, b, c in zip(indices[::3], indices[1::3], indices[2::3]):
        if len({a, b, c}) == 3:
            edges.update(tuple(sorted(e)) for e in ((a, b), (b, c), (c, a)))
    graph = defaultdict(set)
    for (a, b), uses in edges.items():
        if uses == 1:
            graph[a].add(b)
            graph[b].add(a)
    while graph:
        todo = {next(iter(graph))}
        component = {}
        while todo:
            i = todo.pop()
            component[i] = graph.pop(i)
            todo.update(component[i] - component.keys())
        if all(len(neighbors) == 2 for neighbors in component.values()):
            yield [(i, j) for i, neighbors in component.items() for j in neighbors if i < j]


def aperture(edges, points):
    """Intersect the deformed contour with its vertical midline."""
    left = min(points.values())
    right = max(points.values())
    center = (left[0] + right[0]) / 2
    ys = []
    for i, j in edges:
        x, y = points[i]
        x2, y2 = points[j]
        if min(x, x2) <= center < max(x, x2):
            ys.append(y + (y2 - y) * (center - x) / (x2 - x))
    if len(ys) != 2:
        return None
    return dict(width=right[0] - left[0], height=max(ys) - min(ys),
                upper_y=max(ys), lower_y=min(ys), center_y=mean(ys),
                corner_y=(left[1] + right[1]) / 2)


EYES = ("まばたき", "笑い", "びっくり", "怒り目", "悲しむ", "じと目", "下眼上")
MOUTH = ("口角上げ", "口角下げ", "にやり", "あ", "い", "う", "え", "お", "ワ")
BROWS = ("上", "下", "にこり", "怒り", "困る", "恥ずかしい")


def measure(vertices, materials, morphs):
    def material(*aliases):
        return next((materials[k] for k in aliases if materials.get(k)), [])

    face = material("颜", "颜1", "顔", "脸", "新脸", "臉", "face")
    iris = material("目", "瞳", "虹彩", "眼睛", "iris", "irises")
    brow = material("眉", "眉毛", "eyebrow", "eyebrows")
    if not face or not iris:
        raise ValueError("face or iris material unavailable")
    ys = [vertices[i][1] for i in iris]
    eye_line = (min(ys) + max(ys)) / 2
    chin = min(vertices[i][1] for i in face)
    unit = (eye_line - chin) / 100
    if unit <= 0:
        raise ValueError("unusable eye-to-chin height")
    tip = min((vertices[i] for i in face), key=lambda v: v[2])
    result = {"nose.height_from_chin": (tip[1] - chin) / unit}
    missing = []
    halves = [[vertices[i][0] for i in iris if side * vertices[i][0] > 0] for side in (-1, 1)]
    if all(halves):
        result["iris.spacing"] = sum(abs(min(xs) + max(xs)) for xs in halves) / (2 * unit)

    def section(edges, changes):
        points = {}
        for i, j in edges:
            for k in (i, j):
                x, y, _ = vertices[k]
                dx, dy, _ = changes.get(k, (0, 0, 0))
                points[k] = ((x + dx) / unit, (y + dy - eye_line) / unit)
        return aperture(edges, points)

    # Broad regions identify candidates only. Ambiguous or missing openings
    # are omitted rather than using a guessed landmark.
    loops = defaultdict(list)
    for edges in openings(vertices, face):
        neutral = section(edges, {})
        if not neutral:
            continue
        y = neutral["center_y"]
        x0 = min(vertices[i][0] / unit for edge in edges for i in edge)
        x1 = x0 + neutral["width"]
        if x0 < 0 < x1 and -85 < y < -40 and 5 < x1 - x0 < 70:
            loops["mouth"].append(edges)
        elif x0 * x1 > 0 and abs(y) < 25 and 10 < x1 - x0 < 85:
            loops["eyes"].append(edges)

    for area, expected, names in (("mouth", 1, MOUTH), ("eyes", 2, EYES)):
        rings = loops[area]
        if len(rings) != expected:
            missing.append(area + " contour")
            continue
        indices = {i for ring in rings for edge in ring for i in edge}
        for name in ("neutral", *names):
            changes = morphs.get(name, {}) if name != "neutral" else {}
            if name != "neutral" and indices.isdisjoint(changes):
                missing.append(area + "." + name)
                continue
            readings = [section(ring, changes) for ring in rings]
            if not all(readings):
                missing.append(area + "." + name)
                if name == "neutral":
                    break
                continue
            for key in readings[0]:
                value = mean(r[key] for r in readings)
                result[f"{area}.{name}.{key}"] = value
                if name != "neutral" and key in ("upper_y", "lower_y", "corner_y"):
                    result[f"{area}.{name}.{key}_delta"] = value - result[f"{area}.neutral.{key}"]

    # Use both sides. The paired PMX morphs can share vertices.
    ordered = sorted(set(brow), key=lambda i: abs(vertices[i][0]))
    q = len(ordered) // 4
    for name in BROWS:
        sides = [name] if name in morphs else [name + suffix for suffix in ("左", "右")]
        if not q or any(set(ordered).isdisjoint(morphs.get(k, {})) for k in sides):
            missing.append("brow." + name)
            continue
        for region, ids in (("inner", ordered[:q]), ("outer", ordered[-q:]), ("mean", ordered)):
            result[f"brow.{name}.{region}_dy"] = mean(
                sum(morphs[k].get(i, (0, 0, 0))[1] for k in sides) / unit for i in ids)
    return {key: round(value, 2) for key, value in result.items()}, missing


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("models", type=Path, nargs="+")
    args = parser.parse_args()
    models = []
    for path in args.models:
        item = {"model": path.name, "metrics": {}}
        try:
            with path.open("rb") as f:
                vertices, materials, morphs = read_pmx(f)
            item["vertex_morph_names"] = list(morphs)
            item["metrics"], item["unavailable"] = measure(vertices, materials, morphs)
        except (ValueError, OSError, IndexError, struct.error) as exc:
            item["error"] = str(exc)
        models.append(item)
    shared = {}
    if len(models) > 1:
        common = set.intersection(*(set(m["metrics"]) for m in models))
        for key in sorted(common):
            values = [m["metrics"][key] for m in models]
            shared[key] = [min(values), max(values)]
    sys.stdout.reconfigure(encoding="utf-8")
    print(json.dumps({"models": models, "shared_range": shared}, ensure_ascii=False, indent=2))
    return int(any("error" in model for model in models))


if __name__ == "__main__":
    sys.exit(main())
