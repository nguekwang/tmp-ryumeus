"""リュメウス語の構文パターンを掛け合わせて生成し、語の形だけから構文上の役割を
一通りに読み取れるか(破綻がないか)を検証する。結果を Typst の表として書き出す。

使い方: python3 verification/syntax_patterns.py  ->  verification/syntax-patterns-data.typ

判定に使う規則は Google ドキュメント「リュメウス語文法書(仮)」(2026/12/05 更新版)から取ったもの:
- 前置詞はすべて a- で始まり、名詞の前に置かれて格を示す。前置詞のない名詞は主格補語。
- 語順はある程度自由に組み替えてよい。既知の構成単位は省略してよい。
- 修飾される語-修飾する語の順(後置修飾)。対名詞修飾句(ais 句・-is・飾名形・名詞節)は
  必ず被修飾名詞の直後に置く。
- 述語は動詞部分(動詞、または接続詞 i で結ばれた動詞)と修飾部分(飾動形 -ic の形容詞)からなる。
  修飾部分は補語を挟んで離れてもよいが、動詞部分より後ろに置く。修飾部分の形容詞は
  さらに形容詞で修飾されることがある(その場合はそれらまでが修飾部分)。
- 否定語 mien は否定したい語の直後に置く(動詞の後は mic、名詞の後は min)。
- foa は文中のどこに置いてもよい。疑問語は dr- で始まる。
- コピュラ zet は対格を要求する(vak zet an fometok.)。形容詞の終止形は形容詞補語になる。
- 重文: 節どうしを等位接続詞(ir ʃar ber dir zer)で結ぶ。ir は名詞どうしも結ぶ。
- 複文: 不完全名詞節 zea(名詞の直後。節の中に名詞の抜けた箇所が1つある)、
  完全名詞節・引用補語 zua、節補語 aofa(どちらも節の中に抜けがない)。
"""

import itertools
import pathlib

PREPS = {
    "an": "対格補語", "aof": "向格補語", "aoʃ": "奪格補語", "ap": "地格補語",
    "ant": "具格補語", "air": "共格補語", "ak": "因格補語",
}
VERBS = {"paset", "pasat", "set", "sat", "sit", "zet", "zat", "cet", "erpaset", "gepaset",
         "ergepaset", "gekbat", "gezset"}
NOUNS = {"vak", "suk", "nok", "nek", "rof", "fometok", "vapenon", "foirsetek", "drok", "drek",
         "dresp", "kesp", "hek", "kiruz", "poʃ", "nasp", "sonus", "nak"}
IC = {"graic", "nokaic", "mic"}          # 飾動形(動詞・形容詞を修飾)。mic は mien の飾動形
EN = {"graen", "kaven"}                  # 終止形(形容詞補語)
COORD = {"ir", "ʃar", "ber", "dir", "zer"}
SUBORD = {"zea": "不完全名詞節", "zua": "引用補語", "aofa": "節補語"}


def tokenize(sentence):
    out = []
    for w in sentence.split():
        core = w.rstrip(".,")
        out.append(core)
        if w.endswith(","):
            out.append(",")
    return out


