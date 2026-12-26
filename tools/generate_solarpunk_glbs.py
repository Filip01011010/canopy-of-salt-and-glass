#!/usr/bin/env python3
"""
Deterministic Zero-Dependency glTF 2.0 Binary (.glb) Sculpted Low-Poly 3D Asset Generator
for Canopy of Salt & Glass.

Generates 6 stylized solarpunk low-poly .glb assets under `assets/models/`:
  1. sky_mangrove_tree.glb  — fluted trunk, 4 arched aerial prop-roots, tiered canopy crowns
  2. coral_skiff.glb        — sleek double-ended hull, outrigger pontoon, crossbeams, mast & lateen sail
  3. archive_whale.glb      — sculpted organic cetacean hull, swept hydro-fins, forked tail fluke, dorsal dome
  4. bronze_wind_chime.glb  — tripod resonance arch, bronze chime tubes, striker ring
  5. glass_spire_crown.glb  — chamfered Art-Deco stepped glass tower crown with solar fins
  6. aegis_dive_pod.glb     — faceted panoramic bathysphere dome, brass viewport ring, twin thrusters

Every .glb includes clean indexed triangles, vertex normals, PBR baseColor/metallic/roughness materials,
and valid glTF 2.0 JSON + BIN chunk alignment (4-byte padded).
"""

from __future__ import annotations

import json
import math
import struct
from pathlib import Path
from typing import Any

REPO = Path(__file__).resolve().parent.parent
OUT_DIR = REPO / "assets" / "models"


class MeshPart:
    def __init__(self, name: str, color: tuple[float, float, float, float], metallic: float = 0.05, roughness: float = 0.72, emissive: tuple[float, float, float] | None = None):
        self.name = name
        self.color = color
        self.metallic = metallic
        self.roughness = roughness
        self.emissive = emissive
        self.positions: list[tuple[float, float, float]] = []
        self.normals: list[tuple[float, float, float]] = []
        self.indices: list[int] = []

    def add_tri(self, p0: tuple[float, float, float], p1: tuple[float, float, float], p2: tuple[float, float, float]) -> None:
        ux, uy, uz = p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2]
        vx, vy, vz = p2[0] - p0[0], p2[1] - p0[1], p2[2] - p0[2]
        nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
        ln = math.sqrt(nx * nx + ny * ny + nz * nz) or 1.0
        n = (nx / ln, ny / ln, nz / ln)
        base = len(self.positions)
        self.positions.extend([p0, p1, p2])
        self.normals.extend([n, n, n])
        self.indices.extend([base, base + 1, base + 2])

    def add_quad(self, p0: tuple[float, float, float], p1: tuple[float, float, float], p2: tuple[float, float, float], p3: tuple[float, float, float]) -> None:
        self.add_tri(p0, p1, p2)
        self.add_tri(p0, p2, p3)

    def add_loft(self, rings: list[list[tuple[float, float, float]]], cap_start: bool = True, cap_end: bool = True) -> None:
        n_seg = len(rings[0])
        for r_i in range(len(rings) - 1):
            r0, r1 = rings[r_i], rings[r_i + 1]
            for s in range(n_seg):
                sn = (s + 1) % n_seg
                self.add_quad(r0[s], r0[sn], r1[sn], r1[s])
        if cap_start:
            c = _avg_pts(rings[0])
            for s in range(n_seg):
                sn = (s + 1) % n_seg
                self.add_tri(c, rings[0][sn], rings[0][s])
        if cap_end:
            c = _avg_pts(rings[-1])
            for s in range(n_seg):
                sn = (s + 1) % n_seg
                self.add_tri(c, rings[-1][s], rings[-1][sn])

    def add_box(self, center: tuple[float, float, float], size: tuple[float, float, float]) -> None:
        cx, cy, cz = center
        hx, hy, hz = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5
        v = [
            (cx - hx, cy - hy, cz - hz),
            (cx + hx, cy - hy, cz - hz),
            (cx + hx, cy + hy, cz - hz),
            (cx - hx, cy + hy, cz - hz),
            (cx - hx, cy - hy, cz + hz),
            (cx + hx, cy - hy, cz + hz),
            (cx + hx, cy + hy, cz + hz),
            (cx - hx, cy + hy, cz + hz),
        ]
        faces = [
            (0, 3, 2, 1), (4, 5, 6, 7),
            (0, 1, 5, 4), (2, 3, 7, 6),
            (1, 2, 6, 5), (3, 0, 4, 7),
        ]
        for a, b, c, d in faces:
            self.add_quad(v[a], v[b], v[c], v[d])

    def add_icosphere(self, center: tuple[float, float, float], rx: float, ry: float, rz: float, rings: int = 6, segs: int = 10) -> None:
        cx, cy, cz = center
        ring_pts: list[list[tuple[float, float, float]]] = []
        for r in range(1, rings):
            phi = math.pi * r / rings
            y = math.cos(phi) * ry
            rad = math.sin(phi)
            pts = []
            for s in range(segs):
                th = 2.0 * math.pi * s / segs
                pts.append((cx + math.cos(th) * rad * rx, cy + y, cz + math.sin(th) * rad * rz))
            ring_pts.append(pts)
        top = (cx, cy + ry, cz)
        bot = (cx, cy - ry, cz)
        for s in range(segs):
            sn = (s + 1) % segs
            self.add_tri(top, ring_pts[0][sn], ring_pts[0][s])
            self.add_tri(bot, ring_pts[-1][s], ring_pts[-1][sn])
        self.add_loft(ring_pts, cap_start=False, cap_end=False)


