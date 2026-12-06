# Rime 词典更新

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
