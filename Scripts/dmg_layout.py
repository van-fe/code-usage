import argparse
import hashlib
from pathlib import Path

from ds_store import DSStore
from mac_alias import Alias


BACKGROUND = Path(".background/installer-background@2x.png")
POSITIONS = {"CodeUsage.app": (204, 337), "Applications": (573, 337)}
WINDOW_BOUNDS = "{{120, 100}, {780, 530}}"


def write_layout(volume):
    background = volume / BACKGROUND
    alias = Alias.for_file(str(background))
    with DSStore.open(str(volume / ".DS_Store"), "w+") as store:
        store["."]["vSrn"] = ("long", 1)
        store["."]["vstl"] = ("type", b"icnv")
        store["."]["bwsp"] = {
            "WindowBounds": WINDOW_BOUNDS,
            "ShowToolbar": False,
            "ShowStatusBar": False,
            "ShowPathbar": False,
            "ShowSidebar": False,
            "ShowTabView": False,
            "ContainerShowSidebar": False,
            "PreviewPaneVisibility": False,
            "SidebarWidth": 0,
        }
        store["."]["icvp"] = {
            "viewOptionsVersion": 1,
            "backgroundType": 2,
            "backgroundImageAlias": alias.to_bytes(),
            "backgroundColorRed": 1.0,
            "backgroundColorGreen": 1.0,
            "backgroundColorBlue": 1.0,
            "gridOffsetX": 0.0,
            "gridOffsetY": 0.0,
            "gridSpacing": 100.0,
            "arrangeBy": "none",
            "showIconPreview": True,
            "showItemInfo": False,
            "labelOnBottom": True,
            "textSize": 14.0,
            "iconSize": 128.0,
            "scrollPositionX": 0.0,
            "scrollPositionY": 0.0,
        }
        for name, position in POSITIONS.items():
            store[name]["Iloc"] = position


def verify_layout(volume, source):
    background = volume / BACKGROUND
    if not background.is_file():
        raise ValueError("DMG is missing its original background image")
    if hashlib.sha256(background.read_bytes()).digest() != hashlib.sha256(source.read_bytes()).digest():
        raise ValueError("DMG background does not match the original artwork")
    with DSStore.open(str(volume / ".DS_Store"), "r") as store:
        if store["."]["vstl"] != (b"type", b"icnv"):
            raise ValueError("DMG must open in icon view")
        window = store["."]["bwsp"]
        if window["WindowBounds"] != WINDOW_BOUNDS or any(
            window[key] for key in ("ShowToolbar", "ShowStatusBar", "ShowPathbar", "ShowSidebar")
        ):
            raise ValueError("DMG window layout is incorrect")
        view = store["."]["icvp"]
        if (view["backgroundType"], view["iconSize"], view["textSize"], view["arrangeBy"]) != (2, 128, 14, "none"):
            raise ValueError("DMG icon view settings are incorrect")
        alias = Alias.from_bytes(view["backgroundImageAlias"])
        if alias.target.filename != background.name or alias.target.cnid != background.stat().st_ino:
            raise ValueError("DMG background alias does not point to the bundled image")
        for name, position in POSITIONS.items():
            if store[name]["Iloc"] != position:
                raise ValueError(f"DMG icon position is incorrect: {name}")
    print("DMG background, alias, window bounds, and icon positions verified")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("volume", type=Path)
    parser.add_argument("background_source", type=Path)
    parser.add_argument("--verify", action="store_true")
    args = parser.parse_args()
    if not args.verify:
        write_layout(args.volume)
    verify_layout(args.volume, args.background_source)


if __name__ == "__main__":
    main()
