#!/usr/bin/env python3
"""Python port of FixSdk.ps1 for hosts without PowerShell.

Usage: FixSdk.py [path to the CppSDK folder]

Patches a freshly dumped Dumper-7 SDK so it compiles:
1. Replaces FOptionalProperty_ placeholder members with correctly sized byte arrays.
2. Adds the missing *_parameters.hpp includes to the *_functions.cpp files.
"""

import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent


def ReadText(pathFile: Path) -> str:
    # utf-8-sig drops a leading BOM, newline handling is left untouched so CRLF files stay CRLF.
    with open(pathFile, "r", encoding="utf-8-sig", newline="") as hFile:
        return hFile.read()


def WriteText(pathFile: Path, strText: str) -> None:
    with open(pathFile, "w", encoding="utf-8-sig", newline="") as hFile:
        hFile.write(strText)


def FixOptionalProperties(pathSdkFolder: Path) -> None:
    reOptional = re.compile(r"^(\s*)FOptionalProperty_(\s+)(\w+);(\s*)// (0x[0-9A-Fa-f]+)\((0x[0-9A-Fa-f]+)\)", re.MULTILINE)

    def Replace(match: re.Match) -> str:
        strDeclaration = "uint8 " + match.group(3) + "[" + match.group(6) + "];"
        iWidth = len("FOptionalProperty_" + match.group(2) + match.group(3) + ";")
        return match.group(1) + strDeclaration.ljust(iWidth) + match.group(4) + "// " + match.group(5) + "(" + match.group(6) + ")"

    iFixed = 0
    for pathFile in sorted(pathSdkFolder.glob("*.hpp")):
        strText = ReadText(pathFile)
        iCount = len(reOptional.findall(strText))
        if iCount == 0:
            continue

        WriteText(pathFile, reOptional.sub(Replace, strText))
        print(f"{pathFile.name}: {iCount} optional member(s) sized")
        iFixed += iCount

    print(f"{iFixed} FOptionalProperty_ placeholder(s) replaced")


def AddMissingParameterIncludes(pathSdkFolder: Path) -> None:
    reStruct = re.compile(r"^struct (\w+)", re.MULTILINE)
    mapOwners: dict[str, str] = {}
    for pathFile in sorted(pathSdkFolder.glob("*_parameters.hpp")):
        for strName in reStruct.findall(ReadText(pathFile)):
            mapOwners.setdefault(strName, pathFile.name)

    reUse = re.compile(r"Params::(\w+)")
    reInclude = re.compile(r'^#include "(\w+_parameters\.hpp)"\r?\n', re.MULTILINE)
    iAdded = 0
    for pathFile in sorted(pathSdkFolder.glob("*_functions.cpp")):
        strText = ReadText(pathFile)

        setIncluded: set[str] = set()
        matchLast = None
        for match in reInclude.finditer(strText):
            setIncluded.add(match.group(1))
            matchLast = match

        if matchLast is None:
            continue

        setMissing = {mapOwners[strName] for strName in reUse.findall(strText) if strName in mapOwners and mapOwners[strName] not in setIncluded}
        if not setMissing:
            continue

        aMissing = sorted(setMissing, key=str.lower)
        strNewLine = "\r\n" if matchLast.group(0).endswith("\r\n") else "\n"
        strLines = "".join(f'#include "{strInclude}"{strNewLine}' for strInclude in aMissing)
        iInsert = matchLast.end()
        WriteText(pathFile, strText[:iInsert] + strLines + strText[iInsert:])
        print(f"{pathFile.name}: added {', '.join(aMissing)}")
        iAdded += len(aMissing)

    print(f"{iAdded} missing parameter include(s) added")


def main() -> int:
    pathSdk = Path(sys.argv[1]) if len(sys.argv) > 1 else REPO / "Source" / "Third-Party" / "Dumper-7" / "CppSDK"
    pathSdkFolder = pathSdk / "SDK"
    if not pathSdkFolder.is_dir():
        print(f"no Dumper-7 SDK folder at {pathSdkFolder}", file=sys.stderr)
        return 1

    FixOptionalProperties(pathSdkFolder)
    AddMissingParameterIncludes(pathSdkFolder)
    return 0


if __name__ == "__main__":
    sys.exit(main())
