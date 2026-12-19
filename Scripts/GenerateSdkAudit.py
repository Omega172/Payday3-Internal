"""Writes the SDK audit table (member names and offsets of the Dumper-7 SDK) that gets embedded into the DLL.

Usage: python -I GenerateSdkAudit.py <CppSDK folder> <output table>
This is the port of the on_config step the xmake build used to run.
"""
import re
import sys
from pathlib import Path

KIND = re.compile(r"^// ([A-Za-z]+) (.*?)\s*$")
MEMBER = re.compile(r"^\s+([^/]*?);\s*// 0x([0-9a-fA-F]+)\(0x[0-9a-fA-F]+\)")
BRACKETS = re.compile(r"\[[^\[\]]*\]")
BITFIELD = re.compile(r":\s*\d+\s*$")
NAME = re.compile(r"([A-Za-z0-9_]+)\s*$")


def strip_brackets(text):
    previous = None
    while previous != text:
        previous = text
        text = BRACKETS.sub("", text)
    return text


def main():
    sdk = Path(sys.argv[1]) / "SDK"
    output = Path(sys.argv[2])
    files = sorted(
        file for suffix in ("_classes.hpp", "_structs.hpp", "_parameters.hpp") for file in sdk.glob("*" + suffix)
    )
    lines = []
    for file in files:
        owner = None
        written = False
        for line in re.split(r"[\r\n]+", file.read_text(encoding="utf-8", errors="replace")):
            if not line:
                continue
            kind = KIND.match(line)
            if line.startswith("};"):
                owner = None
            elif kind:
                written = False
                if kind.group(1) == "Function":
                    owner = "F " + kind.group(2)
                elif kind.group(1) == "ScriptStruct":
                    owner = "S " + kind.group(2)
                elif kind.group(1).endswith("Class"):
                    owner = "C " + kind.group(2)
                else:
                    owner = None
            elif owner:
                member = MEMBER.match(line)
                if member and "NOT AUTO-GENERATED" not in line:
                    left = BITFIELD.sub("", strip_brackets(member.group(1)))
                    name = NAME.search(left)
                    if name and not name.group(1).startswith(("Pad_", "BitPad_")):
                        if not written:
                            lines.append(owner)
                            written = True
                        lines.append(name.group(1) + " " + member.group(2))
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"SDK audit table: {len(lines)} lines from {len(files)} headers")


main()
