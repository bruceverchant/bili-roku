# 可选真机集成测试

正式 app/ 不包含诊断代码。Diagnostics.brs 和 bootstrap.brs 保存与正式版对应的测试脚本，供人工复现既有设备测试，不自动安装到电视。

```bash
python3 tests/on-device/build.py --mode visualsuite
python3 scripts/deploy.py --host 192.168.0.5 --archive dist/bili-roku-diagnostics.zip
```

`visualsuite` 覆盖播放器、弹幕、输入框和面板；`dmproof` 单独检查真实分段弹幕及过滤；`authsuite` 依赖已登录账户；`suite` 检查浏览、搜索、详情和播放。使用前阅读对应脚本。开发包会自动播放测试样本并临时修改设置，在正常完成时恢复。异常中止后可在设置中检查偏好。

所有注入测试模式均在 request() 中拦截点赞、投币、收藏、三连，记录次数而不发送这些写操作。进度同步仍遵守账号原设置。调试结束后重新安装 dist/bili-roku.zip。不要把测试包当作日常应用使用。

scripts/capture_suite.py、monitor.py 是本次开发的本地证据工具，默认地址为已有开发转发；在别的环境需自行修改地址。密码仅通过 BILI_DEV_PASSWORD 环境变量读取，日志不应包含会话秘密。

## 本轮故障的定向回归

```bash
python3 tests/on-device/settings_regression.py --case settings --host 192.168.0.5
python3 tests/on-device/settings_regression.py --case player --host 192.168.0.5
python3 tests/on-device/settings_regression.py --case social --host 192.168.0.5
```

通过环境变量 BILI_DEV_PASSWORD 提供开发者密码，控制台默认 TV:8085；可用 --console-host / --console-port 指定转发。这些命令会重装临时测试包，结束后需重装正式 ZIP。设置用例不写偏好；播放器用例会临时设置 75% 占比并在正常结束时恢复；social 用例只重放响应夹具和发出只读查询，不发送社交写入。--baseline 可指定上一版源码 ZIP，重放旧版以确认回归能抓到问题。

## 指定视频播放与快进反馈

```bash
python3 tests/on-device/settings_regression.py --case playback --bvid BV1hcno6hEcW --require-format dash --host 192.168.0.5
python3 tests/on-device/settings_regression.py --case player --host 192.168.0.5
```

playback 用例要求真实播放时间推进。player 用例覆盖真实倍速时间、直接滑条和八次快进合并。media-ranges / browser-agent / omit-video-codec / generic-avc 是排障探针，不是日常模式。

## 弹幕调度

```bash
python3 tests/on-device/settings_regression.py --case danmaku --host 192.168.0.5
```

用合成的长短文本隔离测试字体 advance、全程匀速、同轨接续、密度和追尾检查。测试模式只在临时副本注入，并使用唯一运行标记隔离旧控制台回放。配置仅在内存中临时调整，正常结束时恢复。
