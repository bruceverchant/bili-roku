# 真机验证记录

完成日期：2026-10-27 UTC。设备：TCL 32S327，Roku 8000X，Roku OS 15.3.4 build 2303，1080p。开发者安装通过已有 Windows / Tailscale 转发；应用运行自行联网。

| 项目 | 结果与边界 |
| --- | --- |
| 编译及打包 | BrightScript 静态检查通过；151 个中英 key 一致、界面字符字体覆盖、XML 和 ZIP 完整性通过 |
| 正式包启动 | 已重新安装，列表及封面正常；启动控制台无 runtime error，无测试标记 |
| 登录 | 电视二维码实际扫码成功；会话验证并写入电视 Registry；重装后 profile、history、following、recommend 读取通过 |
| 播放 | 真机 MP4、电视内部 loopback MPD / DASH 播放通过，控制台 VODStart 和 position 推进；暂停、快进退验证通过 |
| 弹幕 | 真实 protobuf 分段解码通过；最后一轮 top-fixed-color、bottom-fixed-color、top-filter、keyword-filter、colored-filter、duplicate-filter 全部通过 |
| 弹幕设置 | 右侧中文设置面板实际截图通过；修复 Video 覆盖菜单的图层顺序；正式版菜单层位于弹幕及字幕之上 |
| 输入和弹窗 | 自绘拼音候选、英文键盘、UTF-8 删除、自绘确认框、可选原生英文 KeyboardDialog 均有真机证据 |
| 三连 | 相邻图标与长按只触发一次、不兼发短按验证通过；测试模式抑制社交写请求，不消耗账号硬币 |
| 语言和视觉 | 中英详情、图标控制条、三连、键盘与确认框、三种弹幕颜色／模式通过独立视觉复查，无交付阻塞 |
| 进度预览 | 真机截图显示裁切后的预览缩略图；只解码活动 sprite，默认关闭 |
| 4K | 仅有能力判断与 HEVC 选择分支；本机不支持，未验证 4K 播放 |
| 字幕及跳过片段 | 接口和低开销显示／控制代码已接入；受资源可用性影响，未覆盖所有真实内容和边界 |

原始本地证据位于 evidence/：auth-validation.log、visual-validation.log、release-startup.log、release-startup.jpg 及 current-*.jpg。旧测试中的失败不被当作成功：XML 弹幕压缩不可用已改为 protobuf；固定弹幕碰撞造成的一次夹具失败通过清空测试槽后重测解决；只保留末轮结果作为当前弹幕结论。

Roku 开发者截图不包含硬件视频平面，黑色视频区域不能单独证明播放失败或成功。视频播放依据原生状态与时间推进，截图只用于检查 UI、弹幕和预览。

尚未验证所有 B 站资源／会员状态／网络故障组合；不能把首版验证等同于参考项目全部功能的完整等价验收。

## 0.1.1 故障修订（2026-10-27 UTC）

用户实际点击 Settings 后，旧版出现 `Invalid is used in IF-clause`，位置 showSettings() 的 `m.prefs[key]`。旧 Registry 偏好缺少 nextEpisode 等新增项；现统一补齐和校验全部默认值，保留合法旧偏好及登录。实际设置入口回归在修复前失败，修复后通过；新增异常类型、false 值保留和屏蔽词数组过滤断言。

播放器回归真机通过：idle-bars-hidden、quality-local-panel、speed-local-panel、danmaku-local-panel、coverage-percent-picker、coverage-75-applied、paused-bars-hidden。修复缓冲期间倒计时耗尽后播放栏不再消失的问题。已截取 player-fix-quality/speed/danmaku/coverage.jpg。

三连状态回归使用旧版源码包重放真实 handler：先注入成功响应，再注入旧查询响应，旧版出现 `FAIL stale read overwrote triple success`。修复版通过：对状态查询加版本检查，确认成功的状态不被短暂延迟的只读结果覆盖；完成后恢复真实只读查询。此项是响应夹具测试，不是新的真实投币／收藏请求，也没有据此宣称真实账号三连写入已验收。截图 player-fix-socialfixture.jpg 是明确标记的测试夹具。

正式 app/ 无测试入口和自动操作；设置／播放器／社交回归只在临时测试副本注入。最终交付前重装日常使用包。

## 0.1.3 播放及交互修订（2026-10-27 UTC）

失败样本 BV1hcno6hEcW，CID 43067768990。旧版真机 DASH 报 -5 / No video streams were added for period，MP4 回退曾报 HTTP 567。主视频／备用视频／主音频的范围请求都实测 HTTP 206，不能简单归咎于家中断网。

