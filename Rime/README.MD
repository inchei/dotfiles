# Rime 词典更新

## 输入功能

当前启用雾凇拼音、カギロイ（日语）和文鏡（韩语）；用 `Ctrl+Shift+I/J/K` 分别切换，`Ctrl+Shift+C` 打开方案选单。

| 方案 | 功能与用法 |
| --- | --- |
| 雾凇 | `uU` 加部件编码拆字，`[` / `]` 以词定字；`v` 加符号码输入特殊符号。 |
| 雾凇 | `rq` 日期、`sj` 时间、`xq` 星期、`dt` ISO 日期时间、`ts` 时间戳；`rqzh` 中文日期、`rqen` 英文日期；`nl` 今日农历、`N20261206` 公历转农历。 |
| 雾凇 | `uuid` 生成 UUID；`U62fc` 输入 Unicode 字符「拼」；`R123.45` 转中文数字或金额大写；`cC1+2` 计算表达式。 |
| 雾凇 | 默认简体；`Ctrl+Shift+F` 在简体和香港繁体之间切换（台繁时按下会切到简体），台湾繁体可从状态选单选择。`Ctrl+.` 切中英文标点；`Ctrl+Delete` 删除或降权当前候选。还启用了自定义短语、候选置顶、错音提示、英文自动大写及长词排序。 |
| カギロイ | `P` 加拼音反查日语读音；输入时 `Ctrl+U` 平假名、`Ctrl+I` 片假名、`Ctrl+O` 半角片假名；有候选菜单时 `Ctrl+Q` 切 Emoji。 |
| 文鏡 | `P` 加拼音反查韩语汉字；输入时 `Ctrl+M` 切汉字候选、`Ctrl+S` 切释义注释；选词后自动加空格。 |

文鏡的「한」方案图标由 `mungyeong.ico` 提供。需要重新生成时，运行 `uv run Rime/scripts/generate-mungyeong-icon.py`；脚本会读取现有的日语图标 `kagiroi.ico` 作为边框模板，不需要更新日语图标。默认使用 Windows 的 Malgun Gothic Bold，其他环境可通过 `--font` 指定韩文字体。

雾凇默认输出简体；香港繁体使用 OpenCC `s2hk.json`，台湾繁体使用 `s2tw.json`（台湾字形，不包含 `s2twp.json` 的台湾词汇转换）。

## 更新词典

在仓库根目录运行。需要 `curl`、`tar`、`git` 和 `uv`。

## 同步上游

```sh
sh Rime/scripts/sync-rime-upstream.sh all             # 预览，不修改文件
sh Rime/scripts/sync-rime-upstream.sh all --apply     # 下载全部词典
```

可将 `all` 换成 `ice`、`kagiroi`、`mungyeong` 或 `clinic`，只同步指定来源。

同步来源：[雾凇拼音](https://github.com/iDvel/rime-ice)、[カギロイ](https://github.com/rimeinn/rime-kagiroi)、[文鏡](https://github.com/rimeinn/rime-mungyeong)、[医学词典](https://github.com/Chengxcy/rime_clinic)。

## 生成日韩拼音反查

先同步上游，再运行：

```sh
uv run Rime/scripts/generate-rime-pinyin.py           # 与本机词典比对（首次生成会显示 differs）
uv run Rime/scripts/generate-rime-pinyin.py --apply   # 写入生成的词典
```

脚本以 Rime 官方拼音词典、OpenCC 字形映射及已同步的日韩词典生成反查词典。

生成来源：[Rime 官方简体拼音](https://github.com/rime/rime-pinyin-simp)、[OpenCC](https://github.com/BYVoid/OpenCC)，以及上述カギロイ和文鏡词典。

下载和生成的词典不纳入 Git；首次安装直接执行两个 `--apply` 命令，或运行 `sh bootstrap.sh`。更新后检查结果并手动部署；被 Git 忽略的词典不会显示在 `git diff` 中。