def _avg_pts(pts: list[tuple[float, float, float]]) -> tuple[float, float, float]:
    n = len(pts) or 1
    return (sum(p[0] for p in pts) / n, sum(p[1] for p in pts) / n, sum(p[2] for p in pts) / n)


def _circle_ring(cx: float, cy: float, cz: float, rx: float, rz: float, segs: int, flute: float = 0.0) -> list[tuple[float, float, float]]:
    pts = []
    for s in range(segs):
        a = 2.0 * math.pi * s / segs
        f = 1.0 + flute * math.sin(a * 5.0)
        pts.append((cx + math.cos(a) * rx * f, cy, cz + math.sin(a) * rz * f))
    return pts


def write_glb(path: Path, parts: list[MeshPart]) -> None:
    bin_chunks = bytearray()
    buffer_views: list[dict[str, Any]] = []
    accessors: list[dict[str, Any]] = []
    materials: list[dict[str, Any]] = []
    primitives: list[dict[str, Any]] = []

    def append_bytes(data: bytes, target: int) -> int:
        while len(bin_chunks) % 4 != 0:
            bin_chunks.append(0)
        offset = len(bin_chunks)
        bin_chunks.extend(data)
        bv_idx = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(data), "target": target})
        return bv_idx

    for idx, part in enumerate(parts):
        mat: dict[str, Any] = {
            "name": part.name,
            "pbrMetallicRoughness": {
                "baseColorFactor": list(part.color),
                "metallicFactor": part.metallic,
                "roughnessFactor": part.roughness,
            },
            "doubleSided": True,
        }
        if part.color[3] < 0.99:
            mat["alphaMode"] = "BLEND"
        if part.emissive is not None:
            mat["emissiveFactor"] = list(part.emissive)
        materials.append(mat)

        pos_bytes = bytearray()
        norm_bytes = bytearray()
        idx_bytes = bytearray()
        mins = [1e9, 1e9, 1e9]
        maxs = [-1e9, -1e9, -1e9]
        for p in part.positions:
            pos_bytes.extend(struct.pack("<fff", *p))
            for k in range(3):
                mins[k] = min(mins[k], p[k])
                maxs[k] = max(maxs[k], p[k])
        for n in part.normals:
            norm_bytes.extend(struct.pack("<fff", *n))
        for i in part.indices:
            idx_bytes.extend(struct.pack("<I", i))

        bv_pos = append_bytes(bytes(pos_bytes), 34962)
        bv_norm = append_bytes(bytes(norm_bytes), 34962)
        bv_idx = append_bytes(bytes(idx_bytes), 34963)

        acc_pos = len(accessors)
        accessors.append({
            "bufferView": bv_pos, "componentType": 5126, "count": len(part.positions),
            "type": "VEC3", "min": mins, "max": maxs,
        })
        acc_norm = len(accessors)
        accessors.append({
            "bufferView": bv_norm, "componentType": 5126, "count": len(part.normals), "type": "VEC3",
        })
        acc_idx = len(accessors)
        accessors.append({
            "bufferView": bv_idx, "componentType": 5125, "count": len(part.indices), "type": "SCALAR",
        })

        primitives.append({
            "attributes": {"POSITION": acc_pos, "NORMAL": acc_norm},
            "indices": acc_idx,
            "material": idx,
        })

    while len(bin_chunks) % 4 != 0:
        bin_chunks.append(0)

    gltf = {
        "asset": {"version": "2.0", "generator": "Canopy of Salt & Glass Solarpunk Asset Builder"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"name": path.stem, "mesh": 0}],
        "meshes": [{"name": path.stem, "primitives": primitives}],
        "materials": materials,
        "buffers": [{"byteLength": len(bin_chunks)}],
        "bufferViews": buffer_views,
        "accessors": accessors,
    }
    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "

    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_chunks)
    header = struct.pack("<III", 0x46546C67, 2, total_len)
    json_hdr = struct.pack("<II", len(json_bytes), 0x4E4F534A)
    bin_hdr = struct.pack("<II", len(bin_chunks), 0x004E4942)

    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(header + json_hdr + json_bytes + bin_hdr + bytes(bin_chunks))


