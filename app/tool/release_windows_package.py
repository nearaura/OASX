"""打 Windows 发布包：用 changelog 的版本号给 Release 目录压 zip。

版本号和 Release 目录决定包名与入包内容，取错就会发错包，
所以两者各自成函数，由 `tool/tests/test_release_windows_package.py` 守着。
"""

import argparse
import os
import re
import time
import zipfile
from pathlib import Path

APP_ROOT = Path(__file__).resolve().parents[1]
REPO_ROOT = APP_ROOT.parent

RELEASE_CANDIDATES = (
    './build/windows/x64/runner/Release',
    './build/windows/runner/Release',
)


def release_path(explicit: str | None) -> str:
    """`--path` 优先；否则取存在 oasx.exe 的构建目录。"""
    if explicit:
        return explicit
    for candidate in RELEASE_CANDIDATES:
        if os.path.exists(os.path.join(candidate, 'oasx.exe')):
            return candidate
    raise FileNotFoundError("No release path found.")


def normalize_release_path(path: str) -> str:
    """截成 `build/.../Release` 的相对路径，供 os.walk 使用。"""
    match = re.search(r'build.*Release', path)
    return match.group(0).replace('\\', '/') if match else path


def changelog_version(text: str) -> str:
    """取 changelog 里第一个 `vX.Y.Z`；没有就报错，不生成空版本号的包名。"""
    match = re.search(r'v\d+\.\d+\.\d+', text)
    if match is None:
        raise ValueError("docs/changelog.md 里没有 vX.Y.Z 版本号")
    return match.group(0)


def main() -> None:
    os.chdir(APP_ROOT)
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--path",
        type=str,
        help="xxx",
    )
    parser.add_argument(
        "--version",
        type=str,
        help="xxx",
    )
    args, _ = parser.parse_known_args()

    release = release_path(args.path)
    normalized = normalize_release_path(release)
    if normalized == release:
        print("No match found.")
    else:
        print(f"Matched string: {normalized}")

    if args.version:
        release_version = args.version
    else:
        with open(REPO_ROOT / 'docs' / 'changelog.md', 'r', encoding='utf-8') as file:
            release_version = changelog_version(file.read())

    # 压缩
    zip_filename = f'oasx_{release_version}_windows.zip'
    with zipfile.ZipFile(zip_filename, 'w') as zip_file:
        # 遍历文件夹中的文件
        for foldername, subfolders, filenames in os.walk(normalized):
            for filename in filenames:
                # 构建文件的完整路径
                file_path = os.path.join(foldername, filename)

                # 将文件添加到 Zip 文件中
                zip_file.write(file_path, os.path.relpath(file_path, normalized))

    time.sleep(10)


if __name__ == "__main__":
    main()
