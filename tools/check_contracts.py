#!/usr/bin/env python3
"""Run repository-wide contracts with the production host, without editing sources."""
import argparse
import difflib
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

PUBLISH_PROPERTY = "fn publish_property(ctx, prop, value) {\n"
# il.md V-3, added to a temporary il_common only: any frame a model test feeds fails on a value
# the current descriptor does not offer. Production keeps publishing without this check.
SELECT_VALUE_CHECK = """    let __descriptor = ctx.state_get("__il_descriptor");
    if __descriptor != () && __descriptor.props != () {
        let __def = __descriptor.props[prop];
        if __def != () && __def.type == "select" && __def.options != () && !__def.options.contains(value) {
            throw "il.md V-3: " + prop + " = '" + value + "' is not in options";
        }
    }
"""


def copy_checkout(root, target):
    # Preserve runtime root overrides, just as the production loader does.
    for directory in ("drivers", "modules", "tests"):
        shutil.copytree(root / directory, target / directory)
    for source in root.glob("*.rhai"):
        shutil.copy2(source, target / source.name)


def run_select_values(root, runner):
    """Run the model tests themselves, with published select values checked against options."""
    with tempfile.TemporaryDirectory(prefix="rusthinq-select-values-") as temporary:
        target = Path(temporary)
        copy_checkout(root, target)
        override = target / "il_common.rhai"
        module = override if override.exists() else target / "modules/il_common.rhai"
        text = module.read_text()
        if PUBLISH_PROPERTY not in text:
            raise SystemExit("il_common.publish_property changed; update SELECT_VALUE_CHECK")
        module.write_text(text.replace(PUBLISH_PROPERTY, PUBLISH_PROPERTY + SELECT_VALUE_CHECK, 1))
        return subprocess.run([str(runner), str(target)], check=False).returncode


# docs/writing-a-driver.md "Naming": select/event values are snake_case, and one concept has one
# spelling per kind and property. tests/naming_baseline.json lists what predates the rule; new
# entries fail, and baseline entries that no longer occur must be removed.
SNAKE_CASE = re.compile(r"[a-z0-9_]+")
DUMP_TAG = "DESCRIPTOR_DUMP "


def dump_descriptors(root, runner, declarations):
    """Return {model: descriptor} as each driver publishes it on start."""
    with tempfile.TemporaryDirectory(prefix="rusthinq-naming-") as temporary:
        target = Path(temporary)
        copy_checkout(root, target)
        for model, declaration in declarations.items():
            constructor = "device_t1" if declaration["transport"] == "thinq1" else "device"
            (target / "tests" / f"{model}.test.rhai").write_text(
                f"fn test_descriptor_dump() {{ let d = {constructor}(); d.start(); "
                f'throw "{DUMP_TAG}" + d.published("rusthinq/test-device/descriptor"); }}\n')
        output = subprocess.run([str(runner), str(target)], check=False, capture_output=True, text=True).stdout
    decoder = json.JSONDecoder()
    descriptors = {}
    for line in output.splitlines():
        start = line.find(DUMP_TAG)
        if start >= 0:
            document, _ = decoder.raw_decode(line[start + len(DUMP_TAG):])
            descriptors[document["model"]] = document
    return descriptors


def device_group(descriptor):
    # Dishwashers share kind "washer" with washing machines, but not their courses.
    if "dishwasher" in (descriptor.get("class"), descriptor.get("kind")):
        return "dishwasher"
    return descriptor.get("kind") or "unknown"


def stem(word):
    for suffix in ("ing", "ed", "es", "s"):
        if len(word) > len(suffix) + 2 and word.endswith(suffix):
            return word[: -len(suffix)]
    return word


def near_spelling(a, b):
    """Whether two values look like one concept spelled two ways."""
    if re.findall(r"\d+", a) != re.findall(r"\d+", b):
        return False
    if a.replace("_", "") == b.replace("_", ""):
        return True
    stems_a, stems_b = [stem(w) for w in a.split("_")], [stem(w) for w in b.split("_")]
    if sorted(stems_a) == sorted(stems_b):
        return True
    return difflib.SequenceMatcher(None, a, b).ratio() >= 0.85