def build_sky_mangrove_tree() -> list[MeshPart]:
    bark = MeshPart("MangroveBark", (0.40, 0.28, 0.20, 1.0), 0.0, 0.88)
    # Fluted twisting main trunk
    trunk_rings = [
        _circle_ring(0.0, 0.0, 0.0, 1.35, 1.35, 10, flute=0.14),
        _circle_ring(0.12, 2.5, 0.08, 1.05, 1.05, 10, flute=0.10),
        _circle_ring(-0.10, 5.2, -0.06, 0.82, 0.82, 10, flute=0.06),
        _circle_ring(0.0, 8.2, 0.0, 0.65, 0.65, 10, flute=0.04),
    ]
    bark.add_loft(trunk_rings)
    # 4 arched mangrove aerial prop-roots
    for k in range(4):
        ang = k * math.pi * 0.5 + 0.35
        dx, dz = math.cos(ang), math.sin(ang)
        root_rings = [
            _circle_ring(dx * 0.65, 2.6, dz * 0.65, 0.22, 0.22, 6),
            _circle_ring(dx * 1.65, 1.4, dz * 1.65, 0.20, 0.20, 6),
            _circle_ring(dx * 2.35, -0.3, dz * 2.35, 0.16, 0.16, 6),
        ]
        bark.add_loft(root_rings)

    canopy = MeshPart("MangroveFoliage", (0.18, 0.66, 0.38, 1.0), 0.0, 0.78)
    canopy.add_icosphere((0.0, 9.0, 0.0), 4.4, 2.2, 4.4, rings=5, segs=10)
    canopy.add_icosphere((-2.2, 8.2, 1.8), 2.8, 1.6, 2.8, rings=4, segs=8)
    canopy.add_icosphere((2.3, 8.5, -1.6), 2.9, 1.7, 2.9, rings=4, segs=8)
    return [bark, canopy]