def parse_clause(toks, mode="main"):
    """1つの節を構成単位に分ける。mode: main / rel(抜けが1つ必要) / comp(抜けなし)。
    (units, problems, notes) を返す。"""
    units, problems, notes = [], [], []
    gaps = 0
    verb_seen = False
    i = 0
    while i < len(toks):
        t = toks[i]
        if t == "foa":
            units.append(("疑問", [t])); i += 1
        elif t in PREPS:
            if i + 1 < len(toks) and (toks[i + 1] in NOUNS or toks[i + 1].startswith("〔")):
                grp = [t, toks[i + 1]]; i += 2
                while i < len(toks) and (toks[i] == "min" or toks[i] == "ais"):
                    if toks[i] == "ais" and i + 1 < len(toks) and toks[i + 1] in NOUNS:
                        grp += ["ais", toks[i + 1]]; i += 2
                    elif toks[i] == "min":
                        grp.append("min"); i += 1
                    else:
                        break
                units.append((PREPS[t], grp))
            elif mode == "rel":
                gaps += 1; units.append((PREPS[t], [t, "＿"])); i += 1
            else:
                problems.append(f"前置詞 {t} の後に名詞がない"); units.append(("?", [t])); i += 1
        elif t == "ais":
            if i + 1 < len(toks) and toks[i + 1] in NOUNS and units and units[-1][0] not in ("述語", "疑問", "?"):
                units[-1] = (units[-1][0], units[-1][1] + ["ais", toks[i + 1]]); i += 2
            else:
                problems.append("ais 句が被修飾名詞の直後にない"); units.append(("?", toks[i:i + 2])); i += 2
        elif t in VERBS:
            grp = [t]; i += 1
            while i + 1 < len(toks) and toks[i] == "i" and toks[i + 1] in VERBS:
                grp += ["i", toks[i + 1]]; i += 2
            if verb_seen:
                problems.append("動詞部分が2つある")
            verb_seen = True
            units.append(("述語", grp))
        elif t in IC:
            if not verb_seen:
                problems.append(f"{t} が動詞部分より前にある(後置修飾の原則に反する)")
                units.append(("?", [t])); i += 1
                continue
            prev = toks[i - 1] if i > 0 else ""
            if prev in IC or prev in EN:
                notes.append(f"{t} が直前の {prev} を修飾するのか、動詞部分を修飾するのか形で決まらない")
            units.append(("述語(修飾部分)", [t])); i += 1
        elif t in EN:
            units.append(("形容詞補語", [t])); i += 1
        elif t in NOUNS or t.startswith("〔"):
            grp = [t]; i += 1
            while i < len(toks) and toks[i] in ("min", "ais"):
                if toks[i] == "ais" and i + 1 < len(toks) and toks[i + 1] in NOUNS:
                    grp += ["ais", toks[i + 1]]; i += 2
                elif toks[i] == "min":
                    grp.append("min"); i += 1
                else:
                    break
            units.append(("主格補語", grp))
        elif t in ("min", "mic"):
            problems.append(f"{t} の位置が不正"); i += 1
        elif t.startswith("《"):          # 従属節の置き場所
            units.append((t.strip("《》"), [t])); i += 1
        else:
            problems.append(f"未知の語 {t}"); units.append(("?", [t])); i += 1

    roles = [r for r, _ in units]
    if not verb_seen:
        notes.append("述語がない(省略された述語を文脈で補う)")
    if roles.count("主格補語") > 1:
        problems.append("前置詞のない名詞が2つあり、どちらが主格補語か形で決まらない")
    for r in set(roles) - {"主格補語", "述語", "疑問", "?", "述語(修飾部分)"}:
        if roles.count(r) > 1 and not r.startswith("〔"):
            problems.append(f"{r}が2つある")
    if mode == "rel":
        subj_gap = "主格補語" not in roles
        if gaps + (1 if subj_gap and gaps == 0 else 0) != 1:
            problems.append("不完全名詞節の中に名詞の抜けが1つでない")
    if mode == "comp" and gaps:
        problems.append("完全な節の中に抜けがある")
    return units, problems, notes


def fmt(units):
    return " ／ ".join(f"{' '.join(w)} [{r}]" for r, w in units)


def readings(toks):
    """文の可能な読みをすべて返す。各読みは (説明文字列, notes)。"""
    # 従属節(最初の1つ)の範囲を全通り試す
    for j, t in enumerate(toks):
        if t in SUBORD:
            kind = SUBORD[t]
            if t == "zea" and (j == 0 or not (toks[j - 1] in NOUNS)):
                return []
            ends = [k for k in range(j + 2, len(toks) + 1)]
            if "," in toks[j:]:
                ends = [toks.index(",", j)]
            out = []
            for k in ends:
                sub = toks[j + 1:k]
                rest = toks[k + 1:] if k < len(toks) and toks[k] == "," else toks[k:]
                su, sp, sn = parse_clause(sub, "rel" if t == "zea" else "comp")
                if sp:
                    continue
                if t == "zea":
                    main = toks[:j - 1] + [f"〔{toks[j - 1]}+zea節〕"] + rest
                else:
                    main = toks[:j] + [f"《{kind}》"] + rest
                for desc, notes in readings(main):
                    out.append((f"{desc}｜{kind}: {t} {fmt(su)}", notes + sn))
            return out
    # 等位接続詞: 節を結ぶ読み、ir は名詞を結ぶ読みも試す
    idx = [i for i, t in enumerate(toks) if t in COORD]
    if not idx:
        u, p, n = parse_clause(toks)
        return [] if p else [(fmt(u), n)]
    out = []
    for choice in itertools.product(*[(["clause", "noun"] if toks[i] == "ir" else ["clause"]) for i in idx]):
        t2 = list(toks); merged = []
        ok = True
        for i, c in sorted(zip(idx, choice), reverse=True):
            if c == "noun":
                if 0 < i < len(t2) - 1 and t2[i - 1] in NOUNS and t2[i + 1] in NOUNS:
                    t2[i - 1:i + 2] = [f"〔{t2[i - 1]} ir {t2[i + 1]}〕"]
                else:
                    ok = False
        if not ok:
            continue
        segs, cur, conj = [], [], []
        for t in t2:
            if t in COORD:
                segs.append(cur); conj.append(t); cur = []
            elif t != ",":
                cur.append(t)
        segs.append(cur)
        descs, notes, valid = [], [], True
        for s in segs:
            u, p, n = parse_clause(s)
            if p or not s:
                valid = False; break
            descs.append(fmt(u)); notes += n
        if valid:
            joined = descs[0]
            for c, d in zip(conj, descs[1:]):
                joined += f" ‖{c}‖ {d}"
            out.append((joined, notes))
    return out


