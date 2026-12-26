"""Light the original migrated GSY Earth. Use Python 3.10+ and Rive CLI 1.0.2."""

from pathlib import Path
import copy
import hashlib
import itertools
import json
import math
import shutil
import subprocess
import sys
import xml.etree.ElementTree as ET

PROJECT = Path(__file__).resolve().parents[2]
SOURCE = PROJECT.parent / "OldFlareToRive/projects/loading_world/scene.rml"
ORIGINAL = "dd5b4c2d5a932db6cb6c5b85751c01e07295f2d084a0ccd2ad06533f976085a1"
ids = itertools.count(5000)


def add(parent, tag, **attrs):
    def value(v):
        return f"{v:.4f}" if isinstance(v, float) else str(v)

    return ET.SubElement(parent, tag, {k: value(v) for k, v in attrs.items()})


def gradient(shape, x, y, radius, inner, outer, *, stroke=None):
    # 8.2.6: intermediate radial stops fragment on Maleoon 910 with Impeller.
    # Use two endpoints per light and vary the radius of each falloff instead.
    paint = add(
        add(shape, "Fill") if stroke is None else add(shape, "Stroke", thickness=stroke),
        "RadialGradient",
        startX=x,
        startY=y,
        endX=x + radius,
        endY=y,
    )
    for pos, color in enumerate((inner, outer)):
        add(paint, "GradientStop", position=pos, colorValue=color)


def disk(parent, name, radius, **attrs):
    shape = add(parent, "Shape", name=name, **attrs)
    add(shape, "Ellipse", width=radius * 2, height=radius * 2)
    return shape


def glow(parent, x, y, radius, rgb, alpha, **attrs):
    shape = disk(parent, "Scattered light", radius, x=x, y=y, **attrs)
    gradient(shape, 0, 0, radius, alpha + rgb, "00" + rgb)


def keyframes(animation, node, **properties):
    keys = {"x": 13, "y": 14, "rotation": 15, "scaleX": 16, "scaleY": 17, "opacity": 18}
    if not node.get("id"):
        node.set("id", f"0:{next(ids)}")
    target = add(animation, "KeyedObject", objectId=node.get("id"))
    for prop, frames in properties.items():
        track = add(target, "KeyedProperty", propertyKey=keys[prop])
        for frame, value in frames:
            add(
                track,
                "KeyFrameDouble",
                frame=frame,
                value=value,
                interpolationType="linear",
            )


def twinkle(sky, node, phase, frequency, minimum):
    frames = []
    for frame in range(0, 361, 6):
        t = 0.5 + 0.5 * math.cos(math.tau * (frequency * frame / 360 + phase))
        frames.append((frame, minimum + (1 - minimum) * t * t))
    keyframes(sky, node, opacity=frames)


def lunar_rotation(board, sky, moon, cx, cy, radius):
    # 8.2.6: the original strip of craters followed the finger-driven Earth
    # track, so it froze on hold. Project the same paths on the running sky
    # timeline, leaving the rim, crescent shadow and clipping mask stationary.
    surface = moon.find("Node[@name='moon Pahar']")
    earth = board.find("LinearAnimation[@name='Earth Moving']")
    earth.remove(earth.find(f"KeyedObject[@objectId='{surface.get('id')}']"))
    scale = 3
    surface.attrib.update(
        x=f"{cx - float(moon.get('x')):.4f}",
        y=f"{cy - float(moon.get('y')):.4f}",
        scaleX=str(scale),
        scaleY=str(scale),
    )
    # Latitude and longitude of the eight original crater outlines.
    locations = [
        (36, -8), (-29, 56), (23, 81), (-21, 14),
        (42, 155), (-44, -103), (9, -51), (-8, -159),
    ]
    for crater, (lat, lon) in zip(surface.findall("Shape"), locations, strict=True):
        rim = max(abs(float(v.get("x"))) for v in crater.find("PointsPath"))
        crater.remove(crater.find("Fill"))
        gradient(crater, 0, 0, rim, "FFE8E9F0", "FF9EA5BA")
        latitude = math.radians(lat)
        y = math.sin(latitude)
        crater.set("y", str(radius * y / scale))
        frames = dict(x=[], rotation=[], scaleX=[], opacity=[])
        for f in range(0, 361, 6):
            angle = math.radians(lon - f)
            x = math.cos(latitude) * math.sin(angle)
            z = math.cos(latitude) * math.cos(angle)
            # Orthographic projection compresses a circular crater along the
            # radial axis. Fade the sliver as its center crosses the limb.
            frames["x"].append((f, radius * x / scale))
            frames["rotation"].append((f, math.atan2(y, x)))
            frames["scaleX"].append((f, max(0.01, z)))
            frames["opacity"].append((f, max(0, min(1, z / 0.2))))
        for name, values in frames.items():
            crater.set(name, str(values[0][1]))
        keyframes(sky, crater, **frames)