def build_coral_skiff() -> list[MeshPart]:
    hull = MeshPart("CoralCreteHull", (0.86, 0.78, 0.62, 1.0), 0.08, 0.68)
    # Tapered sleek hull along Z
    z_profile = [(-2.6, 0.12, 0.25), (-1.4, 0.78, 0.55), (0.0, 0.92, 0.62), (1.4, 0.72, 0.52), (2.6, 0.14, 0.28)]
    rings = []
    for z, w, h in z_profile:
        rings.append([
            (-w, 0.2, z), (0.0, -h * 0.5, z), (w, 0.2, z), (w * 0.85, h * 0.6, z), (-w * 0.85, h * 0.6, z),
        ])
    hull.add_loft(rings)
    # Outrigger pontoon & crossbeams
    hull.add_box((-1.9, 0.0, 0.0), (0.34, 0.28, 3.6))
    hull.add_box((-0.95, 0.36, -0.8), (1.9, 0.10, 0.14))
    hull.add_box((-0.95, 0.36, 0.8), (1.9, 0.10, 0.14))

    mast = MeshPart("MangroveMast", (0.42, 0.30, 0.20, 1.0), 0.0, 0.85)
    mast.add_loft([_circle_ring(0.0, 0.3, -0.2, 0.09, 0.09, 6), _circle_ring(0.0, 4.3, -0.2, 0.05, 0.05, 6)])

    sail = MeshPart("KelpSilkSail", (0.20, 0.88, 0.76, 0.90), 0.0, 0.55, emissive=(0.06, 0.28, 0.24))
    sail.add_tri((0.0, 4.2, -0.2), (0.18, 1.1, 1.85), (0.0, 0.9, -0.2))
    sail.add_tri((0.0, 4.2, -0.2), (0.0, 0.9, -0.2), (-0.12, 1.1, 1.85))
    return [hull, mast, sail]


def build_archive_whale() -> list[MeshPart]:
    body = MeshPart("WhaleTitaniumHull", (0.34, 0.44, 0.52, 1.0), 0.35, 0.52)
    # Sculpted organic whale profile along Z (-12 nose to +13 tail)
    profile = [
        (-11.5, 1.2, 0.9, 0.2), (-8.5, 3.6, 2.8, 0.4), (-3.5, 4.5, 3.8, 0.5),
        (2.5, 3.8, 3.2, 0.3), (7.5, 2.0, 1.8, 0.1), (11.5, 0.7, 0.6, 0.0),
    ]
    rings = []
    for z, rx, ry, y_off in profile:
        pts = []
        for s in range(10):
            a = 2.0 * math.pi * s / 10
            pts.append((math.cos(a) * rx, y_off + math.sin(a) * ry, z))
        rings.append(pts)
    body.add_loft(rings)
    # Swept pectoral hydro-fins + forked tail flukes
    body.add_box((-5.8, -0.8, -2.5), (5.4, 0.35, 2.2))
    body.add_box((5.8, -0.8, -2.5), (5.4, 0.35, 2.2))
    body.add_box((-2.2, 0.0, 12.2), (4.6, 0.32, 2.4))
    body.add_box((2.2, 0.0, 12.2), (4.6, 0.32, 2.4))

    coral = MeshPart("CoralDorsalRidge", (0.94, 0.48, 0.44, 1.0), 0.0, 0.76)
    coral.add_box((0.0, 3.7, -1.5), (1.3, 0.9, 10.0))

    dome = MeshPart("GoldenLibraryDome", (0.98, 0.80, 0.24, 1.0), 0.45, 0.32, emissive=(0.35, 0.24, 0.06))
    dome.add_icosphere((0.0, 4.2, -2.0), 2.1, 1.4, 2.1, rings=5, segs=10)
    return [body, coral, dome]


