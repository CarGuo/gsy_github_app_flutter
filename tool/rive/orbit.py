"""Light the original migrated GSY Earth. Use Python 3.10+ and Rive CLI 1.0.2."""

from pathlib import Path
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


def gradient(shape, x, y, radius, stops):
    paint = add(
        add(shape, "Fill"),
        "RadialGradient",
        startX=x,
        startY=y,
        endX=x + radius,
        endY=y,
    )
    for pos, color in stops:
        add(paint, "GradientStop", position=pos, colorValue=color)


def disk(parent, name, radius, **attrs):
    shape = add(parent, "Shape", name=name, **attrs)
    add(shape, "Ellipse", width=radius * 2, height=radius * 2)
    return shape


def glow(parent, x, y, radius, rgb, alpha, **attrs):
    shape = disk(parent, "Scattered light", radius, x=x, y=y, **attrs)
    gradient(shape, 0, 0, radius, [(0, alpha + rgb), (1, "00" + rgb)])


def twinkle(sky, node, phase, frequency, minimum):
    if not node.get("id"):
        node.set("id", f"0:{next(ids)}")
    track = add(
        add(sky, "KeyedObject", objectId=node.get("id")),
        "KeyedProperty",
        propertyKey=18,
    )
    for frame in range(0, 361, 6):
        t = 0.5 + 0.5 * math.cos(math.tau * (frequency * frame / 360 + phase))
        add(
            track,
            "KeyFrameDouble",
            frame=frame,
            value=minimum + (1 - minimum) * t * t,
            interpolationType="linear",
        )


def light(root):
    board = root.find("Artboard")
    # The Flutter viewport clips the header. Leave the sky visible beyond the
    # original frame when a wide screen would otherwise crop the planet.
    board.set("clip", "false")

    def source(name):
        return board.find(f".//*[@name='{name}']")

    # Keep the original coastline, crater masks, pull timeline and all original
    # transforms. The converted draw rules just chain shapes in document order.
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

    # Camera-space light stays put as the map and craters pass underneath.
    front = ET.Element("Node", name="Moonlight")
    board.insert(1, front)
    back = ET.Element("Node", name="Atmosphere")
    board.insert(list(board).index(source("big")), back)
    water = source("Water")
    water.remove(water.find("Fill"))
    gradient(
        water,
        80,
        -155,
        354,
        [(0, "FF518894"), (0.42, "FF315465"), (0.74, "FF202E3C"), (1, "FF161E2A")],
    )

    cx, cy, r = 512, 384, 238.5
    globe = add(front, "Node", name="Earth light", x=cx, y=cy)
    gradient(
        disk(globe, "Limb", r + 2),
        0,
        0,
        r + 2,
        [
            (0, "004192A4"),
            (0.78, "004192A4"),
            (0.94, "205BBBC7"),
            (0.984, "638FD9DE"),
            (0.993, "C0C6F8FE"),
            (1, "0079E8FE"),
        ],
    )
    gradient(
        disk(globe, "Day and night", r),
        114,
        -191,
        466,
        [
            (0, "A7FFFED7"),
            (0.14, "44FFFFDC"),
            (0.32, "05DAFFDF"),
            (0.47, "00062D37"),
            (0.60, "49042331"),
            (0.73, "C0041421"),
            (0.86, "F608101E"),
            (1, "FF020710"),
        ],
    )
    gradient(
        disk(back, "Atmospheric haze", 310, x=cx, y=cy),
        0,
        0,
        310,
        [
            (0, "FF79ECFE"),
            (0.76, "DF66D7F7"),
            (0.78, "753DCDD9"),
            (0.83, "2C3698BE"),
            (1, "003288C0"),
        ],
    )
    # Sunrise on the upper-right horizon. Keep the bright core narrow.
    flare = add(front, "Node", name="Sunrise", x=620, y=171.5, rotation=0.47)
    glow(flare, 0, 0, 103, "C0FCFF", "68")
    glow(flare, 0, 0, 113, "F8FFEA", "CB", scaleY=0.055)
    glow(flare, 0, 0, 33, "FFFFEF", "E0")
    twinkle(sky, flare, 0, 2, 0.55)

    mx, my = 864.5, 114.58
    moon = add(front, "Node", name="Pearl", x=mx, y=my)
    gradient(
        disk(moon, "Lunar horizon", 62),
        -26,
        -29,
        104,
        [
            (0, "88FFFFF0"),
            (0.36, "00FFF8E5"),
            (0.62, "1A585A68"),
            (0.78, "7E424865"),
            (0.92, "E5202B42"),
            (1, "F5020C1A"),
        ],
    )
    gradient(
        disk(back, "Moon glow", 105, x=mx, y=my),
        0,
        0,
        105,
        [(0, "CCFFFFE3"), (0.58, "55FFF9D7"), (0.68, "20DBEEFF"), (1, "00BBD7FF")],
    )

    # Preserve the small original stars, grouped by phase for cheap playback.
    stars = source("big").find("Node/Node")
    original = list(stars)
    for star in original:
        stars.remove(star)
    for i in range(10):
        group = add(stars, "Node", name=f"Stars {i}")
        group.extend(original[i::10])
        twinkle(sky, group, i * 0.382, 3 + i % 4, 0.23)

    night = add(back, "Node", name="Distant stars")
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

    night = add(board, "Shape", name="Night")
    add(night, "Rectangle", x=512, y=384, width=3072, height=768)
    gradient(
        night, 555, 300, 530, [(0, "FF103344"), (0.6, "FF050F1A"), (1, "FF010408")]
    )


if __name__ == "__main__":
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else SOURCE
    if hashlib.sha256(path.read_bytes()).hexdigest() != ORIGINAL:
        raise ValueError("Expected original OldFlareToRive loading_world/scene.rml")
    document = ET.parse(path)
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
