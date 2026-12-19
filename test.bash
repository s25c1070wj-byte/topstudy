#!/bin/bash
# SPDX-FileCopyrightText: 2026 Dewa Hansana
# SPDX-License-Identifier: BSD-3-Clause

ng () {
    echo "${1}行目のテスト失敗"
    res=1
}

res=0

# Helper: run an error test and check exit code, empty stdout, non-empty stderr without Traceback
check_err () {
    local line="$1"
    local expected_code="$2"
    local input_data="$3"
    shift 3

    local out_file err_file status out err
    out_file=$(mktemp)
    err_file=$(mktemp)

    printf "%b" "$input_data" | ./topstudy "$@" >"$out_file" 2>"$err_file"
    status=$?
    out=$(cat "$out_file")
    err=$(cat "$err_file")
    rm -f "$out_file" "$err_file"

    [ "$status" = "$expected_code" ] || ng "$line"
    [ -z "$out" ] || ng "$line"
    [ -n "$err" ] || ng "$line"
    if printf "%s" "$err" | grep -q "Traceback"; then
        ng "$line"
    fi
}

# 1. コマンドに実行権限があること
[ -x ./topstudy ] || ng "$LINENO"

# 2. 基本正常系（複数科目の降順カウント）
out=$(printf "math\nenglish\nmath\npython\nmath\n" | ./topstudy)
[ "$?" = 0 ] || ng "$LINENO"
[ "$out" = "math 3
english 1
python 1" ] || ng "$LINENO"

# 3. 1行のみの入力
out=$(printf "physics\n" | ./topstudy)
[ "$?" = 0 ] || ng "$LINENO"
[ "$out" = "physics 1" ] || ng "$LINENO"

# 4. 同数時の辞書順タイブレーク
out=$(printf "python\nmath\nenglish\n" | ./topstudy)
[ "$?" = 0 ] || ng "$LINENO"
[ "$out" = "english 1
math 1
python 1" ] || ng "$LINENO"

# 5. 前後の空白・空行混在の入力
out=$(printf "  math  \n\n  \t \nenglish\n math\n" | ./topstudy)
[ "$?" = 0 ] || ng "$LINENO"
[ "$out" = "math 2
english 1" ] || ng "$LINENO"

# 6. 末尾改行なしの入力
out=$(printf "math\nmath" | ./topstudy)
[ "$?" = 0 ] || ng "$LINENO"
[ "$out" = "math 2" ] || ng "$LINENO"

# 7. 日本語（UTF-8）科目名
out=$(printf "数学\n英語\n数学\nロボット工学\n" | ./topstudy)
[ "$?" = 0 ] || ng "$LINENO"
[ "$out" = "数学 2
ロボット工学 1
英語 1" ] || ng "$LINENO"

# 8. -n オプション（上位N件抽出）
out=$(printf "math\nenglish\nmath\npython\nmath\nenglish\n" | ./topstudy -n 2)
[ "$?" = 0 ] || ng "$LINENO"
[ "$out" = "math 3
english 2" ] || ng "$LINENO"

# 9. -n オプション（種類数より大きいNの境界値）
out=$(printf "math\nenglish\n" | ./topstudy -n 10)
[ "$?" = 0 ] || ng "$LINENO"
[ "$out" = "english 1
math 1" ] || ng "$LINENO"

# 10. -i オプション（大文字・小文字を統一）
out=$(printf "Math\nMATH\nmath\nEnglish\n" | ./topstudy -i)
[ "$?" = 0 ] || ng "$LINENO"
[ "$out" = "math 3
english 1" ] || ng "$LINENO"

# 11. -r オプション（昇順ソート）
out=$(printf "math\nenglish\nmath\npython\nmath\n" | ./topstudy -r)
[ "$?" = 0 ] || ng "$LINENO"
[ "$out" = "english 1
python 1
math 3" ] || ng "$LINENO"

# 12. -p オプション（割合出力）
out=$(printf "math\nenglish\nmath\npython\nmath\n" | ./topstudy -p)
[ "$?" = 0 ] || ng "$LINENO"
[ "$out" = "math 3 60.0
english 1 20.0
python 1 20.0" ] || ng "$LINENO"

# 13. -p と -n の併用（割合は全件合計に対する値）
out=$(printf "math\nenglish\nmath\npython\nmath\n" | ./topstudy -p -n 1)
[ "$?" = 0 ] || ng "$LINENO"
[ "$out" = "math 3 60.0" ] || ng "$LINENO"

# 14. -w オプション（重み付き合計：整数）
out=$(printf "math 45\nenglish 30\nmath 15\npython 50\n" | ./topstudy -w)
[ "$?" = 0 ] || ng "$LINENO"
[ "$out" = "math 60
python 50
english 30" ] || ng "$LINENO"

# 15. -w オプション（小数の正確な加算：Decimal 精度）
out=$(printf "math 0.1\nmath 0.2\nenglish 0.5\n" | ./topstudy -w)
[ "$?" = 0 ] || ng "$LINENO"
[ "$out" = "english 0.5
math 0.3" ] || ng "$LINENO"

# 16. -w オプション（スペースを含む科目名）
out=$(printf "linear algebra 45\nlinear algebra 15\nphysics 30\n" | ./topstudy -w)
[ "$?" = 0 ] || ng "$LINENO"
[ "$out" = "linear algebra 60
physics 30" ] || ng "$LINENO"

# 17. -w と -p の境界値（合計0でもゼロ除算しない）
out=$(printf "math 0\nenglish 0\n" | ./topstudy -w -p)
[ "$?" = 0 ] || ng "$LINENO"
[ "$out" = "english 0 0.0
math 0 0.0" ] || ng "$LINENO"

# 18. -w -d , オプション（CSV 2列入力）
out=$(printf "math,45\nenglish,30\nmath,45\n" | ./topstudy -w -d ,)
[ "$?" = 0 ] || ng "$LINENO"
[ "$out" = "math 90
english 30" ] || ng "$LINENO"

# 19. 複数オプション同時併用（-w -d , -i -p -n 2）
out=$(printf "Math,60\nmath,30\nEnglish,60\npython,50\n" | ./topstudy -w -d , -i -p -n 2)
[ "$?" = 0 ] || ng "$LINENO"
[ "$out" = "math 90 45.0
english 60 30.0" ] || ng "$LINENO"

# 20. 外部コマンドとのパイプ連携テスト（CSVログ -> tail -> cut -> topstudy -> awk）
out=$(printf "date,subject,minutes\n2026-12-01,math,60\n2026-12-01,english,30\n2026-12-02,math,60\n" \
    | tail -n +2 | cut -d, -f2,3 | ./topstudy -w -d , | awk '{printf "%s %.1f\n", $1, $2/60}')
[ "$?" = 0 ] || ng "$LINENO"
[ "$out" = "math 2.0
english 0.5" ] || ng "$LINENO"

# 21. BrokenPipe 耐性テスト（大量行を head -n 1 にパイプしても stderr が空）
err_file=$(mktemp)
out=$(seq 1 2000 | ./topstudy 2>"$err_file" | head -n 1)
err=$(cat "$err_file")
rm -f "$err_file"
[ "$out" = "1 1" ] || ng "$LINENO"
[ -z "$err" ] || ng "$LINENO"

# 22. 異常系：空入力 -> exit 1
check_err "$LINENO" 1 ""

# 23. 異常系：空白・改行のみ -> exit 1
check_err "$LINENO" 1 "   \n\t\n  \n"

# 24. 異常系：不正オプション・不正引数 -> exit 2
check_err "$LINENO" 2 "math\n" -n 0
check_err "$LINENO" 2 "math\n" -n -3
check_err "$LINENO" 2 "math\n" -n abc
check_err "$LINENO" 2 "math\n" --unknown-flag
check_err "$LINENO" 2 "math,10\n" -w -d ""

# 25. 異常系：-w モードで数値列が欠落 -> exit 3
check_err "$LINENO" 3 "math\n" -w

# 26. 異常系：-w モードで非数値・負数・NaN・Inf -> exit 3
check_err "$LINENO" 3 "math abc\n" -w
check_err "$LINENO" 3 "math -10\n" -w
check_err "$LINENO" 3 "math nan\n" -w
check_err "$LINENO" 3 "math inf\n" -w

# 27. 異常系：-w -d , で科目名が空 -> exit 3
check_err "$LINENO" 3 ",45\n" -w -d ,

# 28. 異常系：不正な非UTF-8バイト列 -> Python例外ではなく exit 3
out_file=$(mktemp)
err_file=$(mktemp)
printf '\xff\xfe\n' | ./topstudy >"$out_file" 2>"$err_file"
status=$?
out=$(cat "$out_file")
err=$(cat "$err_file")
rm -f "$out_file" "$err_file"
[ "$status" = 3 ] || ng "$LINENO"
[ -z "$out" ] || ng "$LINENO"
[ -n "$err" ] || ng "$LINENO"
if printf "%s" "$err" | grep -q "Traceback"; then
    ng "$LINENO"
fi

[ "$res" = 0 ] && echo OK
exit "$res"