# 規則が決まっていない、または意味が変わるため人の判断が要るもの(形の上では読める)
UNDEFINED = {
    "vak ais nok": "ais 句を別の名詞の直後に動かすと修飾先が変わる(対名詞修飾句は被修飾名詞と一体で動かす必要がある)",
}


def mk(label, constituents):
    s = " ".join(constituents) + "."
    rs = readings(tokenize(s))
    uniq = {}
    for d, n in rs:
        uniq.setdefault(d, n)
    notes = []
    if not uniq:
        toks = tokenize(s)
        status = "破綻"; roles = "読み取れない"
        if "zea" in toks:
            notes = ["zea 節の中に名詞の抜けがなく、不完全名詞節として読めない"]
        else:
            notes = parse_clause(toks)[1] or ["どの区切り方でも規則どおりに読めない"]
    elif len(uniq) == 1:
        (roles, n), = uniq.items()
        status = "要確認" if n else "OK"
        notes = list(dict.fromkeys(n))
    else:
        clean = [d for d, n in uniq.items() if not any(x.startswith("述語がない") for x in n)]
        roles = "\n".join(f"読み{i + 1}: {d}" for i, d in enumerate(uniq))
        if len(clean) == 1:
            status = "要確認"; notes = ["述語を省略したとみなす別の読みも成り立つ"]
        else:
            status = "破綻"; notes = [f"区切り方・修飾先によって {len(uniq)} 通りに読める"]
        for n in uniq.values():
            notes += [x for x in n if not x.startswith("述語がない")]
        notes = list(dict.fromkeys(notes))
    for key, why in UNDEFINED.items():
        if key in s and status == "OK":
            status = "要確認"; notes.append(why)
    return {"label": label, "sentence": s, "roles": roles, "status": status, "problems": notes}


rows_out = []


def add_section(key, title, note, rows):
    rows_out.append((key, title, note, rows))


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
        rows.append(mk(f"{name}・{order}", ([q] if q else []) + [w for _, w in perm]))
