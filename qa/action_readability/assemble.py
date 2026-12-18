"""Turn a native action-readability capture into separate tester and organizer files."""

import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess
from zipfile import ZIP_STORED, ZipFile


SOURCE = Path(__file__).resolve().parent
DIMENSIONS = (1280, 720, 60)
CHOICES = [
    {"value": "base", "label": "常态"},
    {"value": "second", "label": "二档"},
    {"value": "third", "label": "三档"},
    {"value": "boundman", "label": "四档 · 弹跳人"},
    {"value": "snakeman", "label": "四档 · 蛇人"},
    {"value": "fifth", "label": "五档"},
]
FORM_PROMPT = "这段战斗中，路飞用了哪个档位？"
PROMPTS = {
    "clip-01": FORM_PROMPT,
    "clip-02": "请标出这一招砸下的落点。",
    "clip-03": FORM_PROMPT,
    "clip-04": "请标出路飞结束白发形态、恢复原档的时刻。",
    "clip-05": FORM_PROMPT,
    "clip-06": "请标出追击命中的第二个敌人。",
    "clip-07": FORM_PROMPT,
}
TASKS = {
    "clip-01": "四档弹跳人辨识",
    "clip-02": "战斧落点",
    "clip-03": "二档辨识",
    "clip-04": "五档退出时刻",
    "clip-05": "四档蛇人辨识",
    "clip-06": "蛇人第二目标",
    "clip-07": "三档辨识",
}
TESTER_README = """# 路飞动作辨识试玩

完整解压 ZIP，然后用 Edge 或 Chrome 打开 `index.html`。页面可以离线运行，试玩无需安装游戏。

- 将浏览器窗口最大化，使用页面标注的「原尺寸」观看。每段均为静音、正常速度。
- 按自己的观察作答。可以重播、暂停或逐帧调整，也可以选择「看不准」。
- 完成七段后点「导出答卷」，将答题 JSON 交给组织试玩的人。
"""


def write_json(path, value):
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def run_ffmpeg(ffmpeg, *args):
    result = subprocess.run([ffmpeg, "-hide_banner", *args], capture_output=True, text=True,
                            encoding="utf-8", errors="replace")
    if result.returncode:
        raise RuntimeError(result.stderr)
    return result.stdout, result.stderr


def verify_video(ffmpeg, video, frames):
    progress, streams = run_ffmpeg(ffmpeg, "-nostats", "-progress", "pipe:1", "-i", str(video), "-f", "null", "-")
    video_streams = re.findall(r"^\s*Stream #0:.*?Video: .*", streams, flags=re.MULTILINE)
    if not video_streams or any(
        (line.count("1280x720") != 1 or "60 fps" not in line) for line in video_streams
    ):
        raise ValueError(f"Unexpected video format in {video.name}")
    if re.search(r"^\s*Stream #0:.*?(?:Audio|Subtitle|Data):", streams, flags=re.MULTILINE):
        raise ValueError(f"Unexpected extra stream in {video.name}")
    decoded = re.findall(r"^frame=(\d+)$", progress, flags=re.MULTILINE)
    if not decoded or int(decoded[-1]) != frames or "progress=end" not in progress:
        raise ValueError(f"Unexpected decoded frame count in {video.name}")