同一电视、同一 1080p 流，接口返回 avc1.640033；使用完整编码级别声明时失败，使用通用 avc1 声明让原生播放器检查初始化数据后，DASH 持续播放成功。仅删除 codecs 或仅换 User-Agent 没有改善。0.1.0 基线在“必须 DASH”的定向回归下再次失败，修复版通过。此修复没有转码，也不让账号取得未授权画质；真正超出硬件能力的码流仍可能无法播放。

播放器真机回归：播放栏及加载层空闲时隐藏；倍速原生字段存在，2× 模式下实测约 4.003 秒内 position 推进 9 秒（通知有整秒粒度）；弹幕速度按方向键无需 OK 即生效；占比同理；连续八次 10 秒快进合并为一次原生 seek，目标位置正确、恢复播放后加载层隐藏。新 UI 见 player-fix-speed/dmspeed/coverage/seeking.jpg。

倍速兼容做法参照 Jellyfin Roku 的原生使用方式，修改 rate 后通过 pause/resume 让固件应用新值，并在本机用播放时间推进验证：[VideoPlayerView.bs](https://github.com/jellyfin/jellyfin-roku/blob/master/components/video/VideoPlayerView.bs)。缓冲百分比使用 [Roku Video bufferingStatus](https://developer.roku.com/dev/docs/video) 的真实数据。

性能修订包括：复用底栏图标／标签节点，隐藏 HUD 时跳过文字更新，快进弹幕游标二分定位，预览图片 URI 未变时不重复赋值，合并重复快进，屏蔽同一次播放的重复错误回调。未据此宣称所有网络等待或硬件卡顿均已消除。

永久控制台日志只记录失败的 BV、格式、错误分类和去除 URL 的原因，便于后续排障；测试自动操作仍不进入正式包。MP4 自动切换备用地址的故障夹具没有通过，因此该实验代码已移除，不列入交付能力。本轮实际验证了移除媒体 Cookie 后的 MP4 直接播放。

### 弹幕连续性与匀速回归

用户指出的边缘减速来自未显式设置 Animation.easeFunction；Roku 当前默认值是 outCubic。现所有弹幕动画明确设置 linear，依据 [Roku Animation](https://developer.roku.com/dev/docs/animation)。原来的固定 1050px 行程和单槽轨道改为：随包字体字形 advance 表（4078 字节）、真实字宽行程、24 个滚动槽与六条以内轨道、同轨间距及追尾检查、48 条以内且最长 2 秒的等待队列。背景视频状态变化会暂停／恢复动画，时间更新从 1Hz 提升至 4Hz。

真机测试通过：字宽表加载；显式 linear；实际位移 340.788px 与匀速期望 340.788px 一致；不同长度具有不同宽度和像素速度；出屏终点为真实字宽负值；第一批未离屏时第二批接入，滚动并发数 12；连续混合长度输入并发数 24；混合长度同轨无重叠。source/probe 中曾捕获的重叠失败促使补上 linear，最终结果使用通过后的日志。

这是明确标记的调度夹具测试，真实弹幕数量仍取决于服务端提供的数据，不为凑密度重复生成真实内容。截图 player-fix-danmakuwidths/continuous/flow.jpg 覆盖显示行为，原始日志 danmaku-original-regression.log。

MP4 额外发现：本机媒体请求附加账号 Cookie 时多次出现 HTTP 567；移除媒体 Cookie 后，同视频 MP4 时间推进通过。账号 Cookie 仍只用于一方 API，媒体使用 API 返回的签名 URL。此观察不宣称所有 CDN 的 HTTP 567 都有相同原因。

最终播放器回归再次通过：2× 模式实测 wall=3.978s、video=8.222s；倍速／弹幕速度／占比方向键直接生效；八次快进累积为一次原生请求；目标恢复后加载层隐藏。默认弹幕速度倍率为 0.75，1× 基准行程时间 8 秒，滚动按真实字宽计算不同像素速度，每条全程线性。

## 0.1.4 独立弹幕层

去掉滚动首行预留及可用行数中的额外扣减。顶部／底部固定槽独立于滚动池，可以与滚动弹幕重叠；防追尾仅在滚动池内部计算。定向真机回归在修改前报 FAIL top row reserved from scrolling，修改后通过 top and bottom do not block scrolling、top fixed and scroll share vertical row。截图 player-fix-independentlayers.jpg 覆盖同一纵向位置的实际重叠显示；测试配置未写入用户偏好。
