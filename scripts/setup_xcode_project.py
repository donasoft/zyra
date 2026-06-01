#!/usr/bin/env python3
"""Generate Assets.xcassets and Zyra.xcodeproj from source tree."""
from __future__ import annotations

import json
import pathlib
import plistlib
import shutil
import uuid

ROOT = pathlib.Path(__file__).resolve().parents[1]
ZYRA = ROOT / "Zyra"
ASSETS = ZYRA / "Resources" / "Assets.xcassets"
MVP_ASSETS = ROOT / "docs" / "mvp_assets"
PROJECT = ROOT / "Zyra.xcodeproj"


def uid() -> str:
    return uuid.uuid4().hex[:24].upper()


def create_imageset(name: str, png: pathlib.Path):
    folder = ASSETS / f"{name}.imageset"
    folder.mkdir(parents=True, exist_ok=True)
    dest = folder / png.name
    if not dest.exists() or dest.stat().st_mtime < png.stat().st_mtime:
        shutil.copy2(png, dest)
    contents = {
        "images": [{"filename": png.name, "idiom": "universal", "scale": "1x"}],
        "info": {"author": "xcode", "version": 1},
    }
    (folder / "Contents.json").write_text(json.dumps(contents, indent=2))


def import_pngs():
    if ASSETS.exists():
        shutil.rmtree(ASSETS)
    ASSETS.mkdir(parents=True)
    (ASSETS / "AppIcon.appiconset").mkdir()
    (ASSETS / "AppIcon.appiconset" / "Contents.json").write_text(
        json.dumps({"images": [], "info": {"author": "xcode", "version": 1}})
    )
    (ASSETS / "AccentColor.colorset").mkdir()
    (ASSETS / "AccentColor.colorset" / "Contents.json").write_text(
        json.dumps(
            {
                "colors": [{"idiom": "universal"}],
                "info": {"author": "xcode", "version": 1},
            }
        )
    )
    (ASSETS / "Contents.json").write_text(
        json.dumps({"info": {"author": "xcode", "version": 1}})
    )
    seen = set()
    for png in sorted(MVP_ASSETS.rglob("*.png")):
        name = png.stem
        if name in seen:
            continue
        seen.add(name)
        create_imageset(name, png)
    print(f"Imported {len(seen)} imagesets")


def collect_swift_files() -> list[pathlib.Path]:
    files = sorted(ZYRA.rglob("*.swift"))
    tests = sorted((ROOT / "ZyraTests").rglob("*.swift"))
    return files + tests


