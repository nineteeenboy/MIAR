"""Publish real pytest counts in the GitHub Actions job summary."""
import os
import sys
from pathlib import Path
from xml.etree import ElementTree


def summarize(path):
    path = Path(path)
    if not path.is_file():
        return f'JUnit report `{path.name}` was not produced; see the build/test log.\n'
    root = ElementTree.parse(path).getroot()
    cases = list(root.iter('testcase'))
    failed = sum(case.find('failure') is not None for case in cases)
    errors = sum(case.find('error') is not None for case in cases)
    skipped = sum(case.find('skipped') is not None for case in cases)
    passed = len(cases) - failed - errors - skipped
    return (
        f'### {path.stem}\n\n'
        '| Tests | Passed | Failures | Errors | Skipped |\n'
        '|---:|---:|---:|---:|---:|\n'
        f'| {len(cases)} | {passed} | {failed} | {errors} | {skipped} |\n'
    )


if __name__ == '__main__':
    result = summarize(sys.argv[1])
    print(result)
    if summary := os.getenv('GITHUB_STEP_SUMMARY'):
        with open(summary, 'a', encoding='utf-8') as output:
            output.write(result)
