#!/usr/bin/env python3
# /// script
# dependencies = ["opencc-python-reimplemented==0.1.7"]
# ///
"""Rebuild Japanese/Korean Pinyin lookup tables from upstream dictionary data."""
import argparse
from pathlib import Path
import subprocess

from opencc import OpenCC


def rows(path):
    data = path.split("...", 1)[1]
    for line in data.splitlines():
        if line and not line.startswith("#") and "\t" in line:
            yield line.split("\t")


def download(url):
    return subprocess.check_output(["curl", "-fLsS", "--retry", "3", "--max-time", "60", url]).decode("utf-8-sig")


def render(name, data, sort="by_weight"):
    header = ["# Rime dictionary", "# encoding: utf-8"]
    if name == "kagiroi_pinyin":
        header.append("# 拼音反查：仅保留同时存在于 Mozc 中的日文词")
    elif name == "kagiroi_readings":
        header.append("# Mozc 日文词条与假名读音，用于拼音反查注释")
    else:
        header += ["#", "# 拼音 -> 韩文汉字，用于文鏡方案的拼音反查",
                   "# 由 pinyin_simp 经 OpenCC s2t 转换，并只保留 mungyeong.hanja 中存在的汉字/词", "#"]
    header += ["---", f"name: {name}", 'version: "20261206"', f"sort: {sort}",
               "use_preset_vocabulary: false", "...", "", ""]
    return "\n".join(header) + "\n".join("\t".join(map(str, row)) for row in data) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apply", action="store_true", help="overwrite generated dictionaries")
    args = parser.parse_args()
    rime = Path(__file__).resolve().parent.parent
    s2t = OpenCC("s2t")
    jp_map = {}
    variants = download("https://raw.githubusercontent.com/BYVoid/OpenCC/ver.1.1.9/data/dictionary/JPVariants.txt")
    for line in variants.splitlines():
        if "\t" in line:
            source, target = line.split("\t", 1)
            jp_map[source] = target.split()[0]
    # The lookup predates these two OpenCC mappings; retain its original forms.
    jp_map.pop("冰", None)
    jp_map.pop("礪", None)

    mozc = {}
    for text, reading, *_ in rows((rime / "kagiroi.mozc.dict.yaml").read_text(encoding="utf-8-sig")):
        text = text.split("|", 1)[0]
        mozc.setdefault(text, set()).add(reading)
    hanja = {row[0] for row in rows((rime / "mungyeong.hanja.dict.yaml").read_text(encoding="utf-8-sig"))}
    pinyin = download("https://raw.githubusercontent.com/rime/rime-pinyin-simp/0c6861ef7420ee780270ca6d993d18d4101049d0/pinyin_simp.dict.yaml")
    jp, kr = {}, {}
    for text, code, weight, *_ in rows(pinyin):
        trad = s2t.convert(text)
        weight = int(weight)
        if trad in hanja:
            key = (trad, code)
            kr[key] = max(weight, kr.get(key, -1))
        japanese = "".join(jp_map.get(char, char) for char in trad)
        if japanese in mozc:
            key = (japanese, code)
            jp[key] = max(weight, jp.get(key, -1))

    # Compatibility with the original lookup generated on 2026-12-06. Its
    # Japanese converter kept these traditional forms instead of JPVariants.
    legacy = {"連繋": "連繫", "活溌": "活潑", "火焔": "火焰", "焔": "焰",
              "竃": "竈", "繋": "繫"}
    for (text, code), weight in list(jp.items()):
        if text in legacy:
            jp[(legacy[text], code)] = jp.pop((text, code))
    jp.pop(("病竃", "bing zao"), None)
    # Original generator preferred these source forms when multiple Chinese
    # entries collapsed onto one Japanese spelling.
    jp[("薫", "xun")] = 570
    jp[("燻", "xun")] = 1
    jp[("鯰", "nian")] = 1
    jp[("擡頭", "tai tou")] = 1553

    lookup = {"kagiroi_pinyin": render("kagiroi_pinyin",
                                       ((t, c, w) for (t, c), w in sorted(jp.items(), key=lambda x: (-x[1], x[0][0], x[0][1])))),
              "mungyeong_pinyin": render("mungyeong_pinyin",
                                        ((t, c, w) for (t, c), w in sorted(kr.items(), key=lambda x: (-x[1], x[0][0]))))}
    readings = sorted({(text, reading) for text in {t for t, _ in jp} for reading in mozc[text]})
    lookup["kagiroi_readings"] = render("kagiroi_readings", readings, "original")
    mismatch = False
    for name, content in lookup.items():
        target = rime / f"{name}.dict.yaml"
        if args.apply:
            target.write_text(content, encoding="utf-8")
            print("Generated", target)
        else:
            same = target.exists() and target.read_text(encoding="utf-8") == content
            mismatch |= not same
            print(name, "matches" if same else "differs")
    if mismatch:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
