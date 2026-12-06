// 構文パターンの掛け合わせ検証。表のデータは syntax_patterns.py が生成する syntax-patterns-data.typ
#import "syntax-patterns-data.typ": sections

#set document(title: "リュメウス語 構文パターン検証")
#set text(font: ("Noto Sans CJK JP", "Noto Sans"), lang: "ja", size: 9.5pt)
#set page(width: 21cm, height: 29.7cm, margin: (x: 1.4cm, y: 1.6cm),
  footer: context align(center, text(size: 8pt, fill: luma(110), counter(page).display())))
#set par(justify: true, leading: 0.8em)
#show table: set par(justify: false)
#set heading(numbering: none)
#show heading.where(level: 1): set text(size: 16pt)
#show heading.where(level: 2): it => { v(0.6em); text(size: 12pt, it); v(0.2em) }

#let status-color(s) = if s == "破綻" { rgb("#f3d3d3") } else if s == "要確認" { rgb("#f6ebc8") } else { white }
#let status-chip(s) = box(fill: if s == "OK" { luma(225) } else { status-color(s) }, radius: 50%,
  inset: (x: 0.55em, y: 0.2em), text(size: 8pt, s))

= リュメウス語 構文パターン検証

#text(size: 8.5pt, fill: luma(90))[2026/11/23 議事録の todo「あり得る構文パターンを全部掛け合わせる（破綻がないか検証するため）」への対応。規則は Google ドキュメント「リュメウス語文法書（仮）」の 2026/12/05 更新版による（前回は 11/08 版）。]

== 検証のやり方

文法書の規則から構文の要素（語順、意味の型、省略、述語の組み立て、態、補語の格、大属格、重文、複文）を取り出し、組み合わせを機械的に作った（全 #sections.map(s => s.rows.len()).sum() 通り）。それぞれの文について、語の形だけから構成単位の役割（主格補語・述語・対格補語など）を一通りに読み取れるかを判定した。従属節や等位接続詞を含む文は、区切り方をすべて試し、規則どおりに読める区切り方がいくつあるかを数えた。判定に使った規則は次のとおり。

- 前置詞（a- で始まる）が付いた名詞はその格の補語、前置詞のない名詞は主格補語。コピュラ zet は対格を要求する。
- 修飾語は修飾される語の後ろに付く。対名詞修飾句（ais 句など）は必ず被修飾名詞の直後に置く。否定 mien は否定したい語の直後に置く（動詞の後は mic、名詞の後は min）。
- 述語は動詞部分（動詞、または接続詞 i で結ばれた動詞）と修飾部分（飾動形 -ic の形容詞）からなる。修飾部分は補語を挟んで離れてもよいが、動詞部分より後ろに置く。
- 語順はある程度自由で、既知の構成単位は省略してよい。foa は文中のどこに置いてもよい。
- 重文は等位接続詞（ir ʃar ber dir zer）で節を結ぶ。ir は名詞どうしも結ぶ。複文は zea（節の中に名詞の抜けが1つ）・zua・aofa（抜けなし）で節を組み込む。

判定は3段階。#status-chip("OK") 役割が一通りに決まる。#status-chip("要確認") 形では読めるが、規則が決まっていない、または文脈が要る。#status-chip("破綻") 形だけでは役割が決まらない、または規則どおりに読めない。

== わかったこと

#let count(st) = sections.map(s => s.rows.filter(r => r.status == st).len()).sum()
全 #sections.map(s => s.rows.len()).sum() 通りのうち、OK #count("OK")、要確認 #count("要確認")、破綻 #count("破綻")。

*破綻（新しく見つかったもの）*
+ *従属節の終わりが形で示されない（表 I）。* zea・zua・aofa の節の後ろに補語や修飾部分が続くと、それが従属節に入るのか主節に入るのかで2通りに読める。例：「vak set aofa nok paset ap nasp.」の ap nasp は、どちらの節にも付けられる。終句終節符「,」で節を閉じれば一通りに決まる（「vak paset an hek zea nok gekbat an, ap nasp.」は OK）。「,」を必須にするかどうかの規定が要る。
+ *離れた修飾部分が、どの述語に付くか決まらない（表 I）。* 修飾部分は補語を挟んで離れてよいという規則（12/05 版で追加）のため、「vak paset an nek aofa nok paset mic.」の mic は主節の述語にも従属節の述語にも付けられる。
+ *ゾヌス方言の最終項の倒置（表 J）。* 「vak paset nek an.」は標準語の規則では、前置詞の後に名詞がなく、前置詞のない名詞が2つになる。方言として扱うなら、倒置の規則を別に書く必要がある。