def horizon(board, front, back, water, cx, cy, r):
    # 8.2.4: Flutter scrubs these timelines independently of the looping sky.
    # Rotate the light, not the map or the circular mask that clips it.
    energy = add(board, "LinearAnimation", name="Atmosphere", fps=60, duration=60)
    release = add(board, "LinearAnimation", name="Sunrise", fps=60, duration=48)
    start = -0.78
    direction = [(0, start), (60, 0.68)]
    globe = add(front, "Node", name="Earth light", x=cx, y=cy, rotation=start)
    air = add(back, "Node", name="Sky light", x=cx, y=cy, rotation=start)
    keyframes(energy, globe, rotation=direction)
    keyframes(energy, air, rotation=direction)

    # Offset the scatter toward the sun. The globe masks its blue core, so
    # widening the atmosphere never washes out the green land underneath.
    haze = add(air, "Node", name="Atmospheric haze", y=-11, opacity=0.35)
    glow(haze, 0, 0, 274, "7FF6FF", "FF")
    glow(haze, 0, 0, 328, "2183ED", "B2")
    spread = [(0, 1), (60, 1.024)]
    keyframes(energy, haze, opacity=[(0, 0.35), (60, 1)], scaleX=spread, scaleY=spread)

    # The release glint moves relative to the current light direction. A
    # gradient stroke keeps its bright core on the arc, even during rebound.
    pulse = add(globe, "Node", name="Horizon sweep", opacity=0)
    gradient(
        disk(pulse, "Sunlit arc", r),
        0,
        -r,
        126,
        "FFFFF7CA", "006FEAFF",
        stroke=3.5,
    )
    glow(pulse, 0, -r, 102, "83EFFF", "89", scaleY=0.39)
    glow(pulse, 0, -r, 35, "FFF0BC", "E0", scaleY=0.46)
    keyframes(
        release,
        pulse,
        opacity=[
            (0, 0), (3, 0.19), (7, 0.84), (10, 1), (16, 0.88),
            (24, 0.56), (34, 0.21), (41, 0.05), (48, 0),
        ],
        rotation=[
            (frame, 0.74 - 1.55 * (1 - frame / 48) ** 3)
            for frame in range(0, 49, 3)
        ],
    )

    dawn = add(globe, "Node", name="Dawn", opacity=0.47, scaleX=0.75)
    glow(dawn, 0, -r, 26, "FFF7CD", "BA", scaleY=0.48)
    glow(dawn, 0, -r, 104, "78ECFF", "7E", scaleY=0.48)
    keyframes(
        energy, dawn, scaleX=[(0, 0.75), (60, 1.28)], opacity=[(0, 0.47), (60, 1)]
    )
    # Keep the narrow rim on the actual silhouette. The offset glow above
    # moves with the light while the planet stays circular at every depth.
    rim = disk(globe, "Limb", r, opacity=0.53)
    gradient(rim, 0, -r, 2 * r, "FFC3FBFF", "2B56B9FE", stroke=2.5)
    keyframes(energy, rim, opacity=[(0, 0.53), (60, 0.92)])
    gradient(disk(globe, "Day and night", r), 0, -188, 430, "00FFFADE", "FF020710")

    # 8.2.4: World includes the hidden flat map. Keep Map clipped to Water,
    # but never let those coastlines punch holes back through the ocean.
    water.remove(water.find("ClippingShape"))
    water.remove(water.find("Fill"))
    gradient(water, 0, -125, 354, "FF417F90", "FF111C2A")


