#!/usr/bin/env python3
"""Create Zyra.xcodeproj with all Swift sources and resources."""
from __future__ import annotations

import json
import pathlib
import shutil
import subprocess
import uuid

ROOT = pathlib.Path(__file__).resolve().parents[1]
ZYRA = ROOT / "Zyra"
ASSETS = ZYRA / "Resources" / "Assets.xcassets"
MVP = ROOT / "docs" / "mvp_assets"
PROJECT_DIR = ROOT / "Zyra.xcodeproj"


def uid() -> str:
    return uuid.uuid4().hex[:24].upper()


def import_pngs():
    if ASSETS.exists():
        shutil.rmtree(ASSETS)
    ASSETS.mkdir(parents=True)
    (ASSETS / "Contents.json").write_text(json.dumps({"info": {"author": "xcode", "version": 1}}))
    (ASSETS / "AppIcon.appiconset").mkdir()
    (ASSETS / "AppIcon.appiconset" / "Contents.json").write_text(
        json.dumps({"images": [], "info": {"author": "xcode", "version": 1}})
    )
    (ASSETS / "AccentColor.colorset").mkdir()
    (ASSETS / "AccentColor.colorset" / "Contents.json").write_text(
        json.dumps({"colors": [{"idiom": "universal"}], "info": {"author": "xcode", "version": 1}})
    )
    seen = set()
    for png in sorted(MVP.rglob("*.png")):
        if png.stem in seen:
            continue
        seen.add(png.stem)
        folder = ASSETS / f"{png.stem}.imageset"
        folder.mkdir()
        shutil.copy2(png, folder / png.name)
        (folder / "Contents.json").write_text(
            json.dumps(
                {
                    "images": [{"filename": png.name, "idiom": "universal", "scale": "1x"}],
                    "info": {"author": "xcode", "version": 1},
                },
                indent=2,
            )
        )
    print(f"Assets: {len(seen)} imagesets")


def swift_files() -> list[pathlib.Path]:
    app = sorted((ZYRA).rglob("*.swift"))
    tests = sorted((ROOT / "ZyraTests").rglob("*.swift"))
    return app, tests


