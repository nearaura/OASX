"""构建 Windows release 并打印产物目录。

CI 走 `.github/workflows/release-windows.yml`，这个脚本只是本地快捷方式；
build 失败必须以非 0 退出，否则调用方会把失败当成功。
"""

import os
import re
import subprocess
import sys

APP_ROOT = os.path.join(os.path.dirname(__file__), '../')


def release_dir(stdout: str):
    """从 `flutter build windows` 的输出里取产物目录；找不到返回 None。"""
    match = re.search(r"build\\[^\s]*?Release", stdout)
    return match.group(0) if match else None


def main() -> int:
    os.chdir(APP_ROOT)
    result = subprocess.run(
        'flutter build windows', shell=True, capture_output=True, text=True
    )
    print(result.stdout)
    if result.returncode != 0:
        print(f"release_windows: build 失败，退出码 {result.returncode}")
        return 1
    print(release_dir(result.stdout) or "No match found.")
    return 0


if __name__ == '__main__':
    sys.exit(main())