def export_coastline(root):
    # Render the original vector continents without the flat scrolling mask.
    # Longitude wraps in the Pacific. The two poles have an ocean margin.
    out = PROJECT / "build" / "coastline"
    out.mkdir(parents=True, exist_ok=True)
    scene = ET.Element("Rive", version="1", kind="fragment")
    board = add(scene, "Artboard", name="Artboard", width=1024, height=512)
    land = copy.deepcopy(root.find(".//*[@name='Map']"))
    land.remove(land.find("ClippingShape"))
    land.attrib.update(x="0", y="-275.2", scaleX="1.68", scaleY="1.28")
    for shape in land.iter("Shape"):
        for rule in shape.findall("DrawRules"):
            shape.remove(rule)
    for fill in land.iter("SolidColor"):
        fill.set("colorValue", "FFFFFFFF")
    board.append(land)
    sea = add(board, "Shape", name="Sea")
    add(sea, "Rectangle", x=512, y=256, width=1024, height=512)
    add(add(sea, "Fill"), "SolidColor", colorValue="FF000000")
    (out / "rive.yaml").write_text("name: coastline\nmain: Artboard\n")
    ET.ElementTree(scene).write(out / "scene.rml", encoding="utf-8")
    texture = PROJECT / "static/images/orbit_coast.png"
    subprocess.run(["rive", out, "--viewport=1024x512", f"--screenshot={texture}"], check=True)


