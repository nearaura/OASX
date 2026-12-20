import ruamel.yaml
import argparse
import re
import pathlib

# pip install ruamel.yaml 

def split_version(version: str) -> tuple[str, int]:
    """拆 `1.0.0+3` 成版本号和构建号；缺构建号时抛 ValueError。"""
    match = re.match(r'(.+?)\+(.+)', version)
    if match is None:
        raise ValueError(f"Invalid version format: {version}")
    return match.group(1), int(match.group(2))


def sync_version(new_version: str = None, pubspec_path: pathlib.Path = None):
    """
    输入不带 v 三个数字的版本号，例如 1.0.0
    """

    file_name = pubspec_path or (
        pathlib.Path(__file__).resolve().parents[1] / 'pubspec.yaml'
    )
    with open(file_name, 'r', encoding='utf-8') as file:
        yaml = ruamel.yaml.YAML()
        yaml.preserve_quotes = True
        pubspec = yaml.load(file)
        current_version, current_build_number = split_version(pubspec['version'])
        
        # 
        if new_version is not None:
            write_version: str = f"{new_version}+{current_build_number + 1}"
            msix_version: str = f'{new_version}.0'
        else:
            write_version: str = f'{current_version}+{current_build_number + 1}'
            msix_version: str = f'{current_version}.0'

        # 写入到 msix 的版本号
        pubspec['msix_config']['msix_version'] = msix_version
        pubspec['version'] = write_version

    with open(file_name, 'w', encoding='utf-8') as file:
        yaml.dump(pubspec, file)



if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--newversion",
        type=str,
        default=None,
        help="New version to sync. Default to version in CHANGELOG.md",
    )
    args, _ = parser.parse_known_args()
    sync_version(args.newversion)
