"""Score exported action-readability responses against the organizer's key."""

import argparse
from collections import Counter
import json
import math
from pathlib import Path
import re


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def number_between(value, lower, upper):
    return type(value) in (int, float) and lower <= value <= upper


def validate(response, key, clips, choices):
    if response.get("schema") != 1 or response.get("bundle") != key["id"]:
        raise ValueError("答卷版本与答案不匹配")
    session = response.get("session")
    if not isinstance(session, str) or re.fullmatch(r"[0-9a-f]{24}", session) is None:
        raise ValueError("答卷编号无效")
    order, answers = response.get("order"), response.get("answers")
    if (not isinstance(order, list) or len(order) != len(clips)
            or not all(isinstance(clip_id, str) for clip_id in order) or set(order) != clips.keys()
            or not isinstance(answers, dict) or answers.keys() != clips.keys()):
        raise ValueError("答卷缺题或包含未识别的片段")
    for clip_id, answer in answers.items():
        display = answer["display"]
        if not isinstance(display, list) or len(display) != 2 or any(type(size) is not int or size < 1 for size in display):
            raise ValueError(f"{clip_id} 的画面尺寸无效")
        if answer["status"] == "unsure":
            continue
        if answer["status"] != "answer":
            raise ValueError(f"{clip_id} 的作答状态无效")
        clip = clips[clip_id]
        if clip["kind"] == "form":
            if not isinstance(answer["value"], str) or answer["value"] not in choices:
                raise ValueError(f"{clip_id} 的档位选项无效")
        else:
            if not number_between(answer["seconds"], 0, clip["frames"] / key["fps"] + 0.001):
                raise ValueError(f"{clip_id} 的时间超出片段")
            if clip["kind"] == "point" and any(not number_between(answer[axis], 0, 1) for axis in ("x", "y")):
                raise ValueError(f"{clip_id} 的点击位置超出画面")
    return session


def score_answer(answer, clip, key, choices):
    if answer["status"] == "unsure":
        return False, "看不准", ""
    expected = clip["answer"]
    if clip["kind"] == "form":
        actual = choices[answer["value"]]
        if answer["value"] == expected["value"]:
            return True, "", actual
        return False, f"误选 {actual}", f"正确选项 {choices[expected['value']]}"
    if clip["kind"] == "time":
        difference = answer["seconds"] - expected["frame"] / key["fps"]
        detail = f"时间误差 {difference:+.2f} 秒"
        if abs(difference) <= key["time_slack_seconds"] + 1e-9:
            return True, "", detail
        return False, "过早" if difference < 0 else "过晚", detail

    frame = min(math.floor(answer["seconds"] * key["fps"] + 0.001), clip["frames"] - 1)
    x, y = answer["x"] * key["width"], answer["y"] * key["height"]
    center_x, center_y = expected["track"][frame]
    distance = math.hypot(x - center_x, y - center_y)
    detail = f"位置误差 {distance:.1f} 像素（偏移 {x - center_x:+.1f}, {y - center_y:+.1f}）"
    if distance <= key["point_radius_px"]:
        return True, "", detail
    return False, "点击偏离目标", detail


def report(key, clips, choices, responses):
    correct = Counter()
    misses = Counter()
    reduced = 0
    for name, response in responses:
        print(f"\n{name}")
        for clip_id in response["order"]:
            answer = response["answers"][clip_id]
            hit, error, detail = score_answer(answer, clips[clip_id], key, choices)
            if hit:
                correct[clip_id] += 1
            else:
                misses[(clip_id, error)] += 1
            width, height = answer["display"]
            at_native_size = width >= key["width"] - 1 and height >= key["height"] - 1
            reduced += not at_native_size
            fields = [clips[clip_id]["task"], "命中" if hit else error, detail]
            if not at_native_size:
                fields.append(f"作答画面 {width}×{height}")
            print("  " + " · ".join(field for field in fields if field))

    print(f"\n共计 {len(responses)} 份答卷")
    for clip_id, clip in clips.items():
        print(f"  {clip['task']} {correct[clip_id]}/{len(responses)}")
    repeated = [(pair, count) for pair, count in misses.most_common() if count > 1]
    for (clip_id, error), count in repeated:
        print(f"  重复记录 · {clips[clip_id]['task']} · {error} · {count} 次")
    if reduced:
        print(f"  有 {reduced} 道题在缩小画面下作答")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("key", type=Path)
    parser.add_argument("responses", type=Path, nargs="+")
    args = parser.parse_args()
    try:
        key = read_json(args.key)
        clips = {clip["id"]: clip for clip in key["clips"]}
        choices = {choice["value"]: choice["label"] for choice in key["choices"]}
    except (OSError, ValueError, TypeError, KeyError) as error:
        parser.error(f"{args.key.name} · {error}")

    checked = []
    seen = set()
    for path in args.responses:
        try:
            response = read_json(path)
            if not isinstance(response, dict):
                raise ValueError("答卷格式无效")
            session = validate(response, key, clips, choices)
            if session in seen:
                raise ValueError("这个答卷编号已出现")
        except (OSError, ValueError, TypeError, KeyError) as error:
            parser.error(f"{path.name} · {error}")
        seen.add(session)
        checked.append((path.name, response))
    report(key, clips, choices, checked)


if __name__ == "__main__":
    main()
