"""リュメウス語の構文パターンを掛け合わせて生成し、語の形だけから構文上の役割を
一通りに読み取れるか(破綻がないか)を検証する。結果を Typst の表として書き出す。

使い方: python3 verification/syntax_patterns.py  ->  verification/syntax-patterns-data.typ

判定に使う規則は rymeusian.typ(Google ドキュメント準拠)から取ったもの:
- 前置詞はすべて a- で始まり、名詞の前に置かれて格を示す。前置詞のない名詞は主格。
- 語順はある程度自由に組み替えてよい。既知の構成単位は省略してよい。
- 修飾される語-修飾する語の順(修飾語は後ろに付く)。
- 否定語 mien は活用し、否定したい語の直後に置く(動詞の後は mic、名詞の後は min)。
- 疑問は foa を文中のどこかに置く(慣例は文頭か文末)。疑問語は dr- で始まる。
- 述語は接続詞 i で結ばれた動詞と、それを修飾する形容詞(飾動形 -ic)からなる。
"""

import itertools
import pathlib

PREPS = {
    "an": "対格補語", "aof": "向格補語", "aoʃ": "奪格補語", "ap": "地格補語",
    "ant": "具格補語", "air": "共格補語", "ak": "因格補語",
}
VERBS = {"paset", "pasat", "set", "zet", "cet", "erpaset", "gepaset", "ergepaset"}
NOUNS = {"vak", "suk", "nok", "nek", "rof", "fometok", "vapenon", "foirsetek",
         "drok", "drek", "dresp", "kesp"}
ADV = {"graic"}          # 形容詞の飾動形(動詞を修飾)
PRED_ADJ = {"graen"}     # 形容詞の終止形(コピュラの補語)


def parse(sentence):
    """文を構成単位に分け、(役割の列, 問題点の列) を返す。"""
    toks = [t.strip(".,") for t in sentence.split()]
    units, problems = [], []
    i = 0
    while i < len(toks):
        t = toks[i]
        if t == "foa":
            units.append(("疑問", [t])); i += 1
        elif t in PREPS:
            if i + 1 < len(toks) and toks[i + 1] in NOUNS:
                grp = [t, toks[i + 1]]; i += 2
                if i < len(toks) and toks[i] == "min":
                    grp.append("min"); i += 1
                units.append((PREPS[t], grp))
            else:
                problems.append(f"前置詞 {t} の後に名詞がない"); units.append(("?", [t])); i += 1
        elif t == "ais":
            # 大属格は直前の名詞を修飾する。直前が名詞を含む構成単位でなければ宙に浮く
            if i + 1 < len(toks) and toks[i + 1] in NOUNS:
                if units and units[-1][0] not in ("述語", "疑問", "?"):
                    units[-1] = (units[-1][0], units[-1][1] + ["ais", toks[i + 1]])
                else:
                    problems.append("ais 句が名詞の直後になく、修飾先がない")
                    units.append(("?", ["ais", toks[i + 1]]))
                i += 2
            else:
                problems.append("ais の後に名詞がない"); i += 1
        elif t in VERBS:
            grp = [t]; i += 1
            while i < len(toks) and (toks[i] in ADV or toks[i] == "mic" or
                                     (toks[i] == "i" and i + 1 < len(toks) and toks[i + 1] in VERBS)):
                if toks[i] == "i":
                    grp += ["i", toks[i + 1]]; i += 2
                else:
                    grp.append(toks[i]); i += 1
            units.append(("述語", grp))
        elif t in NOUNS:
            grp = [t]; i += 1
            if i < len(toks) and toks[i] == "min":
                grp.append("min"); i += 1
            units.append(("主格補語", grp))
        elif t in PRED_ADJ:
            units.append(("形容詞補語", [t])); i += 1
        elif t == "mic":
            problems.append("mic が動詞の直後にない"); units.append(("?", [t])); i += 1
        elif t == "min":
            problems.append("min が名詞の直後にない"); units.append(("?", [t])); i += 1
        else:
            problems.append(f"未知の語 {t}"); units.append(("?", [t])); i += 1

    roles = [r for r, _ in units]
    if roles.count("述語") == 0:
        problems.append("述語がない(省略された述語を文脈で補う必要がある)")
    if roles.count("述語") > 1:
        problems.append("述語が2つある")
    if roles.count("主格補語") > 1:
        problems.append("前置詞のない名詞が2つあり、どちらが主格補語か形で決まらない")
    if roles.count("疑問") > 1:
        problems.append("foa が2つある")
    for r in set(roles) - {"主格補語", "述語", "疑問", "?"}:
        if roles.count(r) > 1:
            problems.append(f"{r}が2つある")
    return units, problems


