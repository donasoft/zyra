#!/usr/bin/env python3
"""Add Audio resources + AudioManager.swift to Zyra.xcodeproj."""
from __future__ import annotations

import pathlib
import uuid

ROOT = pathlib.Path(__file__).resolve().parents[1]
PBX = ROOT / "Zyra.xcodeproj" / "project.pbxproj"
AUDIO = ROOT / "Zyra" / "Resources" / "Audio"


def uid() -> str:
    return uuid.uuid4().hex[:24].upper()


def main() -> None:
    pbx = PBX.read_text()
    if "bgm_battle.mp3 in Resources" in pbx:
        print("Audio already in project")
        return

    build_files: list[str] = []
    file_refs: list[str] = []
    group_children: list[str] = []
    resource_entries: list[str] = []

    for f in sorted(AUDIO.iterdir()):
        if f.suffix not in {".mp3", ".m4a", ".txt"}:
            continue
        ref, bf = uid(), uid()
        name = f.name
        ext_type = {
            ".mp3": "audio.mp3",
            ".m4a": "file",
            ".txt": "text",
        }[f.suffix]
        build_files.append(
            f"\t\t{bf} /* {name} in Resources */ = {{isa = PBXBuildFile; fileRef = {ref} /* {name} */; }};"
        )
        file_refs.append(
            f"\t\t{ref} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = {ext_type}; path = {name}; sourceTree = \"<group>\"; }};"
        )
        group_children.append(f"\t\t\t\t{ref} /* {name} */,")
        resource_entries.append(f"\t\t\t\t{bf} /* {name} in Resources */,")

    am_ref, am_bf = uid(), uid()
    build_files.append(
        f"\t\t{am_bf} /* AudioManager.swift in Sources */ = {{isa = PBXBuildFile; fileRef = {am_ref} /* AudioManager.swift */; }};"
    )
    file_refs.append(
        f"\t\t{am_ref} /* AudioManager.swift */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; name = AudioManager.swift; path = Core/Utils/AudioManager.swift; sourceTree = \"<group>\"; }};"
    )

    audio_group_id = uid()
    audio_group = f"""\t\t{audio_group_id} /* Audio */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{chr(10).join(group_children)}
\t\t\t);
\t\t\tpath = Audio;
\t\t\tsourceTree = "<group>";
\t\t}};"""

    pbx = pbx.replace("/* End PBXBuildFile section */", "\n".join(build_files) + "\n/* End PBXBuildFile section */")
    pbx = pbx.replace("/* End PBXFileReference section */", "\n".join(file_refs) + "\n/* End PBXFileReference section */")
    pbx = pbx.replace(
        "\t\t127AC2C4D0784CA79E805A01 /* Resources */ = {",
        audio_group + "\n\t\t127AC2C4D0784CA79E805A01 /* Resources */ = {",
    )
    pbx = pbx.replace(
        "\t\t\t\t08260A99EB864B5DB9208F75 /* CharacterTemplates.json */,",
        f"\t\t\t\t{audio_group_id} /* Audio */,\n\t\t\t\t08260A99EB864B5DB9208F75 /* CharacterTemplates.json */,",
    )
    pbx = pbx.replace(
        "\t\t\t\t9651E3CF82B3473B82162C0B /* CharacterTemplates.json in Resources */,",
        "\n".join(resource_entries) + "\n\t\t\t\t9651E3CF82B3473B82162C0B /* CharacterTemplates.json in Resources */,",
    )
    pbx = pbx.replace(
        "\t\t\t\t6D2E9F803B154C7F92485031 /* ZyraTypography.swift */,",
        f"\t\t\t\t6D2E9F803B154C7F92485031 /* ZyraTypography.swift */,\n\t\t\t\t{am_ref} /* AudioManager.swift */,",
    )
    pbx = pbx.replace(
        "\t\t\t\t5C1D8E7F2A904B6E81374920 /* ZyraTypography.swift in Sources */,",
        f"\t\t\t\t5C1D8E7F2A904B6E81374920 /* ZyraTypography.swift in Sources */,\n\t\t\t\t{am_bf} /* AudioManager.swift in Sources */,",
    )

    PBX.write_text(pbx)
    print(f"Added {len(group_children)} audio files + AudioManager.swift")


if __name__ == "__main__":
    main()
