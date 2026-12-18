# 1.8.1 动作辨识验收

独立试玩只需发放 `StrawHat-Luffy-1.8.1-action-blind-test.zip`。组织者另留答案和阅卷脚本。七段均从游戏战斗录制，隐藏战斗界面且移除音轨。四道档位题使用同波次、同一把手枪和相同摆位。战斧与蛇人使用分开的场景。为给测试动作留出观察空间，布置了原版敌人并移开靠近的额外敌人。五档仍由正常命中充满，并在计时结束时切回原档。

## 阅卷

收到 JSON 答卷后，在答案目录运行以下命令。可以传入多个答卷，脚本会提示重复提交。

```powershell
python score.py answer-key.json 试玩者1.json 试玩者2.json
```

档位按选项比对。点位用作答时显示的游戏帧计算，距正确位置 24 像素以内计为命中。五档时间与角色切回原档的首帧相比，容差为前后 0.5 秒。报告逐题列出结果和重复误认，也会提醒作答画面缩小的记录。把重复出现的误认回填到开发计划对应的档位或招式任务。

## 复录

当前工作区已有隔离的原生验收启动器，可用以下命令从同一个正式试玩 ZIP 复录。原生启动器使用游戏内 60 Hz 固定步长，采集原始 1280×720 画面以及游戏实际触发的数据。编码工具也接受 `--ffmpeg` 指定可执行文件。

```powershell
Copy-Item qa/action_readability/capture.gd .build/fist-qa/action_readability_final.gd
$env:STRAWHAT_QA_TIMEOUT = '450'
python .build/fist-qa/release_run.py action_readability_final .build/playtest/StrawHat-Luffy-1.8.1.zip
python qa/action_readability/assemble.py .build/fist-qa/action_readability_final/data/Brotato .build/playtest/StrawHat-Luffy-1.8.1.zip .build/action-readability-1.8.1
```