def light(root):
    board = root.find("Artboard")
    # The Flutter viewport clips the header. Leave the sky visible beyond the
    # original frame when a wide screen would otherwise crop the planet.
    board.set("clip", "false")

    def source(name):
        return board.find(f".//*[@name='{name}']")

    # Keep the original coastline and crater masks. The converted draw rules
    # just chain shapes in document order.
    for shape in board.iter("Shape"):
        for rule in shape.findall("DrawRules"):
            shape.remove(rule)
    for name in ["up Shadow", "Down Shadow"]:
        board.remove(source(name))

    sky = add(
        board,
        "LinearAnimation",
        id="0:4900",
        name="Starlight",
        fps=60,
        duration=360,
        loopValue="loop",
    )
    layer = add(board.find("StateMachine"), "StateMachineLayer", name="Starlight")
    add(layer, "AnyState", x=0, y=-120)
    add(layer, "ExitState", x=220, y=-120)
    add(add(layer, "EntryState"), "StateTransition", stateToId="0:4901")
    add(layer, "AnimationState", id="0:4901", animationId=sky.get("id"), x=220, y=0)

    # Keep both bodies, their masks and the light in one reference frame.
    # The two star fields stay on the artboard, outside the zoom.
    cx, cy, r = 512, 384, 238.5
    depth = add(board, "LinearAnimation", name="Orbit depth", fps=60, duration=60)
    pivot = ET.Element("Node", name="Orbit", x=str(cx), y=str(cy))
    board.insert(1, pivot)
    # Orbit depth and the Flutter shader use the same projected radius and
    # center. Move the bodies through a stationary field of remote stars.
    zoom = [(0, 0.42), (60, 1.14)]
    keyframes(depth, pivot, scaleX=zoom, scaleY=zoom, y=[(0, 164), (60, 394)])
    # The original Rive map remains visible in standalone CLI previews.
    # The in-app projection replaces its flat translation.
    keyframes(depth, source("Map"), opacity=[(0, 0), (60, 0)])
    orbit = add(pivot, "Node", name="Bodies", x=-cx, y=-cy)
    front = add(orbit, "Node", name="Moonlight")
    for name in ["moon", "World"]:
        body = source(name)
        board.remove(body)
        orbit.append(body)
    back = add(orbit, "Node", name="Outer light")
    horizon(board, front, back, source("Water"), cx, cy, r)

    mx, my, mr = 864.5, 114.58, 62
    lunar_rotation(board, sky, source("moon"), mx, my, mr)
    moon = add(front, "Node", name="Pearl", x=mx, y=my)
    # A lit cap over the crater details and a separate shadow falling
    # towards the far limb retain a rounded moon without a segmented ramp.
    gradient(disk(moon, "Lunar horizon", mr), -31, -32, 111, "18FFF9E5", "EF162244")
    glow(back, mx, my, 76, "FFF9D7", "DD")
    glow(back, mx, my, 105, "BBD7FF", "75")

    # Preserve the small original stars, grouped by phase for cheap playback.
    stars = source("big").find("Node/Node")
    original = list(stars)
    for star in original:
        stars.remove(star)
    for i in range(10):
        group = add(stars, "Node", name=f"Stars {i}")
        group.extend(original[i::10])
        twinkle(sky, group, i * 0.382, 3 + i % 4, 0.23)

    night = ET.Element("Node", name="Distant stars")
    board.insert(list(board).index(source("big")), night)
    for i, (x, y, size) in enumerate(
        [
            (112, 218, 1),
            (223, 83, 0.73),
            (347, 125, 0.8),
            (529, 50, 0.65),
            (701, 101, 1),
            (760, 243, 0.72),
            (921, 279, 0.8),
            (252, 309, 0.65),
            (402, 47, 0.56),
            (79, 71, 0.55),
            (969, 139, 0.62),
            (813, 354, 0.9),
            (-62, 136, 0.65),
            (-179, 203, 0.96),
            (-277, 59, 0.52),
            (1104, 187, 0.8),
            (1198, 76, 0.66),
            (1313, 232, 1),
        ]
    ):
        star = add(night, "Node", name="Glint", x=x, y=y, scaleX=size, scaleY=size)
        add(add(disk(star, "Core", 2.65), "Fill"), "SolidColor", colorValue="FFFFFFFF")
        for angle in (0, math.pi / 2):
            glow(star, 0, 0, 15, "E6FDFF", "F0", scaleY=0.10, rotation=angle)
        glow(star, 0, 0, 18, "A0F3FF", "6A")
        twinkle(sky, star, i * 0.382, 3 + i % 3, 0.16)
        # Parallax comes from the projected distance of each star, with
        # the fastest near stars leaving the field as the planet approaches.
        distances = [(f, 0.68 / (1 - f / 60 * (0.43 + i % 3 * 0.145)))
                     for f in range(0, 61, 5)]
        sizes = [(f, size * s) for f, s in distances]
        keyframes(depth, star,
                  x=[(f, cx + (x - cx) * s) for f, s in distances],
                  y=[(f, 276 + (y - 276) * s) for f, s in distances],
                  scaleX=sizes, scaleY=sizes)

    night = add(board, "Shape", name="Night")
    add(night, "Rectangle", x=512, y=384, width=3072, height=768)
    gradient(night, 555, 300, 445, "FF103344", "FF010408")


if __name__ == "__main__":
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else SOURCE
    if hashlib.sha256(path.read_bytes()).hexdigest() != ORIGINAL:
        raise ValueError("Expected original OldFlareToRive loading_world/scene.rml")
    document = ET.parse(path)
    export_coastline(document.getroot())
    light(document.getroot())
    out = PROJECT / "build" / "orbit"
    out.mkdir(parents=True, exist_ok=True)
    (out / "rive.yaml").write_text("name: loading_world_now\nmain: Artboard\n")
    ET.indent(document)
    document.write(out / "scene.rml", encoding="utf-8")
    subprocess.run(["rive", out, "--verify"], check=True)
    report = json.loads(subprocess.check_output(["rive", "inspect", out, "--json"]))
    if report["problems"]:
        raise ValueError(report["problems"][:5])
    subprocess.run(["rive", out, "--once"], check=True)
    shutil.copyfile(
        out / "build/loading_world_now.riv",
        PROJECT / "static/file/loading_world_now.riv",
    )