def pbxproj_content(swift_files: list[pathlib.Path]) -> str:
    target = uid()
    test_target = uid()
    project = uid()
    main_group = uid()
    products = uid()
    sources_phase = uid()
    resources_phase = uid()
    test_sources = uid()
    frameworks_build = uid()
    app_product = uid()
    test_product = uid()
    config_list = uid()
    target_config = uid()
    test_config_list = uid()
    test_target_config = uid()
    project_config = uid()
    debug_config = uid()
    release_config = uid()
    debug_target = uid()
    release_target = uid()
    debug_test = uid()
    release_test = uid()

    file_refs: dict[pathlib.Path, str] = {}
    build_files: list[tuple[str, str]] = []
    for f in swift_files:
        if "ZyraTests" in str(f):
            continue
        ref = uid()
        file_refs[f] = ref
        bf = uid()
        build_files.append((bf, ref))

    test_refs: dict[pathlib.Path, str] = {}
    test_build_files: list[tuple[str, str]] = []
    for f in swift_files:
        if "ZyraTests" not in str(f):
            continue
        ref = uid()
        test_refs[f] = ref
        bf = uid()
        test_build_files.append((bf, ref))

    assets_ref = uid()
    char_set_ref = uid()
    char_tpl_ref = uid()

    resource_refs = [
        (assets_ref, "Assets.xcassets"),
        (char_set_ref, "CharacterSet.json"),
        (char_tpl_ref, "CharacterTemplates.json"),
    ]

    def rel(p: pathlib.Path) -> str:
        return p.relative_to(ROOT).as_posix()

    lines = [
        "// !$*UTF8*$!",
        "{",
        "\tarchiveVersion = 1;",
        "\tclasses = {",
        "\t};",
        "\tobjectVersion = 56;",
        "\tobjects = {",
        f"\t\t{app_product} /* Zyra.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = Zyra.app; sourceTree = BUILT_PRODUCTS_DIR; }};",
        f"\t\t{test_product} /* ZyraTests.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = ZyraTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};",
    ]

    for f, ref in file_refs.items():
        lines.append(
            f"\t\t{ref} /* {f.name} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {f.name}; sourceTree = \"<group>\"; }};"
        )
    for f, ref in test_refs.items():
        lines.append(
            f"\t\t{ref} /* {f.name} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {f.name}; sourceTree = \"<group>\"; }};"
        )
    for ref, name in resource_refs:
        if name.endswith(".xcassets"):
            ftype = "folder.assetcatalog"
        elif name.endswith(".json"):
            ftype = "text.json"
        else:
            ftype = "text"
        lines.append(
            f"\t\t{ref} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = {ftype}; path = {name}; sourceTree = \"<group>\"; }};"
        )

    for bf, ref in build_files:
        lines.append(
            f"\t\t{bf} /* in Sources */ = {{isa = PBXBuildFile; fileRef = {ref}; }};"
        )
    for bf, ref in test_build_files:
        lines.append(
            f"\t\t{bf} /* in Sources */ = {{isa = PBXBuildFile; fileRef = {ref}; }};"
        )
    for ref, name in resource_refs:
        bf = uid()
        lines.append(
            f"\t\t{bf} /* {name} in Resources */ = {{isa = PBXBuildFile; fileRef = {ref}; }};"
        )

    # Groups - simplified flat groups under Zyra
    zyra_group = uid()
    res_group = uid()
    test_group = uid()

    lines.extend(
        [
            f"\t\t{products} /* Products */ = {{",
            "\t\t\tisa = PBXGroup;",
            "\t\t\tchildren = (",
            f"\t\t\t\t{app_product} /* Zyra.app */,",
            f"\t\t\t\t{test_product} /* ZyraTests.xctest */,",
            "\t\t\t);",
            "\t\t\tname = Products;",
            "\t\t\tsourceTree = \"<group>\";",
            "\t\t};",
            f"\t\t{res_group} /* Resources */ = {{",
            "\t\t\tisa = PBXGroup;",
            "\t\t\tchildren = (",
        ]
    )
    for ref, name in resource_refs:
        lines.append(f"\t\t\t\t{ref} /* {name} */,")
    lines.append("\t\t\t);")
    lines.append("\t\t\tpath = Resources;")
    lines.append('\t\t\tsourceTree = "<group>";')
    lines.append("\t\t};")

    lines.extend([f"\t\t{zyra_group} /* Zyra */ = {{", "\t\t\tisa = PBXGroup;", "\t\t\tchildren = ("])
    for f, ref in sorted(file_refs.items(), key=lambda x: str(x[0])):
        lines.append(f"\t\t\t\t{ref} /* {f.name} */,")
    lines.append(f"\t\t\t\t{res_group} /* Resources */,")
    lines.append("\t\t\t);")
    lines.append("\t\t\tpath = Zyra;")
    lines.append('\t\t\tsourceTree = "<group>";')
    lines.append("\t\t};")

    lines.extend([f"\t\t{test_group} /* ZyraTests */ = {{", "\t\t\tisa = PBXGroup;", "\t\t\tchildren = ("])
    for f, ref in sorted(test_refs.items(), key=lambda x: str(x[0])):
        lines.append(f"\t\t\t\t{ref} /* {f.name} */,")
    lines.append("\t\t\t);")
    lines.append("\t\t\tpath = ZyraTests;")
    lines.append('\t\t\tsourceTree = "<group>";')
    lines.append("\t\t};")

    lines.extend(
        [
            f"\t\t{main_group} = {{",
            "\t\t\tisa = PBXGroup;",
            "\t\t\tchildren = (",
            f"\t\t\t\t{zyra_group} /* Zyra */,",
            f"\t\t\t\t{test_group} /* ZyraTests */,",
            f"\t\t\t\t{products} /* Products */,",
            "\t\t\t);",
            "\t\t\tsourceTree = \"<group>\";",
            "\t\t};",
            f"\t\t{sources_phase} /* Sources */ = {{",
            "\t\t\tisa = PBXSourcesBuildPhase;",
            "\t\t\tbuildActionMask = 2147483647;",
            "\t\t\tfiles = (",
        ]
    )
    for bf, _ in build_files:
        lines.append(f"\t\t\t\t{bf} /* in Sources */,")
    lines.extend(
        [
            "\t\t\t);",
            "\t\t\trunOnlyForDeploymentPostprocessing = 0;",
            "\t\t};",
            f"\t\t{resources_phase} /* Resources */ = {{",
            "\t\t\tisa = PBXResourcesBuildPhase;",
            "\t\t\tbuildActionMask = 2147483647;",
            "\t\t\tfiles = (",
        ]
    )
    # resource build file ids - need to track them; simplified: regenerate
    lines.extend(
        [
            "\t\t\t);",
            "\t\t\trunOnlyForDeploymentPostprocessing = 0;",
            "\t\t};",
        ]
    )

    # This pbx generator is getting too complex - use xcodegen yaml instead

    return ""


def write_project_yaml():
    """Use XcodeGen project.yml for reliable project generation."""
    yaml = ROOT / "project.yml"
    yaml.write_text(
        """
name: Zyra
options:
  bundleIdPrefix: com.zyra
  deploymentTarget:
    iOS: "15.0"
  xcodeVersion: "15.0"
settings:
  base:
    SWIFT_VERSION: "5.0"
    TARGETED_DEVICE_FAMILY: "2"
    INFOPLIST_KEY_UISupportedInterfaceOrientations: "UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"
    INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad: "UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"
    INFOPLIST_KEY_UIRequiresFullScreen: YES
targets:
  Zyra:
    type: application
    platform: iOS
    sources:
      - path: Zyra
        excludes:
          - Resources/**
      - path: Zyra/Resources
        type: folder
        buildPhase: resources
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.zyra.fight
        GENERATE_INFOPLIST_FILE: YES
        INFOPLIST_KEY_CFBundleDisplayName: 字斗
        INFOPLIST_KEY_UILaunchScreen_Generation: YES
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
  ZyraTests:
    type: bundle.unit-test
    platform: iOS
    sources:
      - ZyraTests
    dependencies:
      - target: Zyra
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.zyra.fight.tests
        GENERATE_INFOPLIST_FILE: YES
"""
    )
    print(f"Wrote {yaml}")


def main():
    import_pngs()
    write_project_yaml()


if __name__ == "__main__":
    main()
