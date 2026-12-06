// 構文パターンの掛け合わせ検証。表のデータは syntax_patterns.py が生成する syntax-patterns-data.typ
#import "syntax-patterns-data.typ": sections

#set document(title: "リュメウス語 構文パターン検証")
#set text(font: ("Noto Sans CJK JP", "Noto Sans"), lang: "ja", size: 9.5pt)
#set page(width: 21cm, height: 29.7cm, margin: (x: 1.4cm, y: 1.6cm),
  footer: context align(center, text(size: 8pt, fill: luma(110), counter(page).display())))
#set par(justify: true, leading: 0.8em)
#set heading(numbering: none)
#show heading.where(level: 1): set text(size: 16pt)
#show heading.where(level: 2): it => { v(0.6em); text(size: 12pt, it); v(0.2em) }

#let status-color(s) = if s == "破綻" { rgb("#f3d3d3") } else if s == "要確認" { rgb("#f6ebc8") } else { white }
#let status-chip(s) = box(fill: if s == "OK" { luma(225) } else { status-color(s) }, radius: 50%,
  inset: (x: 0.55em, y: 0.2em), text(size: 8pt, s))

= リュメウス語 構文パターン検証

#text(size: 8.5pt, fill: luma(90))[2026/11/23 議事録の todo「あり得る構文パターンを全部掛け合わせる（破綻がないか検証するため）」への対応。規則は rymeusian.typ（Google ドキュメント準拠）による。]

== 検証のやり方

文法書の規則から構文の要素（語順、意味の型、省略、述語の組み立て、態、補語の格、大属格）を取り出し、組み合わせを機械的に作った（全 113 通り）。それぞれの文について、語の形だけから構成単位の役割（主格補語・述語・対格補語など）を一通りに読み取れるかを判定した。判定に使った規則は次のとおり。

- 前置詞（a- で始まる）が付いた名詞はその格の補語、前置詞のない名詞は主格補語。
- 修飾語は修飾される語の後ろに付く。否定 mien は否定したい語の直後に置く（動詞の後は mic、名詞の後は min）。
- 述語は、接続詞 i で結ばれた動詞と、それを修飾する形容詞（飾動形 -ic）からなる。
- 語順はある程度自由で、既知の構成単位は省略してよい。foa は文中のどこに置いてもよい。

判定は3段階。#status-chip("OK") 役割が一通りに決まる。#status-chip("要確認") 形では読めるが、規則が決まっていない、または文脈が要る。#status-chip("破綻") 形だけでは役割が決まらない。

== わかったこと

#let count(st) = sections.map(s => s.rows.filter(r => r.status == st).len()).sum()
全 113 通りのうち、OK #count("OK")、要確認 #count("要確認")、破綻 #count("破綻")。

*破綻*
+ *コピュラ zet の補語に an を付けないと、主格補語が決まらない（表 E）。* 「vak zet fometok.」は前置詞のない名詞が2つあり、語順を入れ替えると（fometok zet vak. など）どちらが主語か形で決まらない。an を付ければ6通りとも OK。第3章のメモ「※コピュラは対格を要求」と例1.2.1（nak zet an …）は an あり、例4.1.2・4.1.10・4.1.11（vak zet fometok. など）は an なしで、文法書の中でも揃っていない。
+ *大属格 ais の句を修飾先から離すと、修飾先がなくなる（表 G）。* 語順の自由は構成単位ごとの入れ替えで、ais 句は修飾先の名詞と一体で動かす必要がある。この制約は文法書に書かれていない。

*要確認*
+ *述語の中で、飾動形の形容詞と否定 mic が並ぶときの順序が決まっていない（表 C）。* paset graic mic と paset mic graic のどちらも規則に反しない。
+ *動詞の連結（cet i paset）に対する mic の作用範囲が決まっていない（表 C）。* 「cet i paset mic」が「食べられない」か「食べないことができる」か、また「cet mic i paset」と書けるかが規則にない。
+ *ais 句を別の名詞の直後に動かすと、修飾先が変わる（表 G）。* 形の上では読めるが意味が変わるため、上の ais の制約と合わせて規定が要る。
+ *述語の省略（表 B）。* 「an nek.」のように述語のない文は、典型文を文脈で補えば叙述文として読める（文法書どおり）。破綻ではないが、形だけでは感動文と区別できない。

*文法書の表記の食い違い（掛け合わせの途中で見つけたもの）*
+ 受動使役の接頭辞：本文は erge-、例4.2.13 は ger-（gerpasauket）。
+ 例5.1.4 は ergeapset ← paset で、paset に erge- を付けた形（ergepaset）になっていない。
+ 例4.1.9 は nok（その人）に訳「それは」が付いている。
+ foa の訳が例2.2.6 は「（疑問）」、例2.2.7 は「～（疑問）」。

*問題がなかったもの*：他動詞文の意味の型6通り×語順6通り（表 A）、態4種のすべての並べ方（表 D、能動・受動は各6通り、使役・受動使役は各24通り）、斜格補語6種をどの位置に置いた場合（表 F）は、すべて役割が一通りに決まった。

#for sec in sections {
  heading(level: 2, "表 " + sec.key + "　" + sec.title)
  text(size: 8.5pt, fill: luma(70), sec.note)
  v(0.3em)
  table(
    columns: (auto, auto, 1fr, auto),
    stroke: 0.4pt + luma(200),
    inset: (x: 0.45em, y: 0.35em),
    fill: (x, y) => if y == 0 { luma(235) },
    table.header([*組み合わせ*], [*文*], [*読み取った役割 ／ 問題点*], [*判定*]),
    ..sec.rows.map(r => (
      table.cell(fill: status-color(r.status), text(size: 8.5pt, r.label)),
      table.cell(fill: status-color(r.status), r.sentence),
      table.cell(fill: status-color(r.status), {
        text(size: 8.5pt, r.roles)
        if r.problems != "" { linebreak(); text(size: 8.5pt, weight: "bold", r.problems) }
      }),
      table.cell(fill: status-color(r.status), align(center, status-chip(r.status))),
    )).flatten(),
  )
}