def build_bronze_wind_chime() -> list[MeshPart]:
    bronze = MeshPart("SaltBronze", (0.76, 0.58, 0.26, 1.0), 0.65, 0.38, emissive=(0.12, 0.22, 0.18))
    # Arch legs + crossbar
    bronze.add_box((-0.75, 1.3, 0.0), (0.14, 2.6, 0.14))
    bronze.add_box((0.75, 1.3, 0.0), (0.14, 2.6, 0.14))
    bronze.add_box((0.0, 2.6, 0.0), (1.7, 0.16, 0.22))
    # 3 hanging tuned bronze tubes
    for x_off, h in [(-0.36, 1.5), (0.0, 1.9), (0.36, 1.3)]:
        bronze.add_loft([
            _circle_ring(x_off, 2.45 - h, 0.0, 0.10, 0.10, 8),
            _circle_ring(x_off, 2.45, 0.0, 0.09, 0.09, 8),
        ])
    return [bronze]


def build_glass_spire_crown() -> list[MeshPart]:
    glass = MeshPart("PreFloodGlass", (0.28, 0.70, 0.82, 0.92), 0.22, 0.24)
    glass.add_loft([
        _circle_ring(0.0, 0.0, 0.0, 5.2, 5.2, 8),
        _circle_ring(0.0, 12.0, 0.0, 4.8, 4.8, 8),
        _circle_ring(0.0, 16.0, 0.0, 3.6, 3.6, 8),
        _circle_ring(0.0, 18.0, 0.0, 2.2, 2.2, 8),
    ])
    gold = MeshPart("SolarRibTrim", (0.94, 0.76, 0.28, 1.0), 0.55, 0.35)
    for k in range(4):
        a = k * math.pi * 0.5
        gold.add_box((math.cos(a) * 4.9, 7.5, math.sin(a) * 4.9), (0.35, 15.0, 0.35))
    return [glass, gold]


def build_aegis_dive_pod() -> list[MeshPart]:
    hull = MeshPart("AegisTitaniumShell", (0.86, 0.72, 0.26, 1.0), 0.45, 0.40)
    hull.add_icosphere((0.0, 0.2, 0.0), 1.25, 1.15, 1.35, rings=6, segs=12)
    hull.add_box((-1.35, 0.0, 0.2), (0.32, 0.32, 0.95))
    hull.add_box((1.35, 0.0, 0.2), (0.32, 0.32, 0.95))

    glass = MeshPart("PanoramicViewport", (0.34, 0.92, 0.98, 0.72), 0.1, 0.12, emissive=(0.14, 0.46, 0.52))
    glass.add_icosphere((0.0, 0.25, -0.72), 0.78, 0.72, 0.65, rings=5, segs=10)
    return [hull, glass]


def build_sky_weave_wind_harp() -> list[MeshPart]:
    frame = MeshPart("CarbonBambooFrame", (0.84, 0.68, 0.36, 1.0), 0.18, 0.55)
    # Swept parabolic twin masts + crown crossbeam
    frame.add_loft([
        _circle_ring(-2.4, 0.0, 0.0, 0.48, 0.48, 8),
        _circle_ring(-2.1, 5.5, 0.0, 0.34, 0.34, 8),
        _circle_ring(-1.2, 11.0, 0.0, 0.22, 0.22, 8),
    ])
    frame.add_loft([
        _circle_ring(2.4, 0.0, 0.0, 0.48, 0.48, 8),
        _circle_ring(2.1, 5.5, 0.0, 0.34, 0.34, 8),
        _circle_ring(1.2, 11.0, 0.0, 0.22, 0.22, 8),
    ])
    frame.add_box((0.0, 11.0, 0.0), (2.9, 0.42, 0.45))
    frame.add_box((0.0, 0.4, 0.0), (5.4, 0.65, 1.4))

    strings = MeshPart("AeolianStrings", (0.64, 0.96, 1.0, 0.92), 0.72, 0.22, emissive=(0.18, 0.44, 0.50))
    for i in range(7):
        x = -1.5 + i * 0.5
        strings.add_box((x, 5.6, 0.0), (0.05, 10.2, 0.05))
    # Solar wind vane finial
    vane = MeshPart("SolarVane", (0.98, 0.80, 0.28, 1.0), 0.55, 0.32, emissive=(0.24, 0.18, 0.05))
    vane.add_icosphere((0.0, 12.1, 0.0), 0.75, 0.75, 0.75, rings=4, segs=8)
    return [frame, strings, vane]