def run_naming(root, runner, declarations):
    descriptors = dump_descriptors(root, runner, declarations)
    baseline = json.loads((root / "tests/naming_baseline.json").read_text())
    errors = [f"{model}: no descriptor published on start" for model in declarations
              if declarations[model]["contract"] == "il" and model not in descriptors]
    unsnaked, owners = set(), {}
    for model, descriptor in descriptors.items():
        group = device_group(descriptor)
        for prop, definition in (descriptor.get("props") or {}).items():
            if definition.get("type") not in ("select", "event"):
                continue
            for value in definition.get("options") or []:
                if not SNAKE_CASE.fullmatch(str(value)):
                    unsnaked.add((f"{model}/{prop}", str(value)))
                else:
                    owners.setdefault((group, prop), {}).setdefault(value, set()).add(model)
    allowed = {(entry, value) for entry, values in baseline["non_snake_case"].items() for value in values}
    errors += [f"{entry}: option '{value}' is not snake_case" for entry, value in sorted(unsnaked - allowed)]
    errors += [f"naming_baseline non_snake_case {entry} '{value}' no longer occurs; remove it"
               for entry, value in sorted(allowed - unsnaked)]
    pairs = set()
    for (group, prop), values in owners.items():
        ordered = sorted(values)
        for index, a in enumerate(ordered):
            for b in ordered[index + 1:]:
                # Both offered by one device: two distinct options by construction.
                if not values[a] & values[b] and near_spelling(a, b):
                    pairs.add((group, prop, a, b))
    known = {(e["group"], e["prop"], *sorted(e["values"])) for e in baseline["near_spellings"]}
    for group, prop, a, b in sorted(pairs - known):
        errors.append(f"{group}/{prop}: '{a}' ({', '.join(sorted(owners[(group, prop)][a]))}) and "
                      f"'{b}' ({', '.join(sorted(owners[(group, prop)][b]))}) look like one value spelled two ways")
    for group, prop, a, b in sorted(known - pairs):
        errors.append(f"naming_baseline near_spellings {group}/{prop} {a}/{b} no longer occurs; remove it")
    for error in errors:
        print(f"NAMING {error}")
    print(f"naming: {len(descriptors)} descriptors; {len(errors)} failures")
    return 1 if errors else 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("runner", type=Path, help="rusthinq-script-test executable")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    runner = args.runner.resolve()
    declarations = json.loads((root / "tests/contracts.json").read_text())
    models = {p.stem for p in (root / "drivers").glob("*.rhai")}
    if models != set(declarations):
        raise SystemExit(f"Contract declarations mismatch: missing={models - set(declarations)}, stale={set(declarations) - models}")
    with tempfile.TemporaryDirectory(prefix="rusthinq-contracts-") as temporary:
        target = Path(temporary)
        copy_checkout(root, target)
        for model, declaration in declarations.items():
            contract = declaration["contract"]
            transport = declaration["transport"]
            if contract not in ("il", "raw") or transport not in ("thinq1", "thinq2"):
                raise SystemExit(f"Invalid contract declaration for {model}")
            constructor = "device_t1" if transport == "thinq1" else "device"
            text = 'import "contract_test" as contract;\n'
            text += f"fn test_common_lifecycle() {{ contract::lifecycle({constructor}()); }}\n"
            if contract == "il":
                text += f"fn test_il_contract() {{ contract::il_contract({constructor}()); }}\n"
            (target / "tests" / f"{model}.test.rhai").write_text(text)
        contracts = subprocess.run([str(runner), str(target)], check=False).returncode
    # Run all, so one failure does not hide another.
    select_values = run_select_values(root, runner)
    naming = run_naming(root, runner, declarations)
    return contracts or select_values or naming


if __name__ == "__main__":
    sys.exit(main())