def fmt_units(units):
    return " ／ ".join(f"{' '.join(w)} [{r}]" for r, w in units)


def orders(parts):
    """構成単位のすべての並べ方。"""
    return [list(p) for p in itertools.permutations(parts)]


def esc(s):
    return s.replace("\\", "\\\\").replace('"', '\\"')


rows_out = []   # (section, rows) rows = list of dict


def add_section(key, title, note, rows):
    rows_out.append((key, title, note, rows))


# 形の上では読めるが、規則が決まっていないため人の判断が要るもの
UNDEFINED = {
    "paset graic mic": "飾動形と否定 mic が並ぶときの順序が規則にない",
    "paset mic graic": "飾動形と否定 mic が並ぶときの順序が規則にない",
    "cet i paset mic": "mic が paset だけを否定するのか cet i paset 全体を否定するのか規則にない",
    "cet mic i paset": "動詞の連結の途中に mic を置けるか規則にない",
    "vak ais nok": "ais 句を別の名詞の直後に動かすと修飾先が変わる(語順の自由と両立しない)",
}


def mk(label, constituents, extra=""):
    s = " ".join(constituents) + "."
    units, problems = parse(s)
    status = "OK"
    if problems:
        only_ellipsis = all(p.startswith("述語がない") for p in problems)
        status = "要確認" if only_ellipsis else "破綻"
    notes = list(problems)
    for key, why in UNDEFINED.items():
        if key in s and status == "OK":
            status = "要確認"; notes.append(why)
    return {"label": label, "sentence": s, "roles": fmt_units(units),
            "ok": status == "OK", "status": status, "problems": notes, "extra": extra}


# A. 他動詞文: 意味の型 6 × 語順 6
S, V, O = "vak", "paset", "an nek"
types = [
    ("肯定", S, V, O, ""),
    ("否定(述語)", S, V + " mic", O, ""),
    ("否定(補語)", S, V, O + " min", ""),
    ("決定疑問", S, V, O, "foa"),
    ("補足疑問(主格)", "drok", V, O, "foa"),
    ("補足疑問(対格)", S, V, "an drek", "foa"),
]
rows = []
for name, s_, v_, o_, q in types:
    for perm in itertools.permutations([("S", s_), ("V", v_), ("O", o_)]):
        order = "".join(k for k, _ in perm)
        parts = ([q] if q else []) + [w for _, w in perm]
        rows.append(mk(f"{name}・{order}", parts))
add_section("A", "他動詞文：意味の型 × 語順",
            "主格補語 vak・述語 paset・対格補語 an nek の3つを、6通りの並べ方すべてで組み合わせた。foa は慣例どおり文頭に置いた。",
            rows)

# B. 省略
rows = []
for name, s_, v_, o_, q in types[:4]:
    for lab, parts in [("主格補語を省略", [v_, o_]), ("対格補語を省略", [s_, v_]),
                       ("両方を省略", [v_]), ("述語を省略", [o_])]:
        rows.append(mk(f"{name}・{lab}", ([q] if q else []) + parts))
add_section("B", "省略 × 意味の型",
            "既知の構成単位は省略してよいという規則に基づき、省略の仕方4通りと意味の型4通りを掛け合わせた。",
            rows)

# C. 述語の構成
rows = []
preds = [
    ("動詞のみ", "paset"), ("動詞 i 動詞", "cet i paset"), ("動詞+飾動形", "paset graic"),
    ("動詞+否定", "paset mic"), ("動詞+飾動形+否定", "paset graic mic"),
    ("動詞+否定+飾動形", "paset mic graic"), ("動詞 i 動詞+否定", "cet i paset mic"),
    ("動詞+否定 i 動詞", "cet mic i paset"),
]
for lab, p in preds:
    for order_name, parts in [("SVO", [S, p, O]), ("OVS", [O, p, S])]:
        rows.append(mk(f"{lab}・{order_name}", parts))
add_section("C", "述語の組み立て × 語順",
            "述語の中身(動詞の連結、飾動形の形容詞、否定 mic)を組み合わせ、基本語順と逆の語順で並べた。",
            rows)

