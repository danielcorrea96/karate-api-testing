#!/usr/bin/env python3
"""Resume los JUnit XML de Karate en una tabla Markdown (para $GITHUB_STEP_SUMMARY).

Uso: python3 scripts/junit-summary.py build/karate-reports/junit-xml "Título"
"""
import sys
import xml.etree.ElementTree as ET
from pathlib import Path


def main() -> int:
    report_dir = Path(sys.argv[1])
    title = sys.argv[2] if len(sys.argv) > 2 else "Resultados Karate"
    rows, failures = [], []
    totals = {"tests": 0, "failures": 0, "skipped": 0}
    for xml_file in sorted(report_dir.glob("*.xml")):
        root = ET.parse(xml_file).getroot()
        suites = [root] if root.tag == "testsuite" else root.findall("testsuite")
        for suite in suites:
            cases = suite.findall("testcase")
            failed = [c for c in cases if c.find("failure") is not None or c.find("error") is not None]
            skipped = [c for c in cases if c.find("skipped") is not None]
            totals["tests"] += len(cases)
            totals["failures"] += len(failed)
            totals["skipped"] += len(skipped)
            status = "❌" if failed else "✅"
            rows.append(f"| {status} | `{suite.get('name')}` | {len(cases)} | {len(failed)} | {suite.get('time', '-')} |")
            failures += [f"- `{suite.get('name')}`: {c.get('name')}" for c in failed]

    print(f"### {title}\n")
    if not rows:
        print("No se encontraron resultados JUnit.")
        return 0
    passed = totals["tests"] - totals["failures"] - totals["skipped"]
    print(f"**{passed}/{totals['tests']} escenarios en verde** ({totals['failures']} fallidos, {totals['skipped']} omitidos)\n")
    print("| | Feature | Escenarios | Fallidos | Tiempo (s) |")
    print("|---|---|---|---|---|")
    print("\n".join(rows))
    if failures:
        print("\n**Escenarios fallidos**\n")
        print("\n".join(failures))
    print("\nInforme HTML completo en el artefacto del job.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