def compile_test(capture_dir, release, output, ffmpeg):
    record = json.loads((capture_dir / "capture.json").read_text(encoding="utf-8"))
    width, height, fps = (record[key] for key in ("width", "height", "fps"))
    if (width, height, fps) != DIMENSIONS:
        raise ValueError("Expected native 1280x720 at 60 fps")
    if sorted(clip["id"] for clip in record["clips"]) != sorted(PROMPTS):
        raise ValueError("Capture is missing a clip or has duplicate clip IDs")

    participant = output / "participant"
    media = participant / "media"
    organizer = output / "organizer"
    media.mkdir(parents=True, exist_ok=True)
    organizer.mkdir(parents=True, exist_ok=True)

    release_sha = hashlib.sha256(release.read_bytes()).hexdigest()
    clip_digest = hashlib.sha256(bytes.fromhex(release_sha))
    clips = []
    clips_for_scoring = []
    verified = []
    for clip in sorted(record["clips"], key=lambda entry: entry["id"]):
        clip_id, frames = clip["id"], clip["frames"]
        expected = [f"{clip_id}_{index:04}.png" for index in range(frames)]
        found = sorted(frame.name for frame in capture_dir.glob(f"{clip_id}_*.png"))
        if found != expected or abs(clip["elapsed"] - frames / fps) > 0.08:
            raise ValueError(f"Incomplete frames or inconsistent speed for {clip_id}")
        video = media / f"{clip_id}.mp4"
        run_ffmpeg(
            ffmpeg, "-y", "-loglevel", "error", "-framerate", str(fps), "-start_number", "0",
            "-i", str(capture_dir / f"{clip_id}_%04d.png"), "-map", "0:v:0", "-frames:v", str(frames),
            "-an", "-sn", "-map_metadata", "-1", "-map_chapters", "-1", "-c:v", "libx264",
            "-preset", "fast", "-crf", "16", "-threads", "4", "-pix_fmt", "yuv420p",
            "-movflags", "+faststart", str(video),
        )
        verify_video(ffmpeg, video, frames)
        clip_digest.update(hashlib.sha256(video.read_bytes()).digest())
        clips.append({"id": clip_id, "kind": clip["kind"], "prompt": PROMPTS[clip_id],
                      "file": f"media/{video.name}"})
        clips_for_scoring.append({**clip, "task": TASKS[clip_id]})
        verified.append(f"{video.name}  {width}x{height}  {fps} fps  {frames} frames  {frames / fps:.3f} s  silent")
        print(verified[-1], flush=True)

    participant_data = {"id": f"strawhat-luffy-1.8.1-motion-{clip_digest.hexdigest()[:12]}",
                        "width": width, "height": height, "fps": fps, "choices": CHOICES, "clips": clips}
    (participant / "clips.js").write_text("window.actionTest = " + json.dumps(
        participant_data, ensure_ascii=False, indent=2) + ";\n", encoding="utf-8")
    (participant / "README.md").write_text(TESTER_README, encoding="utf-8")
    for name in ("index.html", "player.css", "player.js"):
        shutil.copyfile(SOURCE / "player" / name, participant / name)

    write_json(organizer / "answer-key.json",
               {**{key: participant_data[key] for key in ("id", "width", "height", "fps", "choices")},
                "release_sha256": release_sha, "point_radius_px": 24, "time_slack_seconds": 0.5,
                "clips": clips_for_scoring})
    shutil.copyfile(SOURCE / "score.py", organizer / "score.py")
    shutil.copyfile(SOURCE / "README.md", organizer / "README.md")
    (output / "video-verification.txt").write_text(
        f"{release.name} SHA-256 {release_sha}\n" + "\n".join(verified) + "\n", encoding="utf-8")

    # Only the explicit tester files go into the archive.
    zip_path = output / "StrawHat-Luffy-1.8.1-action-blind-test.zip"
    tester_files = [participant / name for name in ("index.html", "player.css", "player.js", "clips.js", "README.md")]
    tester_files.extend(participant / clip["file"] for clip in clips)
    with ZipFile(zip_path, "w", compression=ZIP_STORED) as archive:
        for path in tester_files:
            archive.write(path, path.relative_to(participant).as_posix())
    print(zip_path)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("capture_dir", type=Path, help="Native data folder with frames and capture.json")
    parser.add_argument("release", type=Path, help="ZIP loaded by the native runner")
    parser.add_argument("output", type=Path)
    parser.add_argument("--ffmpeg", help="FFmpeg executable. Defaults to imageio-ffmpeg's executable.")
    args = parser.parse_args()
    ffmpeg = args.ffmpeg
    if ffmpeg is None:
        from imageio_ffmpeg import get_ffmpeg_exe
        ffmpeg = get_ffmpeg_exe()
    compile_test(args.capture_dir.resolve(), args.release.resolve(), args.output.resolve(), ffmpeg)


if __name__ == "__main__":
    main()