# D. 態(すべての並べ方)
voices = [
    ("能動", [("主格", "vak"), ("述語", "paset"), ("対格", "an rof")]),
    ("受動", [("主格", "rof"), ("述語", "erpaset"), ("因格", "ak vak")]),
    ("使役", [("主格", "vak"), ("述語", "gepaset"), ("向格", "aof nok"), ("対格", "an rof")]),
    ("受動使役", [("主格", "nok"), ("述語", "ergepaset"), ("奪格", "aoʃ vak"), ("対格", "an rof")]),
]
rows = []
for name, parts in voices:
    perms = list(itertools.permutations(parts))
    results = [mk("", [w for _, w in p]) for p in perms]
    ok = sum(r["ok"] for r in results)
    rows.append({"label": name, "sentence": " ".join(w for _, w in parts) + ".",
                 "roles": f"並べ方 {len(perms)} 通り中 {ok} 通りで役割が一通りに決まる",
                 "ok": ok == len(perms), "status": "OK" if ok == len(perms) else "破綻",
                 "problems": sorted({p for r in results for p in r["problems"]}), "extra": ""})
add_section("D", "態 × すべての並べ方",
            "能動・受動・使役・受動使役のそれぞれで、必要な構成単位をすべての順に並べた(3つなら6通り、4つなら24通り)。",
            rows)

# E. コピュラ
rows = []
for lab, comp in [("補語に an を付けない", "fometok"), ("補語に an を付ける", "an fometok"),
                  ("形容詞終止形の補語", "graen")]:
    for perm in itertools.permutations([("S", "vak"), ("V", "zet"), ("C", comp)]):
        rows.append(mk(f"{lab}・{''.join(k for k, _ in perm)}", [w for _, w in perm]))
add_section("E", "コピュラ zet × 語順",
            "「私は学生だ」の補語を an なし・an あり・形容詞の3通りにし、6通りの並べ方と掛け合わせた。",
            rows)

# F. 斜格補語の位置
rows = []
obl = [("向格", "aof vapenon"), ("奪格", "aoʃ kesp"), ("地格", "ap kesp"),
       ("具格", "ant foirsetek"), ("共格", "air suk"), ("因格", "ak suk")]
for name, ph in obl:
    base = [S, "set"] if name != "因格" else ["rof", "erpaset"]
    for pos in range(len(base) + 1):
        parts = base[:pos] + [ph] + base[pos:]
        rows.append(mk(f"{name}・{pos + 1}番目", parts))
add_section("F", "斜格補語 × 位置",
            "自動詞文(因格は受動文)に斜格補語を1つ足し、置ける位置すべてに置いた。",
            rows)

# G. 大属格 ais の位置
rows = []
for lab, parts in [
    ("修飾先の直後", ["vak", "paset", "an rof ais nok"]),
    ("補語ごと文頭へ", ["an rof ais nok", "vak", "paset"]),
    ("ais 句だけ文頭へ", ["ais nok", "vak", "paset", "an rof"]),
    ("ais 句を述語の直後へ", ["vak", "paset", "ais nok", "an rof"]),
    ("ais 句を主格補語の直後へ", ["vak ais nok", "paset", "an rof"]),
]:
    rows.append(mk(lab, parts))
add_section("G", "大属格 ais の位置",
            "名詞を修飾する ais 句(「彼の」)を、修飾先から離して置いた場合を確かめた。",
            rows)

# 書き出し
out = ["// verification/syntax_patterns.py が生成。手で編集しない", "#let sections = ("]
for key, title, note, rows in rows_out:
    out.append(f'  (key: "{key}", title: "{esc(title)}", note: "{esc(note)}", rows: (')
    for r in rows:
        probs = "、".join(r["problems"])
        out.append(f'    (label: "{esc(r["label"])}", sentence: "{esc(r["sentence"])}", roles: "{esc(r["roles"])}", '
                   f'status: "{r["status"]}", problems: "{esc(probs)}"),')
    out.append("  )),")
out.append(")")
path = pathlib.Path(__file__).with_name("syntax-patterns-data.typ")
path.write_text("\n".join(out) + "\n", encoding="utf-8")

total = sum(len(r) for *_, r in rows_out)
count = {k: sum(1 for *_, rs in rows_out for r in rs if r["status"] == k) for k in ("OK", "要確認", "破綻")}
print(f"{total} rows {count} -> {path}")
for key, title, _, rs in rows_out:
    print(f"  {key} {title}: " + ", ".join(f"{k} {sum(1 for r in rs if r['status'] == k)}" for k in ("OK", "要確認", "破綻")))
    for r in rs:
        if r["status"] != "OK":
            print(f"     [{r['status']}] {r['label']}: {r['sentence']}  :: {'、'.join(r['problems'])}")