def write_pbxproj(app_swift: list[pathlib.Path], test_swift: list[pathlib.Path]):
    # IDs
    ids = {k: uid() for k in [
        "project", "main_group", "products", "zyra_group", "test_group", "res_group",
        "app_target", "test_target", "app_product", "test_product",
        "app_sources", "app_resources", "test_sources", "frameworks", "test_frameworks",
        "proj_config_list", "app_config_list", "test_config_list",
        "debug_proj", "release_proj", "debug_app", "release_app", "debug_test", "release_test",
    ]}
    file_refs: dict[pathlib.Path, str] = {}
    build_files: list[tuple[str, str, str]] = []

    for f in app_swift:
        ref = uid()
        file_refs[f] = ref
        bf = uid()
        build_files.append((bf, ref, "app_sources"))

    test_refs: dict[pathlib.Path, str] = {}
    test_bfs: list[tuple[str, str]] = []
    for f in test_swift:
        ref = uid()
        test_refs[f] = ref
        bf = uid()
        test_bfs.append((bf, ref))

    res_items = [
        ("Assets.xcassets", "folder.assetcatalog"),
        ("CharacterSet.json", "text.json"),
        ("CharacterTemplates.json", "text.json"),
    ]
    res_refs = {name: uid() for name, _ in res_items}
    res_bfs = [(uid(), res_refs[name], name) for name, _ in res_items]

    def p(path: pathlib.Path) -> str:
        return path.relative_to(ROOT).as_posix()

    lines = [
        "// !$*UTF8*$!",
        "{",
        "\tarchiveVersion = 1;",
        "\tclasses = {};",
        "\tobjectVersion = 56;",
        "\tobjects = {",
        "",
        f"\t\t{ids['app_product']} /* Zyra.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = Zyra.app; sourceTree = BUILT_PRODUCTS_DIR; }};",
        f"\t\t{ids['test_product']} /* ZyraTests.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = ZyraTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};",
    ]

    for f, ref in file_refs.items():
        rel = f.relative_to(ZYRA)
        lines.append(
            f"\t\t{ref} /* {f.name} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; name = {f.name}; path = {rel}; sourceTree = \"<group>\"; }};"
        )
    for f, ref in test_refs.items():
        lines.append(
            f"\t\t{ref} /* {f.name} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {f.name}; sourceTree = \"<group>\"; }};"
        )
    for name, ftype in res_items:
        ref = res_refs[name]
        lines.append(
            f"\t\t{ref} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = {ftype}; path = {name}; sourceTree = \"<group>\"; }};"
        )

    for bf, ref, _ in build_files:
        lines.append(f"\t\t{bf} /* {ref} in Sources */ = {{isa = PBXBuildFile; fileRef = {ref}; }};")
    for bf, ref in test_bfs:
        lines.append(f"\t\t{bf} /* in Sources */ = {{isa = PBXBuildFile; fileRef = {ref}; }};")
    for bf, ref, name in res_bfs:
        lines.append(f"\t\t{bf} /* {name} in Resources */ = {{isa = PBXBuildFile; fileRef = {ref}; }};")

    # Groups
    lines += [
        f"\t\t{ids['products']} = {{isa = PBXGroup; children = ({ids['app_product']}, {ids['test_product']}); name = Products; sourceTree = \"<group>\"; }};",
        f"\t\t{ids['res_group']} = {{isa = PBXGroup; children = ({', '.join(res_refs[n] for n,_ in res_items)}); name = Resources; path = Resources; sourceTree = \"<group>\"; }};",
    ]
    zyra_children = [file_refs[f] for f in sorted(file_refs, key=str)] + [ids["res_group"]]
    lines.append(
        f"\t\t{ids['zyra_group']} = {{isa = PBXGroup; children = ({', '.join(zyra_children)}); path = Zyra; sourceTree = \"<group>\"; }};"
    )
    test_children = [test_refs[f] for f in sorted(test_refs, key=str)]
    lines.append(
        f"\t\t{ids['test_group']} = {{isa = PBXGroup; children = ({', '.join(test_children)}); path = ZyraTests; sourceTree = \"<group>\"; }};"
    )
    lines.append(
        f"\t\t{ids['main_group']} = {{isa = PBXGroup; children = ({ids['zyra_group']}, {ids['test_group']}, {ids['products']}); sourceTree = \"<group>\"; }};"
    )

    # Phases
    src_list = ", ".join(bf for bf, _, _ in build_files)
    lines.append(
        f"\t\t{ids['app_sources']} = {{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ({src_list}); runOnlyForDeploymentPostprocessing = 0; }};"
    )
    res_list = ", ".join(bf for bf, _, _ in res_bfs)
    lines.append(
        f"\t\t{ids['app_resources']} = {{isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = ({res_list}); runOnlyForDeploymentPostprocessing = 0; }};"
    )
    tsrc = ", ".join(bf for bf, _ in test_bfs)
    lines.append(
        f"\t\t{ids['test_sources']} = {{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ({tsrc}); runOnlyForDeploymentPostprocessing = 0; }};"
    )
    lines.append(
        f"\t\t{ids['frameworks']} = {{isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};"
    )
    lines.append(
        f"\t\t{ids['test_frameworks']} = {{isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};"
    )

    dep = uid()
    lines += [
        f"\t\t{dep} = {{isa = PBXContainerItemProxy; containerPortal = {ids['project']}; proxyType = 1; remoteGlobalIDString = {ids['app_target']}; remoteInfo = Zyra; }};",
    ]
    tdep = uid()
    lines.append(
        f"\t\t{tdep} = {{isa = PBXTargetDependency; target = {ids['app_target']}; targetProxy = {dep}; }};"
    )

    lines += [
        f"\t\t{ids['app_target']} = {{isa = PBXNativeTarget; buildConfigurationList = {ids['app_config_list']}; buildPhases = ({ids['app_sources']}, {ids['frameworks']}, {ids['app_resources']}); buildRules = (); dependencies = (); name = Zyra; productName = Zyra; productReference = {ids['app_product']}; productType = \"com.apple.product-type.application\"; }};",
        f"\t\t{ids['test_target']} = {{isa = PBXNativeTarget; buildConfigurationList = {ids['test_config_list']}; buildPhases = ({ids['test_sources']}, {ids['test_frameworks']}); buildRules = (); dependencies = ({tdep}); name = ZyraTests; productName = ZyraTests; productReference = {ids['test_product']}; productType = \"com.apple.product-type.bundle.unit-test\"; }};",
    ]

    common = [
        "IPHONEOS_DEPLOYMENT_TARGET = 15.0;",
        "SWIFT_VERSION = 5.0;",
        "TARGETED_DEVICE_FAMILY = 2;",
    ]
    app_settings = common + [
        "SDKROOT = iphoneos;",
        'SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";',
        "PRODUCT_BUNDLE_IDENTIFIER = com.zyra.fight;",
        "GENERATE_INFOPLIST_FILE = YES;",
        'INFOPLIST_KEY_CFBundleDisplayName = "字斗";',
        "INFOPLIST_KEY_UILaunchScreen_Generation = YES;",
        "INFOPLIST_KEY_UIRequiresFullScreen = YES;",
        'INFOPLIST_KEY_UISupportedInterfaceOrientations = "UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight";',
        "ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;",
        "LD_RUNPATH_SEARCH_PATHS = \"$(inherited) @executable_path/Frameworks\";",
        "ENABLE_PREVIEWS = YES;",
    ]
    test_settings = common + [
        "PRODUCT_BUNDLE_IDENTIFIER = com.zyra.fight.tests;",
        "GENERATE_INFOPLIST_FILE = YES;",
        "BUNDLE_LOADER = \"$(TEST_HOST)\";",
        "TEST_HOST = \"$(BUILT_PRODUCTS_DIR)/Zyra.app/Zyra\";",
    ]

    def cfg_block(cid, name, settings, base_id):
        s = "\n".join(f"\t\t\t\t{k}" for k in settings)
        return f"\t\t{cid} /* {name} */ = {{isa = XCBuildConfiguration; buildSettings = {{\n{s}\n\t\t\t}}; name = {name}; }};"

    debug_app_settings = app_settings + ["ENABLE_TESTABILITY = YES;"]
    lines.append(cfg_block(ids["debug_app"], "Debug", debug_app_settings, ids["app_config_list"]))
    lines.append(cfg_block(ids["release_app"], "Release", app_settings, ids["app_config_list"]))
    lines.append(cfg_block(ids["debug_test"], "Debug", test_settings, ids["test_config_list"]))
    lines.append(cfg_block(ids["release_test"], "Release", test_settings, ids["test_config_list"]))
    proj_debug = "ALWAYS_SEARCH_USER_PATHS = NO; CLANG_ENABLE_MODULES = YES; COPY_PHASE_STRIP = NO; DEBUG_INFORMATION_FORMAT = dwarf; ENABLE_TESTABILITY = YES; GCC_DYNAMIC_NO_PIC = NO; GCC_OPTIMIZATION_LEVEL = 0; IPHONEOS_DEPLOYMENT_TARGET = 15.0; ONLY_ACTIVE_ARCH = YES; SDKROOT = iphoneos; SWIFT_OPTIMIZATION_LEVEL = \"-Onone\";"
    proj_release = "ALWAYS_SEARCH_USER_PATHS = NO; CLANG_ENABLE_MODULES = YES; COPY_PHASE_STRIP = NO; DEBUG_INFORMATION_FORMAT = \"dwarf-with-dsym\"; ENABLE_NS_ASSERTIONS = NO; IPHONEOS_DEPLOYMENT_TARGET = 15.0; SDKROOT = iphoneos; SWIFT_COMPILATION_MODE = wholemodule; VALIDATE_PRODUCT = YES;"
    lines.append(f"\t\t{ids['debug_proj']} /* Debug */ = {{isa = XCBuildConfiguration; buildSettings = {{{proj_debug}}}; name = Debug; }};")
    lines.append(f"\t\t{ids['release_proj']} /* Release */ = {{isa = XCBuildConfiguration; buildSettings = {{{proj_release}}}; name = Release; }};")

    lines += [
        f"\t\t{ids['app_config_list']} = {{isa = XCConfigurationList; buildConfigurations = ({ids['debug_app']}, {ids['release_app']}); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; }};",
        f"\t\t{ids['test_config_list']} = {{isa = XCConfigurationList; buildConfigurations = ({ids['debug_test']}, {ids['release_test']}); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; }};",
        f"\t\t{ids['proj_config_list']} = {{isa = XCConfigurationList; buildConfigurations = ({ids['debug_proj']}, {ids['release_proj']}); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; }};",
        f"\t\t{ids['project']} /* Project object */ = {{isa = PBXProject; attributes = {{BuildIndependentTargetsInParallel = 1; LastSwiftUpdateCheck = 1500; LastUpgradeCheck = 1500; TargetAttributes = {{{ids['app_target']} = {{CreatedOnToolsVersion = 15.0;}}; {ids['test_target']} = {{CreatedOnToolsVersion = 15.0; TestTargetID = {ids['app_target']};}};}};}}; buildConfigurationList = {ids['proj_config_list']}; compatibilityVersion = \"Xcode 14.0\"; developmentRegion = en; hasScannedForEncodings = 0; knownRegions = (en, Base); mainGroup = {ids['main_group']}; productRefGroup = {ids['products']}; projectDirPath = \"\"; projectRoot = \"\"; targets = ({ids['app_target']}, {ids['test_target']}); }};",
        "\t};",
        f"\trootObject = {ids['project']} /* Project object */;",
        "}",
    ]

    PROJECT_DIR.mkdir(exist_ok=True)
    (PROJECT_DIR / "project.pbxproj").write_text("\n".join(lines) + "\n")
    print(f"Wrote {PROJECT_DIR / 'project.pbxproj'}")

    scheme_dir = PROJECT_DIR / "xcshareddata" / "xcschemes"
    scheme_dir.mkdir(parents=True, exist_ok=True)
    scheme_tpl = (scheme_dir / "Zyra.xcscheme.template").read_text() if (scheme_dir / "Zyra.xcscheme.template").exists() else ""
    if not scheme_tpl:
        scheme_tpl_path = ROOT / "Zyra.xcodeproj" / "xcshareddata" / "xcschemes" / "Zyra.xcscheme.template"
        if scheme_tpl_path.exists():
            scheme_tpl = scheme_tpl_path.read_text()
    scheme = scheme_tpl.replace("APP_TARGET", ids["app_target"]).replace("TEST_TARGET", ids["test_target"])
    (scheme_dir / "Zyra.xcscheme").write_text(scheme)
    print(f"Wrote scheme with targets {ids['app_target']}, {ids['test_target']}")


def ensure_templates():
    tpl = ZYRA / "Resources" / "CharacterTemplates.json"
    if tpl.exists() and tpl.stat().st_size > 10_000:
        print(f"Using existing {tpl.name} ({tpl.stat().st_size} bytes)")
        return
    # Minimal fallback for build
    fallback = {
        "火": {
            "strokes": [
                {"points": [[0.2, 0.3], [0.8, 0.3]], "expectedDirection": 0},
                {"points": [[0.5, 0.15], [0.5, 0.85]], "expectedDirection": 90},
            ],
            "regions": [[0.1, 0.1, 0.9, 0.9]],
        }
    }
    tpl.parent.mkdir(parents=True, exist_ok=True)
    tpl.write_text(json.dumps(fallback, ensure_ascii=False, indent=2), encoding="utf-8")
    print("Wrote fallback CharacterTemplates.json")


def main():
    subprocess.run(["python3", str(ROOT / "scripts" / "build_character_set.py")], check=True)
    ensure_templates()
    import_pngs()
    app, tests = swift_files()
    write_pbxproj(app, tests)


if __name__ == "__main__":
    main()