def build_halite_brine_dredger() -> list[MeshPart]:
    hull = MeshPart("SaltTitaniumHull", (0.86, 0.84, 0.78, 1.0), 0.42, 0.48)
    hull.add_box((0.0, 1.2, 0.0), (6.4, 2.2, 4.0))
    hull.add_box((-2.2, 3.2, -0.5), (1.4, 2.4, 1.6))
    hull.add_box((2.2, 3.2, -0.5), (1.4, 2.4, 1.6))
    # Desalination vapor stacks
    for x in (-1.2, 1.2):
        hull.add_loft([
            _circle_ring(x, 2.3, 0.9, 0.42, 0.42, 8),
            _circle_ring(x, 6.5, 0.9, 0.32, 0.32, 8),
        ])

    salt = MeshPart("HaliteCrystalScoop", (0.98, 0.74, 0.32, 1.0), 0.25, 0.35, emissive=(0.28, 0.16, 0.04))
    salt.add_box((0.0, 0.5, -2.6), (4.8, 1.1, 1.6))
    salt.add_icosphere((0.0, 4.6, -0.5), 1.05, 0.85, 1.05, rings=4, segs=8)
    return [hull, salt]


def build_abyssal_seed_vault_airlock() -> list[MeshPart]:
    ring = MeshPart("AbyssalTitaniumBulkhead", (0.24, 0.34, 0.44, 1.0), 0.58, 0.36)
    # Octagonal heavy pressure arch frame
    for k in range(8):
        a = k * math.pi * 0.25
        cx, cy = math.cos(a) * 4.2, 4.4 + math.sin(a) * 4.2
        ring.add_box((cx, cy, 0.0), (1.4, 1.4, 1.6))
    ring.add_box((0.0, 0.5, 0.0), (8.6, 1.0, 2.6))

    core = MeshPart("PelagiaSeedCore", (0.28, 0.96, 0.94, 0.88), 0.15, 0.18, emissive=(0.14, 0.54, 0.56))
    core.add_icosphere((0.0, 4.4, 0.0), 2.2, 2.6, 1.1, rings=6, segs=12)
    gold = MeshPart("ArchiveHelix", (0.98, 0.82, 0.30, 1.0), 0.65, 0.28, emissive=(0.26, 0.20, 0.05))
    for i in range(6):
        y = 1.6 + i * 1.1
        a = i * 1.05
        gold.add_icosphere((math.cos(a) * 2.5, y, math.sin(a) * 1.1), 0.34, 0.34, 0.34, rings=3, segs=6)
        gold.add_icosphere((-math.cos(a) * 2.5, y, -math.sin(a) * 1.1), 0.34, 0.34, 0.34, rings=3, segs=6)
    return [ring, core, gold]


def build_solar_sail_catamaran() -> list[MeshPart]:
    hull = MeshPart("CatamaranTwinHulls", (0.88, 0.84, 0.72, 1.0), 0.14, 0.60)
    for x in (-1.8, 1.8):
        hull.add_loft([
            _circle_ring(x, 0.2, -3.4, 0.16, 0.22, 6),
            _circle_ring(x, 0.3, -1.2, 0.58, 0.45, 6),
            _circle_ring(x, 0.3, 1.4, 0.54, 0.42, 6),
            _circle_ring(x, 0.2, 3.4, 0.18, 0.22, 6),
        ])
    hull.add_box((0.0, 0.75, 0.0), (3.8, 0.24, 3.6))

    sail = MeshPart("PhotovoltaicWingSail", (0.98, 0.76, 0.24, 0.90), 0.32, 0.34, emissive=(0.22, 0.16, 0.04))
    sail.add_tri((0.0, 6.4, -0.4), (1.9, 1.2, 2.2), (0.0, 1.2, -1.6))
    sail.add_tri((0.0, 6.4, -0.4), (-1.9, 1.2, 2.2), (0.0, 1.2, -1.6))
    return [hull, sail]