add_section("A", "他動詞文：意味の型 × 語順",
            "主格補語 vak・述語 paset・対格補語 an nek の3つを、6通りの並べ方すべてで組み合わせた。foa は慣例どおり文頭に置いた。否定 mic は述語の修飾部分なので、動詞の直後に置いた形で並べた。",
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

# C. 述語の組み立て(修飾部分の位置を含む)
rows = []
preds = [
    ("動詞のみ", ["paset"], []), ("動詞 i 動詞", ["cet i paset"], []),
    ("修飾部分を動詞の直後", ["paset graic"], []), ("修飾部分を補語の後ろ", ["paset"], ["graic"]),
    ("修飾部分を動詞より前", ["graic paset"], []),
    ("否定を補語の後ろ", ["paset"], ["mic"]),
    ("飾動形+否定", ["paset graic mic"], []), ("否定+飾動形", ["paset mic graic"], []),
    ("動詞 i 動詞+否定", ["cet i paset mic"], []), ("形容詞を修飾する形容詞", ["paset graic nokaic"], []),
]
for lab, p, tail in preds:
    for order_name, parts in [("SVO", [S] + p + [O] + tail), ("OVS", [O] + p + [S] + tail)]:
        rows.append(mk(f"{lab}・{order_name}", parts))
add_section("C", "述語の組み立て × 語順",
            "述語の動詞部分(動詞の連結)と修飾部分(飾動形の形容詞、否定 mic)を組み合わせ、修飾部分を動詞の直後・補語の後ろ・動詞の前に置いた。基本語順と逆の語順の両方で並べた。",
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
    ok = sum(r["status"] == "OK" for r in results)
    rows.append({"label": name, "sentence": " ".join(w for _, w in parts) + ".",
                 "roles": f"並べ方 {len(perms)} 通り中 {ok} 通りで役割が一通りに決まる",
                 "status": "OK" if ok == len(perms) else "破綻",
                 "problems": sorted({p for r in results for p in r["problems"]})})
add_section("D", "態 × すべての並べ方",
            "能動・受動・使役・受動使役のそれぞれで、必要な構成単位をすべての順に並べた(3つなら6通り、4つなら24通り)。",
            rows)

# E. コピュラと形容詞補語
rows = []
for lab, comp in [("補語に an を付けない", "fometok"), ("補語に an を付ける", "an fometok"),
                  ("形容詞終止形の補語", "graen")]:
    for perm in itertools.permutations([("S", "vak"), ("V", "zet"), ("C", comp)]):
        rows.append(mk(f"{lab}・{''.join(k for k, _ in perm)}", [w for _, w in perm]))
rows.append(mk("SVOC・形容詞補語のみ", ["nok", "gezset", "an vak", "kaven"]))
rows.append(mk("SVOC・形容詞補語+飾動形", ["nok", "gezset", "an vak", "kaven", "graic"]))
add_section("E", "コピュラ zet・形容詞補語 × 語順",
            "「私は学生だ」の補語を an なし・an あり・形容詞の3通りにし、6通りの並べ方と掛け合わせた。あわせて、SVOC 型の形容詞補語(nok gezset an vak kaven graic.)を確かめた。",
            rows)

# F. 斜格補語の位置と並び
rows = []
obl = [("向格", "aof vapenon"), ("奪格", "aoʃ kesp"), ("地格", "ap kesp"),
       ("具格", "ant foirsetek"), ("共格", "air suk"), ("因格", "ak suk")]
for name, ph in obl:
    base = [S, "set"] if name != "因格" else ["rof", "erpaset"]
    for pos in range(len(base) + 1):
        rows.append(mk(f"{name}・{pos + 1}番目", base[:pos] + [ph] + base[pos:]))
for a, b in itertools.permutations([("対格", "an nek"), ("地格", "ap nasp")]):
    rows.append(mk(f"{a[0]}→{b[0]}", [S, V, a[1], b[1]]))
add_section("F", "斜格補語 × 位置・並び",
            "自動詞文(因格は受動文)に斜格補語を1つ足し、置ける位置すべてに置いた。あわせて、補語を2つ並べたときの順序の入れ替えを確かめた。",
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

# H. 重文
rows = []
for c in ["ir", "ʃar", "ber", "dir", "zer"]:
    rows.append(mk(f"{c}・両節とも完全", ["vak paset an nek", c, "nok paset an rof"]))
rows.append(mk("ber・後の節で補語を省略", ["vak paset an nek", "ber", "nok paset mic"]))
rows.append(mk("ir・後ろが名詞1つ", ["vak paset an rof", "ir", "nek"]))
rows.append(mk("ir・主格補語どうし", ["vak", "ir", "suk", "paset an rof"]))
rows.append(mk("ir・対格補語の中", ["vak paset an rof", "ir", "an nek"]))
add_section("H", "重文 × 等位接続詞",
            "2つの節を5種類の等位接続詞で結んだ。あわせて、後ろの節で補語を省略した場合と、名詞どうしも結べる ir の読み分けを確かめた。",
            rows)

# I. 複文
rows = []
rows.append(mk("zea・節内の対格が抜け", ["vak paset an hek", "zea", "nok gekbat an"]))
rows.append(mk("zea・節内の主格が抜け", ["vak paset an hek", "zea", "paset an rof"]))
rows.append(mk("zea・節の後ろに補語が続く", ["vak paset an hek", "zea", "nok gekbat an", "ap nasp"]))
rows.append(mk("zea・節を , で閉じて補語が続く", ["vak paset an hek", "zea", "nok gekbat an,", "ap nasp"]))
rows.append(mk("zea・抜けがない", ["vak paset an hek", "zea", "nok gekbat an rof"]))
rows.append(mk("zua・引用補語", ["vak paset", "zua", "nok paset an rof"]))
rows.append(mk("aofa・節補語", ["vak paset an nek", "aofa", "nok paset mic"]))
rows.append(mk("aofa・節の後ろに補語が続く", ["vak set", "aofa", "nok paset", "ap nasp"]))
add_section("I", "複文 × 従位接続詞",
            "不完全名詞節 zea(節の中に抜けが1つ)、引用補語 zua、節補語 aofa で節を組み込んだ。従属節の終わりに印がないため、節の後ろに補語が続く場合の区切り方も確かめた。",
            rows)

# J. ゾヌス方言の最終項の倒置
rows = []
rows.append(mk("標準語", ["vak", "paset", "an nek"]))
rows.append(mk("最終項の倒置(ゾヌス方言)", ["vak", "paset", "nek an"]))
add_section("J", "ゾヌス方言の最終項の倒置",
            "Google ドキュメントのメモ「最終項の倒置 vak paset nek an.←ゾヌス方言」を、標準語の規則で読んだ場合を確かめた。",
            rows)


def esc(s):
    return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")


out = ["// verification/syntax_patterns.py が生成。手で編集しない", "#let sections = ("]
for key, title, note, rows in rows_out:
    out.append(f'  (key: "{key}", title: "{esc(title)}", note: "{esc(note)}", rows: (')
    for r in rows:
        out.append(f'    (label: "{esc(r["label"])}", sentence: "{esc(r["sentence"])}", roles: "{esc(r["roles"])}", '
                   f'status: "{r["status"]}", problems: "{esc("、".join(r["problems"]))}"),')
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
            if "\n" in r["roles"]:
                print("        " + r["roles"].replace("\n", "\n        "))