*要確認*
+ *飾動形の形容詞が続くときの修飾先（表 C・E）。* 「paset graic mic」「paset graic nokaic」「gezset an vak kaven graic」で、後ろの形容詞が直前の形容詞を修飾するのか、動詞部分を修飾するのかが形で決まらない（「大いには食べない」か「大いに食べない」か、など）。
+ *ir の読み分け（表 H）。* 「vak paset an rof ir nek.」は名詞どうしの並列（魚とそれを食べる）とも、述語を省略した重文とも読める。「vak paset an rof ir an nek.」のように前置詞の付いた補語どうしを ir で結べるかも規則にない。
+ *ais 句を別の名詞の直後に動かすと、修飾先が変わる（表 G）。* 対名詞修飾句は被修飾名詞と一体で動かす必要がある。
+ *述語の省略（表 B）。* 「an nek.」のように述語のない文は、典型文を文脈で補えば叙述文として読める（文法書どおり）。

*前回（11/08 版）から解消したもの*
+ コピュラ zet の補語に an を付けない文（表 E の破綻6件）：12/05 版では例文がすべて「zet an …」に揃い、「コピュラは対格を要求」と一致した。an なしの文は規則上作れない文として残している。
+ ais 句を修飾先から離した文（表 G の破綻2件）：12/05 版で「対名詞修飾句は必ず被修飾名詞の直後に置く」と明記された。規則上作れない文として残している。
+ 否定 mic と飾動形の順序（前回の要確認）：修飾部分の規則が追加され、順序は修飾先の違いとして読めるようになった（上の要確認1に統合）。
+ 動詞の連結に対する mic の作用範囲（前回の要確認）：修飾部分は動詞部分を修飾すると明記されたため、「cet i paset mic」は動詞部分 cet i paset 全体の否定として一通りに読める（表 C で OK）。

*文法書の表記の食い違い（12/05 版でも残っているもの）*
+ 受動使役の接頭辞：本文は erge-、例は ger-（gerpasauket）。
+ 第5章の例 ergeapset ← paset で、paset に erge- を付けた形（ergepaset）になっていない。
+ nok（その人）に訳「それ」が付いている例が2つある（因格補語の例 nok erpaset ak vak、具格補語の例 paset an nok ant poʃ）。

*問題がなかったもの*：他動詞文の意味の型6通り×語順6通り（表 A）、態4種のすべての並べ方（表 D）、斜格補語6種をどの位置に置いた場合と補語の並びの入れ替え（表 F）、等位接続詞5種で完全な節を結んだ重文（表 H）は、すべて役割が一通りに決まった。

#for sec in sections {
  heading(level: 2, "表 " + sec.key + "　" + sec.title)
  text(size: 8.5pt, fill: luma(70), sec.note)
  v(0.3em)
  table(
    columns: (auto, 12em, 1fr, auto),
    stroke: 0.4pt + luma(200),
    inset: (x: 0.45em, y: 0.35em),
    fill: (x, y) => if y == 0 { luma(235) },
    table.header([*組み合わせ*], [*文*], [*読み取った役割 ／ 問題点*], [*判定*]),
    ..sec.rows.map(r => (
      table.cell(fill: status-color(r.status), text(size: 8.5pt, r.label)),
      table.cell(fill: status-color(r.status), r.sentence),
      table.cell(fill: status-color(r.status), {
        text(size: 8.5pt, r.roles.split("\n").join(linebreak()))
        if r.problems != "" { linebreak(); text(size: 8.5pt, weight: "bold", r.problems) }
      }),
      table.cell(fill: status-color(r.status), align(center, status-chip(r.status))),
    )).flatten(),
  )
}