def build_drift_raft_lantern_beacon() -> list[MeshPart]:
    bamboo = MeshPart("WovenDriftBamboo", (0.58, 0.44, 0.24, 1.0), 0.0, 0.84)
    bamboo.add_loft([
        _circle_ring(0.0, 0.0, 0.0, 2.6, 2.6, 8),
        _circle_ring(0.0, 0.55, 0.0, 2.4, 2.4, 8),
    ])
    for k in range(4):
        a = k * math.pi * 0.5 + 0.4
        px, pz = math.cos(a) * 1.8, math.sin(a) * 1.8
        bamboo.add_loft([
            _circle_ring(px, 0.5, pz, 0.16, 0.16, 6),
            _circle_ring(px * 0.65, 4.8, pz * 0.65, 0.12, 0.12, 6),
        ])
    bamboo.add_loft([
        _circle_ring(0.0, 4.6, 0.0, 2.4, 2.4, 8),
        _circle_ring(0.0, 5.8, 0.0, 0.35, 0.35, 8),
    ])

    orb = MeshPart("BiolumKelpLantern", (0.34, 0.98, 0.76, 0.92), 0.05, 0.25, emissive=(0.16, 0.56, 0.40))
    orb.add_icosphere((0.0, 3.1, 0.0), 1.05, 1.25, 1.05, rings=5, segs=10)
    return [bamboo, orb]


def build_glass_express_monorail_car() -> list[MeshPart]:
    chassis = MeshPart("BrassMaglevChassis", (0.68, 0.54, 0.30, 1.0), 0.58, 0.36)
    chassis.add_box((0.0, 0.9, 0.0), (10.8, 1.2, 3.2))
    chassis.add_box((-4.0, 0.2, 0.0), (2.2, 0.6, 2.6))
    chassis.add_box((4.0, 0.2, 0.0), (2.2, 0.6, 2.6))

    canopy = MeshPart("GlassExpressCanopy", (0.28, 0.86, 0.94, 0.82), 0.18, 0.16, emissive=(0.10, 0.34, 0.40))
    canopy.add_loft([
        [(-5.6, 1.5, -1.4), (5.6, 1.5, -1.4), (5.6, 1.5, 1.4), (-5.6, 1.5, 1.4)],
        [(-4.6, 3.3, -1.1), (4.6, 3.3, -1.1), (4.6, 3.3, 1.1), (-4.6, 3.3, 1.1)],
    ])
    return [chassis, canopy]


def main() -> None:
    builders = {
        "sky_mangrove_tree.glb": build_sky_mangrove_tree,
        "coral_skiff.glb": build_coral_skiff,
        "archive_whale.glb": build_archive_whale,
        "bronze_wind_chime.glb": build_bronze_wind_chime,
        "glass_spire_crown.glb": build_glass_spire_crown,
        "aegis_dive_pod.glb": build_aegis_dive_pod,
        "sky_weave_wind_harp.glb": build_sky_weave_wind_harp,
        "halite_brine_dredger.glb": build_halite_brine_dredger,
        "abyssal_seed_vault_airlock.glb": build_abyssal_seed_vault_airlock,
        "solar_sail_catamaran.glb": build_solar_sail_catamaran,
        "drift_raft_lantern_beacon.glb": build_drift_raft_lantern_beacon,
        "glass_express_monorail_car.glb": build_glass_express_monorail_car,
    }
    for fname, fn in builders.items():
        out = OUT_DIR / fname
        write_glb(out, fn())
        print(f"Generated {out.relative_to(REPO)} ({out.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
