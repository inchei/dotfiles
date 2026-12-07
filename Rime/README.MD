# rime-fkm

组合 [白霜拼音（Rime Frost）](https://github.com/gaboolic/rime-frost)、[カギロイ（Kagiroi）](https://github.com/rimeinn/rime-kagiroi) 和 [文鏡（Mungyeong）](https://github.com/rimeinn/rime-mungyeong) 三个方案，分别用于中文、日语和韩语输入，并加入本地偏好与拼音反查。

同类项目：[rime-mkm](https://github.com/rimeinn/rime-mkm)，组合魔然、カギロイ和文鏡。

预构建配置可在 [nightly Release](https://github.com/inchei/dotfiles/releases/tag/nightly) 下载。

## 输入功能

用 `Ctrl+Shift+I/J/K` 分别切换白霜、カギロイ和文鏡；`Ctrl+Shift+C` 打开方案选单。

部分软件已适配默认英文输入。

| 方案 | 功能与用法 |
| --- | --- |
| 白霜 | `uU` 加部件编码拆字，`[` / `]` 以词定字；`/` 加符号码输入特殊符号；反引号可使用辅码筛选。 |
| 白霜 | `ok` 临时输入日语（カギロイ），`om` 临时输入韩语（문경）；删掉前缀即回到普通输入。 |
| 白霜 | `rq` 日期、`sj` 时间、`xq` 星期、`dt` ISO 日期时间、`ts` 时间戳；`nl` 今日农历、`N20261206` 公历转农历。 |
| 白霜 | `U62fc` 输入 Unicode 字符「拼」；`R123.45` 转中文数字或金额大写；`V1+2` 计算表达式。 |
| 白霜 | 默认简体；`Ctrl+Shift+F` 在简体和香港繁体之间切换（台繁时按下会切到简体），台湾繁体可从状态选单选择。`Ctrl+.` 切中英文标点；可用自定义短语、候选置顶和错音提示。 |
| カギロイ | `P` 加拼音反查日语读音；输入时 `Ctrl+U` 平假名、`Ctrl+I` 片假名、`Ctrl+O` 半角片假名；有候选菜单时 `Ctrl+Q` 切 Emoji。 |
| 文鏡 | `P` 加拼音反查韩语汉字；输入时 `Ctrl+M` 切汉字候选、`Ctrl+S` 切释义注释；选词后自动加空格。 |

在カギロイ和文鏡的 `P` 反查中，选中多字候选后按 `[` / `]`，可取该词的首字／末字继续反查，不会直接上屏。例如 `Pshiqing` 选中「事情」后按 `[`，会转到 `Pshi` 并只显示「事」的反查候选，以查看该字自己的读音。

文鏡的「한」方案图标由 `mungyeong.ico` 提供。需要重新生成时，运行 `uv run Rime/scripts/generate-mungyeong-icon.py`；脚本会读取现有的日语图标 `kagiroi.ico` 作为边框模板，不需要更新日语图标。默认使用 Windows 的 Malgun Gothic Bold，其他环境可通过 `--font` 指定韩文字体。

白霜默认输出简体；香港繁体使用 OpenCC `s2hk.json`，台湾繁体使用 `s2tw.json`（台湾字形，不包含 `s2twp.json` 的台湾词汇转换）。候选不显示用户词典的 `*` 或整句联想的 `∞` 标记。

## 同步上游

在仓库根目录运行，需要 `curl`、`tar`、`git` 和 `uv`。

```sh
sh Rime/scripts/sync-rime-upstream.sh all             # 预览，不修改文件
sh Rime/scripts/sync-rime-upstream.sh all --apply     # 下载全部词典
```

可将 `all` 换成 `frost`、`kagiroi` 或 `mungyeong`，只同步指定来源。预览不会修改文件；应用时如需覆盖现有文件会逐项询问 `[y/N]`，非交互运行则跳过覆盖。

`cn_dicts/cn_anatomy.dict.yaml` 和 `cn_dicts/cn_medicine_list_tiny.dict.yaml` 作为本地文件维护，不参与上游同步；原始来源为 [rime_clinic](https://github.com/Chengxcy/rime_clinic) 和 [whitewatercn/rime_clinic](https://github.com/whitewatercn/rime_clinic)，后者的精简词表注明由[搜狗词库](https://pinyin.sogou.com/dict/detail/index/20666)转换。
各来源的提交固定在 `scripts/.env`；需要更新上游时先修改对应的 `*_REF`，再预览和应用同步。

## 生成日韩拼音反查

先同步上游，再运行：

```sh
uv run Rime/scripts/generate-rime-pinyin.py           # 与本机词典比对（首次生成会显示 differs）
uv run Rime/scripts/generate-rime-pinyin.py --apply   # 写入生成的词典
```

脚本以 Rime 官方拼音词典、OpenCC 字形映射及已同步的日韩词典生成反查词典。

拼音与字形映射还分别来自 [Rime 官方简体拼音](https://github.com/rime/rime-pinyin-simp) 和 [OpenCC](https://github.com/BYVoid/OpenCC)。

更新后手动部署 Rime。
