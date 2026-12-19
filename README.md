# topstudy

![test](https://github.com/s25c1070wj-byte/topstudy/actions/workflows/test.yml/badge.svg)

標準入力から学習記録などのテキストデータを読み込み、項目ごとの出現回数や合計値（学習時間など）を集計してランキング形式で標準出力へ出力するコマンド `topstudy` です。
出力はスペース区切りの数値データのみのため、`awk` や `head` など他の Linux コマンドとパイプで連携できます。

## インストール

```bash
$ git clone https://github.com/s25c1070wj-byte/topstudy.git
$ cd topstudy
```

## 入力と出力

- 入力: 標準入力から 1 行につき 1 件の項目名（`-w` 指定時は `<項目名> <数値>` のペア）。空行は無視されます。
- 出力: 値の降順（同値の場合は項目名の辞書順）で `<項目名> <集計値>` を 1 行ずつ出力します（`-p` 指定時は 3 列目に全体に対する割合 `%` の数値を出力します）。

### 基本的な使い方（出現回数の集計）

```bash
$ printf "math\nenglish\nmath\npython\nmath\n" | ./topstudy
math 3
english 1
python 1
```

## オプション

| オプション | 説明 |
|---|---|
| `-w`, `--weighted` | `<項目名> <数値>` 形式の入力を読み込み、項目ごとの数値合計を集計する（0 以上の整数・小数に対応） |
| `-n N`, `--top N` | 上位 `N` 件（1 以上の整数）のみ出力する |
| `-p`, `--percent` | 全体合計に対する割合（小数第 1 位）を 3 列目に出力する |
| `-i`, `--ignore-case` | 英字の大文字・小文字を区別せず小文字に統一して集計する |
| `-r`, `--reverse` | 集計値の昇順（少ない順）に並べて出力する |
| `-d DELIM`, `--delimiter DELIM` | `-w` 使用時の項目名と数値の区切り文字を指定する（既定: 空白文字） |

### オプションの使用例

学習時間（分）の合計と割合（%）を集計し、上位 2 科目を取り出す例:

```bash
$ printf "math 60\nenglish 30\nmath 30\npython 30\n" | ./topstudy -w -p -n 2
math 90 60.0
english 30 20.0
```

大文字・小文字を統一し、少ない順に並べる例:

```bash
$ printf "Math\nmath\nEnglish\nPython\npython\npython\n" | ./topstudy -i -r
english 1
math 2
python 3
```

## 外部コマンドとの連携例

### 1. CSV の学習ログから科目別の学習時間と割合を集計する

次のような CSV ファイル `study.csv` がある場合:

```text
date,subject,minutes
2026-12-01,math,60
2026-12-01,english,30
2026-12-02,math,60
2026-12-02,python,50
```

`tail` と `cut` でヘッダを除いた科目・時間の 2 列を取り出し、`topstudy` で集計します。

```bash
$ tail -n +2 study.csv | cut -d, -f2,3 | ./topstudy -w -d , -p
math 120 60.0
python 50 25.0
english 30 15.0
```

さらに `awk` に渡すと、分単位の集計結果を時間（h）単位へ変換できます。

```bash
$ tail -n +2 study.csv | cut -d, -f2,3 | ./topstudy -w -d , | awk '{printf "%s %.1f\n", $1, $2/60}'
math 2.0
python 0.8
english 0.5
```

### 2. Git 履歴やシェル履歴の集計に使う

リポジトリ内でよく変更しているファイル拡張子の上位 5 件を集計する例:

```bash
$ git log --name-only --pretty=format: | grep '\.' | awk -F. '{print $NF}' | ./topstudy -n 5
```

Bash の実行履歴からよく使うコマンドの上位 5 件を集計する例:

```bash
$ awk '{print $1}' ~/.bash_history | ./topstudy -n 5
```

## 終了ステータス

| 値 | 意味 |
|---|---|
| 0 | 正常終了 |
| 1 | 入力が空（空白行のみで有効なデータがない場合を含む） |
| 2 | コマンドライン引数またはオプションの指定が不正 |
| 3 | 入力データの形式が不正（非 UTF-8 バイト列、`-w` 使用時の列不足・非数値・負数など） |

エラーメッセージは標準エラー出力に出力し、標準出力には何も出力しません。

## テスト

以下のコマンドで正常系・オプション・パイプ連携・異常系のテストを実行できます。

```bash
$ bash test.bash
```

すべてのテストに通ると `OK` を出力して終了ステータス `0` で終了します。

## 必要なソフトウェア

- Python
  - テスト済みバージョン: 3.10〜3.14（標準ライブラリのみ使用）

## テスト環境

- Ubuntu 24.04（GitHub Actions `ubuntu-24.04`）

## ライセンス

- このソフトウェアパッケージは、3 条項 BSD ライセンスの下、再頒布および使用が許可されます。詳細は [LICENSE](LICENSE) を参照してください。
- © 2026 Dewa Hansana
