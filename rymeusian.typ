#let rym-raw(body) = text(font: "rymeusian", size: 1.4em, body)

// 日本語文に埋め込むリュメウス文字は前後に半角スペースを入れて区切る。
// 対訳グリッド等、単独で組む場合は rym-raw をそのまま使う
#let rym(body) = [ #rym-raw(body) ]

// 例文の逐語訳(3段目の日本語)は括弧で囲まず、詰まって見えないよう本文より一回り小さく組む
#let gloss-size = 0.85em

// 前置詞(すべて a- から始まる)と疑問感動詞 foa は、逐語訳であることを明示するため
// 訳語の先頭に「～」を付す
#let tilde-words = ("an", "aof", "aoʃ", "ap", "ant", "air", "ak", "ais", "foa")

// 語の綴りに付けた約物の扱い。末尾の「,」は並列の区切りを表す目印で、組版では
// 文字として出さず縦線に置き換える(文末の「.」は意味を持つのでそのまま残す)
#let strip-comma(w) = if type(w) == str { w.trim(",", at: end) } else { w }
#let bare-word(w) = if type(w) == str { w.trim(",", at: end).trim(".", at: end) } else { w }

#let gloss(w, g) = {
  let g2 = if type(g) == str and tilde-words.contains(bare-word(w)) and not g.starts-with("～") {
    "～" + g
  } else {
    g
  }
  text(size: gloss-size, g2)
}

// 並列の区切りに使う縦線(列間の余白はセルの内側余白で取り、線が余白の中央に来るようにしている)。網掛け(luma(230))より少し濃い灰色
#let sep-stroke = 0.8pt + luma(190)

// 単語列の列間余白(片側ぶん)。縦線で区切る箇所は語と語・語と矢印の間より広く取り、最も間を離す
#let word-gap = 0.8em
#let sep-gap = 2em

// 単語列の各段の上下の内側余白(縦線が文字より少し上下にはみ出す長さ)
#let row-pad = 0.3em

// 単語列グリッドの列 x(全 n 列)の内側余白。breaks は縦線を引く列(その列の左側に線が来る)の一覧
#let col-inset(x, n, breaks, y) = (
  left: if x == 0 { 0pt } else if breaks.contains(x) { sep-gap } else { word-gap },
  right: if x == n - 1 { 0pt } else if breaks.contains(x + 1) { sep-gap } else { word-gap },
  y: y,
)

// 脚注への参照記号：`*` + 数字（上付き）。本文の脚注はすべて #footnote[...] で書き、
// ページ下部に自動配置させる（番号もここで自動採番される）
#set footnote(numbering: n => super(text(weight: "bold")[\*#n]))

// 例文表記：({章番号}.{節番号}.{例文番号})
#let ex(ch, sec, n) = "(例" + str(ch) + "." + str(sec) + "." + str(n) + ")"

// 例文の網掛けの左右ブロックの幅の比。右の完全和訳がどの例文でも改行されず、
// かつ左の単語列もはみ出さない比として、全例文の幅を実測して決めた(下の measuring を参照)
#let ex-ratio = (2fr, 1fr)

// 網掛けの内側余白(padding)と外側余白(margin)。文字から網掛けの縁までは ex-pad + row-pad。
// (ex-pad + row-pad) + ex-margin が本文1行分(文字の高さ 1em + 行間 0.85em)になるようにしている
#let ex-pad = 0.6em
#let ex-margin = 0.95em

// `typst query --input measure=1 rymeusian.typ "<ex-width>"` で各例文の左右の中身の自然幅を取り出せる
#let measuring = sys.inputs.at("measure", default: none) != none

// 例文の右ブロックで、訳の下に添える文法的な注記(「未然相+現在」など)。訳そのものではないので
// 行を分けて小さく灰色で組み、訳の1行を長くしないようにする
#let ex-note(body) = text(size: gloss-size, fill: luma(90))[（#body）]

#let ex-label(ch, sec, n) = pad(top: row-pad, ex(ch, sec, n))
#let ex-block(body) = block(width: 100%, above: ex-margin, below: ex-margin, body)

// 例文の背景：グレーの網掛け(長方形)、左右 ex-ratio の2ブロック構成、高さは揃える。
// 左ブロック：`(例x.x.x)` をぶら下げ番号にし、その右に基の例文（単語ごとのインターリニア
// グリッド：上からリュメウス文字表記(#rym[]で囲んだ純粋表記)・ラテン語形・逐語訳の
// 3段を1列にまとめ中央揃え）。右ブロック：日本語訳(文全体)のみ。
// 1つの例文番号内に複数組ある場合は example-box に直接、left-content/right-content を渡す
#let example-box(ch, sec, n, left-content, right-content) = ex-block({
  let right = pad(top: row-pad, right-content)
  if measuring {
    context [#metadata((
      id: ex(ch, sec, n),
      left: measure(grid(columns: (auto, auto), column-gutter: 0.8em, ex-label(ch, sec, n), left-content)).width,
      right: measure(right).width,
    )) <ex-width>]
  }
  grid(
    columns: ex-ratio,
    column-gutter: 0.6em,
    fill: luma(230),
    inset: ex-pad,
    grid(
      columns: (auto, 1fr),
      column-gutter: 0.8em,
      ex-label(ch, sec, n), left-content,
    ),
    right,
  )
})

// 右の完全和訳ブロックを持たない例文枠。5章の語の並び・派生の例などで使う
#let example-box1(ch, sec, n, left-content) = ex-block(block(
  width: 100%,
  fill: luma(230),
  inset: ex-pad,
  grid(
    columns: (auto, 1fr),
    column-gutter: 0.8em,
    ex-label(ch, sec, n), left-content,
  ),
))

// リュメウス文字表記・ラテン語形・逐語訳の3段スタック
#let stack3(w, g) = {
  let wd = strip-comma(w)
  align(center)[#rym-raw[#wd] \ #wd \ #gloss(w, g)]
}

// ..items は (word, gloss) のペアをフラットに並べたもの：w1, g1, w2, g2, ...
// 語の末尾が「,」のところが並列の切れ目で、「,」は出さずに縦線で区切る
#let wgrid(..items) = {
  let flat = items.pos()
  let cols = int(flat.len() / 2)
  let breaks = range(cols).filter(i => {
    let w = flat.at(i * 2)
    type(w) == str and w.ends-with(",")
  }).map(i => i + 1)
  grid(
    columns: (auto,) * cols,
    inset: (x, y) => col-inset(x, cols, breaks, row-pad),
    align: center,
    ..breaks.map(b => grid.vline(x: b, stroke: sep-stroke)),
    ..range(cols).map(i => stack3(flat.at(i * 2), flat.at(i * 2 + 1))),
  )
}

// 並列(語末の「,」)を含む例文は文ではないので、右の完全和訳ブロックを付けない
#let example(ch, sec, n, translation, ..items) = {
  let parallel = items.pos().any(w => type(w) == str and w.ends-with(","))
  if parallel { example-box1(ch, sec, n, wgrid(..items)) } else { example-box(ch, sec, n, wgrid(..items), translation) }
}
#let example1(ch, sec, n, ..items) = example-box1(ch, sec, n, wgrid(..items))

// 3段スタックの塊を囲む大きな括弧（中身の高さに合わせて伸びる）。
// 括弧の伸縮には数式の lr() を使うが、そのままでは中身まで数式用の書体になるので
// 本文の書体・サイズを明示して囲み直す
#let big-paren(body) = context {
  let (f, sz, w, st) = (text.font, text.size, text.weight, text.style)
  $lr(( #text(font: f, size: sz, weight: w, style: st, body) ))$
}

// 連続する語の塊を横に並べる。paren が true なら全体をひとつの大きな括弧で囲む
#let wrow(ws, paren: true) = {
  let row = grid(
    columns: (auto,) * ws.len(),
    column-gutter: 2 * word-gap,
    align: horizon,
    ..ws.map(p => stack3(p.at(0), p.at(1))),
  )
  if paren { big-paren(row) } else { row }
}

// 派生関係(← / →)や並列を挟んだ単語列。parts の各要素は (word, gloss) の配列か、
// "←" "→" のような矢印、あるいは並列の区切り ","。
// 連続する語の塊はまとめて1つの単位にし、矢印はそのまま残す。
// 大きな括弧で囲むのは派生の基になる語(← の右側・→ の左側)だけで、派生後の語は括弧を付けない。
// "," は文字としては出さず、網掛けより少し濃い灰色の縦線に置き換える
#let ichain(..parts) = {
  let items = ()
  let buf = ()
  for p in parts.pos() {
    if type(p) == array {
      buf.push(p)
    } else {
      if buf.len() > 0 { items.push(("group", buf)); buf = () }
      items.push(if p == "," { ("sep", none) } else { ("arrow", p) })
    }
  }
  if buf.len() > 0 { items.push(("group", buf)) }

  let cells = ()
  let breaks = ()
  for (i, it) in items.enumerate() {
    if it.at(0) == "sep" {
      breaks.push(cells.len())
    } else if it.at(0) == "group" {
      let prev = if i > 0 { items.at(i - 1) } else { none }
      let next = if i + 1 < items.len() { items.at(i + 1) } else { none }
      let base = (prev != none and prev.at(1) == "←") or (next != none and next.at(1) == "→")
      cells.push(wrow(it.at(1), paren: base))
    } else {
      cells.push(it.at(1))
    }
  }

  let row = grid(
    columns: (auto,) * cells.len(),
    inset: (x, y) => col-inset(x, cells.len(), breaks, row-pad),
    align: horizon,
    ..breaks.map(b => grid.vline(x: b, stroke: sep-stroke)),
    ..cells,
  )
  // 語数が多い例文は1行に収まらず括弧や区切り線が重なるので、はみ出す分だけ縮小する
  layout(space => {
    let w = measure(row).width
    if w > space.width {
      scale(row, x: space.width / w * 100%, y: space.width / w * 100%, reflow: true)
    } else {
      row
    }
  })
}

// 派生・並列の例文（右の完全和訳ブロックなし）
#let deriv(ch, sec, n, ..parts) = example-box1(ch, sec, n, ichain(..parts))

// 発音・音節・アクセントの例。rows の各要素は1語ぶんの行で、先頭が語の綴り、残りが
// 発音記号・読み・意味などの欄。綴りはリュメウス文字表記とラテン語形の2欄に分けて組む
#let pron-ex(ch, sec, n, ..rows) = {
  let rs = rows.pos()
  let cols = calc.max(..rs.map(r => r.len())) + 1
  example-box1(ch, sec, n, grid(
    columns: (auto,) * (cols - 1) + (1fr,),
    column-gutter: 1.5 * word-gap,
    inset: (y: row-pad),
    align: (x, y) => if x == cols - 1 { left + horizon } else { center + horizon },
    ..rs.map(r => {
      let cells = (rym-raw(r.at(0)), r.at(0)) + r.slice(1)
      cells + (none,) * (cols - cells.len())
    }).flatten(),
  ))
}

// 段落単位の例文。リュメウス文字表記・ラテン語形・日本語訳をこの順に縦に並べる。
// lines と translations は段落ごとの文字列の配列で、各段落の頭は2文字下げる
#let passage-ex(ch, sec, n, lines, translations) = example-box1(ch, sec, n, pad(top: row-pad, {
  set par(first-line-indent: (amount: 2em, all: true), justify: false)
  for l in lines { par(rym-raw(l)) }
  v(0.4em)
  for l in lines { par(l) }
  v(0.4em)
  for t in translations { par(t) }
}))

// 章名をページ上部に表示する。各章は必ず新しいページから始める
// (weak: true なので既にページ先頭にいる場合は空ページを挟まない)
#let chapter-name = state("chapter-name", [])
#show heading.where(level: 1): it => {
  pagebreak(weak: true)
  chapter-name.update(it.body)
  it
}

#set text(font: ("Noto Sans CJK JP"), lang: "ja", size: 10.5pt)
#set page(
  width: 21cm, height: 29.7cm, margin: (top: 1.8cm, bottom: 1.8cm, left: 1.2cm, right: 1.2cm),
  header: context {
    let ch = chapter-name.get()
    if ch != [] {
      set text(size: 9pt, fill: luma(100))
      align(right)[#ch]
      v(-0.3em)
      line(length: 100%, stroke: 0.5pt + luma(180))
    }
  },
)
#set par(justify: true, leading: 0.85em)
#set heading(numbering: none)
#align(center)[
  #text(size: 20pt, weight: "bold")[リュメウス語文法書]
]

#v(1em)

章立て案

序章 リュメウス語について \
  第1節 歴史 \
  第2節 言語変種(方言)

第一章 文字・発音 \
  第1節 文字 \
  第2節 発音

第二章 文構造 \
  第1節 文 (平叙文・疑問文・否定文・感動文の構造と語順) \
  第2節 複文・重文 \
  第3節 接続詞 (第一章のおさらい) \
  ※「節」「句」の違いや、文法格、関係詞、文法成分を注釈する

第三章 文の構成単位 \
  第1節 文成分 (主語・目的語と文法格) \
  第2節 節 (名詞節・形容詞節・副詞節) \
  第3節 句 (名詞句・形容詞句・副詞句)

第四章 単語(内容語中心) \
  第1節 名詞 \
  第2節 動詞 \
  第3節 形容詞 \
  第4節 数詞

第五章 形態素 \
  TBD: HALさんに考えてもらう

#line(length: 100%)

リンク

- リュメウス語単語・形態素リスト \
  - #link("https://docs.google.com/spreadsheets/d/1Rrzqg-ec1a37M0ioC7sm1S4CHlinUQGYoT-uIOzV-mY/edit?usp=sharing")[https://docs.google.com/spreadsheets/d/1Rrzqg-ec1a37M0ioC7sm1S4CHlinUQGYoT-uIOzV-mY/edit?usp=sharing] \
- 「人工言語作成者に50の質問」答えてみた: 新星戦史･閑話 \
  - #link("https://note.com/parallelscience/n/na05b1413fe76?sub_rt=share_sb")[https://note.com/parallelscience/n/na05b1413fe76?sub\_rt=share\_sb] \
- リュメウス語の制作経緯と設計方針: 新星戦史･閑話 \
  - #link("https://note.com/parallelscience/n/ne6a3689c62e1?sub_rt=share_sb")[https://note.com/parallelscience/n/ne6a3689c62e1?sub\_rt=share\_sb] \
- 新星戦史･閑話: リュメウス語\#1 \-音と表記- \
  - #link("https://note.com/parallelscience/n/n671b83c26ec7?sub_rt=share_sb")[https://note.com/parallelscience/n/n671b83c26ec7?sub\_rt=share\_sb] \
- 新星戦史･閑話: リュメウス語\#2 \-基礎名詞と文の構造- \
  - #link("https://note.com/parallelscience/n/n16973a742480?sub_rt=share_sb")[https://note.com/parallelscience/n/n16973a742480?sub\_rt=share\_sb] \
- 新星戦史･閑話: リュメウス語\#3 \-格変化と活用- \
  - #link("https://note.com/parallelscience/n/n3e0253c4d3dd?sub_rt=share_sb")[https://note.com/parallelscience/n/n3e0253c4d3dd?sub\_rt=share\_sb]

#line(length: 100%)

このへんからかいていくよ

進捗があるといいな

= 序章 リュメウス語について

== 第1節 概要と歴史

【現状】 \
　リュメウス語（リュメウス語: rymeusfent）は、カシュゼント銀河における主要な言語の一つである。フュルトール語族の中期フュルトール語派に属する人工言語であり、規則的な文法構造と比較的シンプルな発音・記述体系を特徴とする。主にリュメウス文字（フュルトール文字／リュメウス語アルファベット）で綴られる。

　主にフュルトール渦状腕中部近方および上内海の諸星域において広く話されており、その語圏の広がりは最も長いところで5000光年以上に及ぶ。渦状腕の主要国である新星(“リュメウス”)連邦のほか、ノドス星域（小リュメウス共和国）、ゲグラエント-シャッツデュネス星系などの上内海諸星邦では公用語に定められている。 \
　正確な統計は存在しないものの、銀河暦560年現在におけるリュメウス語の話者数は100億人のオーダーであると推計される。なおこのうちの半数以上はリュメウス語を母語としていない。一般にリュメウス語圏として把握される諸星域では、ほかにも多くの言語が話されており、リュメウス語はあくまで共通語・通商語・行政言語として機能している。

【歴史】 \
　リュメウス語の起源は、銀河暦4世紀（H.H.433-576）初頭のフュルトール渦状腕に遡る。当時、渦状腕の要部を支配していた天祝(“フュルトリオン”)連合国は第一公用語をディゼウス語（中期フュルトール語派）としつつも、その分権的な統治体制の影響もあって国内には複数の主要な言語・文化圏が入り乱れている状態だった。 \
　またこのころ、経済的な不均衡などを背景とした、外腕（渦状腕外方のヴァペノンやゾヌスといった諸星域）と天祝連合国本国との対立構造が徐々に表面化してきていた。 \
　そうした背景と時代的潮流は外腕諸星域の文化的自立の機運を高め、独自文化の「発明」を試みる各種の運動が勃興した。その一環として結成されたのが、国際有志組織である渦状腕言語政策研究会であった。研究会は銀河暦450年代に相次いで会議を開催し、ディゼウス語の標準語およびゾヌス星域方言などをベースに、複雑な文法要素を排した習得しやすい言語として「外腕(“ツァスポーシュ”)語」を設計した（のちに天祝連合国の介入を受けて「渦状腕新語(“ルュムフェント=ポーシュ”)」と改称）。これは当初さほどの拡散を見せなかったが、星間通商のための簡易ディゼウス語としての利便性が物流・貿易業界に着目され、徐々に浸透した。とくに当時の物流業界は「最先端の文化を他星域から持ち込む人々」であり、各星域の住人からカリスマ視されていたことがこれを後押しした。外腕語は流行の新しい言葉遣いとしての文脈で受容されていった。

　銀河暦500年代に入ると、外腕諸星域と連合国本国との対立は先鋭化の途をたどり、外腕戦争（第一次渦状腕戦争、H.H.535-540）が勃発した。ヴァペノンやゾヌスなどの諸星域は独立を成し遂げ、まもなく新星連邦を結成した。 \
　これと前後して、渦状腕言語政策研究会が再結集され、外腕語をさらに体系的に整理した人工言語「リュメウス語」が整備され、連邦の公用語として採用された。連邦は、諸言語の乱立によって混迷を極めた天祝連合国の内政状況を反面教師とし、連邦内の共通語をリュメウス語に一本化することを志向した。 \
　ディゼウス語・外腕語話者はごく短期間で容易にリュメウス語を習得できたし、そうでない人々には第二言語としてのリュメウス語教育の機会が与えられることになった。かくして共通・通商語としてのリュメウス語の立場が確立された。

== 第2節 言語変種（方言）

　リュメウス語には複数の方言が存在する。人工的に整備されたリュメウス語であるが、普及後の時代の流れ、隣接する言語圏との接触、ディゼウス語や外腕語の名残、各地でもとから使用されている言語の影響などを受け、発音・語彙・文法規則に多様な変質が生じている。

　本書が扱うのは、新星連邦内務省銀河公用語管理局が定めている「標準リュメウス語」であり、これはリュメウス語の最も基本的な変種とされる。連邦全域で教育されるほか、公式文書、各種放送、製品標記などにおいて標準リュメウス語による記述が義務付けられている。

　地域方言は大きく以下の4つに分類される。

- 【内方方言（ヴァペノン方言・ユベリアス方言など）】 \
  商工業の盛んな内方星域で主に話される。隣接するディゼウス語の影響を強く受けており、一部の音韻体系が標準リュメウス語と異なるほか、文法上の古い不規則変化が容認されているケースがある。 \
- 【中央方言（ゾヌス方言など）】 \
  新星連邦の政治・文化的中心星域で話される。特にゾヌス方言は話者数が最大であり、連邦内の若年層や文化活動における実質的な標準口語として浸透している。これはしばしば標準リュメウス語がくだけたものとして理解される。本書では必要に応じてゾヌス方言の表現も併記する。 \
- 【外方方言（イストリオン方言、エルゼルク方言など）】 \
  渦状腕外方の比較的牧歌的な星域で話される。外腕語の名残を強く持つほか、非フュルトール系の外腕諸語、オルメア語族諸語との接触の影響もあり、文法面で特徴的である。またオルメア語族諸語からの借用語が見られる。 \
- 【上内海方言】 \
  小規模商業国家が多数所在する上内海星域で主に話される。通商用語やオルメア語族諸語由来の借用語が非常に多く、語彙面で他方言と大きな違いがある。また一部文法が簡略化されているケースがある。

　また、データ量が限られる星間連絡の文脈では、リュメウス語を更に簡略化した簡易語が用いられることもあるが、業界によって文法・語彙が微妙に異なるうえ非常に流動的なので、本書では扱わない。


#figure(image("images/image1.png", width: 70%))


《改善案》 \
・地図-地理的配置がわかるようにしたい　わかりやすく作り直すと思われる \
・固有名詞のリュメウス語表記がほしい　脚注にする案 \
・系統関係の図がほしい　言語系統及び地理分布

・上内海諸星域名の例の挙げ方を再検討する \
・渦状腕内外の対立構造があった期間が長すぎる問題（銀河史）

#line(length: 100%)

#pagebreak()

= 第1章 文字・発音

　リュメウス語学習の準備段階として、まずリュメウス語の記述及び発音の規則について概観する。

== 第1節 文字と音素

　リュメウス語は主にリュメウス文字を用いて記述される。リュメウス文字は表音文字であり、リュメウス語の音素体系に合わせて母音字6種、子音字16種から構成されている。各文字が各音素に対応しているため、文字と音素を一気に紹介する。 \
　本書ではリュメウス文字のほか、ラテン文字を基礎とした便宜的な転写も併記するため、文字の対応をここで示しておく。

【凡例】

- 転写 \[発音記号\] 文字単体での読み方：解説

【母音字】 \
#box(baseline: 22%, image("images/image2.png", height: 0.95em))y　#box(baseline: 22%, image("images/image3.png", height: 0.95em))i　#box(baseline: 22%, image("images/image4.png", height: 0.95em))e　#box(baseline: 22%, image("images/image5.png", height: 0.95em))a　#box(baseline: 22%, image("images/image6.png", height: 0.95em))o　#box(baseline: 22%, image("images/image7.png", height: 0.95em))u

- y \[ y \] ユー：日本語の「イ」を発音する舌の位置のまま、唇を丸く突き出して発音する。「エ」「イ」「ユ」の中間のような音。（発音のルビを振る場合は便宜上「ユ」又は「ュ」を用いる。） \
- i \[ i \] イー：日本語の「イ」でよいが、yと間違われないようはっきり発音するとなお良い。 \
- e \[ e\~ɛ \] エー：日本語の「エ」でよい。 \
- a \[ a \] アー：日本語の「ア」でよい。 \
- o \[ o\~ɔ \] オー：日本語の「オ」でよいが、uやaと間違われないように、唇の丸め・突き出しを強くしてはっきり発音するとなお良い。 \
- u \[ u \] ウー：日本語の「ウ」と異なり、唇を丸く突き出して発音する｡（発音のルビを振る場合は便宜上「ウ」を用いる。）

【子音字】 \
#box(baseline: 22%, image("images/image8.png", height: 0.95em))p#box(baseline: 22%, image("images/image9.png", height: 0.95em))b#box(baseline: 22%, image("images/image10.png", height: 0.95em))t#box(baseline: 22%, image("images/image11.png", height: 0.95em))d#box(baseline: 22%, image("images/image12.png", height: 0.95em))k#box(baseline: 22%, image("images/image13.png", height: 0.95em))g#box(baseline: 22%, image("images/image14.png", height: 0.95em))h, #box(baseline: 22%, image("images/image15.png", height: 0.95em))f#box(baseline: 22%, image("images/image16.png", height: 0.95em))v#box(baseline: 22%, image("images/image17.png", height: 0.95em))s#box(baseline: 22%, image("images/image18.png", height: 0.95em))ʃ#box(baseline: 22%, image("images/image19.png", height: 0.95em))c, #box(baseline: 22%, image("images/image20.png", height: 0.95em))z#box(baseline: 22%, image("images/image21.png", height: 0.95em))m#box(baseline: 22%, image("images/image22.png", height: 0.95em))n#box(baseline: 22%, image("images/image23.png", height: 0.95em))r

- p \[ p \] ペー：日本語の「パ」行の子音と同じ。 \
- b \[ b \] ベー：日本語の「バ」行の子音と同じ。 \
- t \[ t \] テー：日本語の「タ」行の子音と同じ。 \
- d \[ d \] デー：日本語の「ダ」行の子音と同じ。 \
- k \[ k \] ケー：日本語の「カ」行の子音と同じ。 \
- g \[ g \] ゲー：日本語の「ガ」行の子音と同じ。 \
- h \[ ː, ʔ \] ッエーヒ：場合によって発音が3種類ある。 \
  - 直前に母音があるとき：\[ː\] 日本語の伸ばし棒「ー」と同じ。直前の母音を伸ばして発音する。 \
  - 直前に子音があるとき：\[ʔ\] 声帯を一度閉じてから解放する音。「ッア」と発するとき語頭につく、吐息を切断するような音である。 \
  - 語頭のとき：発音しない。 \
- f \[ f \] フェー：英語の f と同じで、上の前歯で下唇を軽くかむようにして発音する音。（日本語の「フ」の子音とは異なるが、発音のルビは便宜上「フ」で表記する。） \
- v \[ v \] ヴェー：英語の v と同じで、声を出しつつ f を発音した音。（発音のルビは便宜上「ヴ」で表記する。） \
- s \[ s, z \] ゼー：場合によって発音が2種類ある。 \
  - 直後に母音があるとき：\[z\]「ザ」行の子音と同じ発音をする。 \
  - それ以外：\[s\]「サ」行の子音と同じ発音をする。 \
- ʃ \[ ʃ \] シェー：日本語の「シャ」行の子音とほとんど同じ。 \
- c \[ ç \] ヒェー：日本語の「ヒ」の子音と同じ。（発音のルビは原則「ヒ」を用いるが、ce (ヒェ) が「ヘ」と転写される場合もある。） \
- z \[ t͡s \] ツェー：日本語の「ツ」の子音と同じ。 \
- m \[ m \] メー：日本語の「マ」行の子音と同じ。 \
- n \[ n \] ネー：日本語の「ナ」行の子音と同じ。-n「ン」で語が終わる場合でもしっかり舌先を上の前歯の裏につけて発音する。 \
- r \[ ɾ \] レー：日本語の「ラ」行の子音と同じ。

【数字】 \
本文字体系には数字もある。12進法であるから、Aは10進法の10、Bは10進法の11をさす。 \
#box(baseline: 22%, image("images/image24.png", height: 0.95em))1#box(baseline: 22%, image("images/image25.png", height: 0.95em))2#box(baseline: 22%, image("images/image26.png", height: 0.95em))3#box(baseline: 22%, image("images/image27.png", height: 0.95em))4#box(baseline: 22%, image("images/image28.png", height: 0.95em))5#box(baseline: 22%, image("images/image29.png", height: 0.95em))6#box(baseline: 22%, image("images/image30.png", height: 0.95em))7#box(baseline: 22%, image("images/image31.png", height: 0.95em))8#box(baseline: 22%, image("images/image32.png", height: 0.95em))9#box(baseline: 22%, image("images/image33.png", height: 0.95em))A#box(baseline: 22%, image("images/image34.png", height: 0.95em))B#box(baseline: 22%, image("images/image35.png", height: 0.95em))0

【補助記号】 \
補助的に使用される記号についても紹介しておく。 \
#box(baseline: 22%, image("images/image36.png", height: 0.95em))’　#box(baseline: 22%, image("images/image37.png", height: 0.95em)),　#box(baseline: 22%, image("images/image38.png", height: 0.95em))\.　#box(baseline: 22%, image("images/image39.png", height: 0.95em))\-　#box(baseline: 22%, image("images/image40.png", height: 0.95em))\(　#box(baseline: 22%, image("images/image41.png", height: 0.95em)))　#box(baseline: 22%, image("images/image42.png", height: 0.95em))\[　#box(baseline: 22%, image("images/image43.png", height: 0.95em))\]

- ‘：省略符。文脈上明らかなとき、単語内の一部文字を省略し、代わりに置く。 \
- ,：終句終節符。文中で必要に応じて置く。日本語の読点に近い。 \
- .：終文符。文の終わりに置く。 \
- \-：接語符。複合語を作るとき、元となる単語が長い場合に単語間に挟む。 \
- ()：小括弧。 \
- \[\]：大括弧。会話文であることの明示にも使う。

== 第2節 記述の規則

// 文章・段落・文とかの定義（段落は2文字下げる）＋分かち書きする＋一般的な例文の見た目をみせる

　リュメウス語の記述に関する規則を説明する。 \
　リュメウス語文は基本的に、左から右への横書きで記述される。単語と単語の間には、1文字分の空白を空ける。終句終節符の直後、終文符の直後にも1文字分の空白を開ける。 \
　終文符によって区切られる単語の集合を文と呼ぶ。文が集まって意味的なまとまりを構成したものを段落と呼び、段落の始まりは改行したうえで2文字分の空白を開けて示す。

#passage-ex(1, 2, 1,
  ("taput an nak.", "nak zet madentyf rymeus, zoi-madentyf zaofa madet masic an rymeusfent (fent nain). ergekbauvet ant vedent ais vedent- ir kaus-vedent."),
  ("これを見よ。", "これはリュメウス文字で、主にリュメウス語（この言語）を記述するための文字群である。音声学と数学の知見を用いて作られている。"),
)

== 第3節 発音の規則

// リュメウス語は原則として書かれた通りに読めばよい＋例外 #rym[\-tz] \[ts\], #rym[\-vf] \[f\], #rym[\-bp] \[p\], #rym[\-dt] \[t\], #rym[\-gk] \[k\], 同子音連続＋音節の定義→アクセント位置の説明

　リュメウス語の発音に関する規則を説明する。 \
　原則として、リュメウス語の単語は書かれたとおりに読まれる。すなわち、単語を構成する各文字を、第1節で紹介した各文字に対応する音で発音して連ねていけばよい。

#pron-ex(1, 3, 1,
  ("vak", "[vak]", "ヴァク", "私"),
  ("paset", "[pazet]", "パゼート", "食べる"),
)

【例外規則】 \
　ただし、いくつか例外的な規則がある。

◆例外1　tz \
tz \[ t͡s \]：日本語の「ツ」の子音、単独の「z」と同じように発音する。

#pron-ex(1, 3, 2,
  ("rotz", "[ɾot͡s]", "ローツ", "ローツ《電荷量の基礎単位名》"),
)

◆例外2　有声子音+無声子音 \
　有声子音の直後に、それに対応する無声子音が続いている場合、無声子音が単独でそこにある場合と同じように発音する。具体的にこの規則に該当するのは、以下の4種類のみである。

- vf \[ f \]：単独の「f」と同じように発音する。 \
- bp \[ p \]：単独の「p」と同じように発音する。 \
- dt \[ t \]：単独の「t」と同じように発音する。 \
- gk \[ k \]：単独の「k」と同じように発音する。

#pron-ex(1, 3, 3,
  ("ʃtarserdt", "[ʃtaɾseɾt]", "シュタールゼルト", "行進（古風な記法。一般的にはʃtarsert）"),
)

◆例外3　同子音の連続 \
　同じ子音字が連続する場合、その子音字が単独でそこにある場合と同じように発音する。

#pron-ex(1, 3, 4,
  ("geponetten", "[geponeten]", "ゲポーネテン", "人を迷わせるような"),
)

◆例外4　語末の有声子音 \
　単語末に有声子音がある場合、それに対応する無声子音として発音する。具体的にこの規則に該当するのは、語末が以下の4種類の場合のみである。

- b \[ p \]：「p」と同じように発音する。 \
- d \[ t \]：「t」と同じように発音する。 \
- g \[ k \]：「k」と同じように発音する。 \
- v \[ f \]：「f」と同じように発音する。

#pron-ex(1, 3, 5,
  ("haifnod", "[aifnot]", "アイフノート", "(人名・地名)"),
)

※ただしこの規則にはさらなる例外も存在する。(asʃt-)antev /ante/

【音節とアクセント】 \
　本項ではアクセントについて解説する。ただし標準リュメウス語にはアクセントの規定はない。したがってここでは、最も話者の多いゾヌス方言での慣例的なアクセントについて言及する。 \
　アクセントとは語中で最も強く発音する部分のことである。これは音節に対して指定されるため、まず音節を定義してからアクセントの設定位置について示す。

◆音節 \
　音節は、1つ以上の母音を含んだ音のまとまりであり、原則として母音字のすぐ後で区切れる。ただし次の例外がある。

- 語末の子音はその直前の母音と同じ音節を構成する。 \
- 二重母音（母音字が2つ連続したもの）は同一の音素を構成する。 \
- h は、長母音を構成している場合であっても、子音字として扱う。

#pron-ex(1, 3, 6,
  ("paset", "→", "pa.set", "食べる"),
  ("ʃtarsert", "→", "ʃta.rsert", "行進"),
  ("zoihok", "→", "zoi.hok", "人々"),
)

※「.」が音節の区切りを表示

◆アクセント \
　アクセントの位置は以下の規則に従って決定する。アクセントのある母音にはアクサンテギュ（´）を付して示す。

- 動詞：常に最後の音節に置かれる。 \
- それ以外の品詞： \
  - 接頭辞を含まない単語：最初の音節に置かれる。 \
  - 接頭辞を含む単語：接頭辞を除いた最初の音節に置かれる。

#pron-ex(1, 3, 7,
  ("paset", "→", "[pasét]", "パゼート", "食べる（動詞）"),
  ("ʃtarsert", "→", "[ʃtárserdt]", "シュタールゼルト", "行進"),
  ("zoihok", "→", "[zoi:ók]", "ツォイーオク", "人々（zoi-は複数を表す接頭辞）"),
)

= 第2章 文構造

== 第1節 文

// 平叙文・疑問文・否定文・感動文の構造と語順
// 4種の文がある。例文を与えるが文成分名で説明する。
// 疑問詞は軽く紹介し詳細は五章に送る

== 第2節 複文・重文

// 関係詞は軽く解説し例文を示す

== 第3節 接続詞 (第一章のおさらい)

  ※「節」「句」の違いや、文法格、関係詞、文法成分を注釈する

#line(length: 100%)

第3章 文の構成単位 \
  第1節 文成分 (主語・目的語と文法格の概念\<前+名の構成である\>) \
// 名詞は文中で様々な役割（格）を持ち得る。日本語では「～が」「～の」「～に」「～を」等の助詞を用いて表現されるものがそれである。 \
  第2節 節 (名詞節・形容詞節・副詞節) \
	// 関係詞 \<#rym[hek]\[物\] zea #rym[vak]\[私\] #rym[pasat]\[食べた\] #rym[an]\[を\]\> \<vak pasat an hek\> \
  第3節 句 (名詞句・形容詞句・副詞句)

// 命令文とその受動文

S get an S’ zua (S’)V’O’　\<\-\>　S’ erget zua S’V’O’ ak S \
S’ erget i V’O’ ak S（\@水京）

vak get an nok \[zua (nok) paset an rof nain\]. / nok erget ak vak \[zua (nok) paset an rof nain\]. \
\/ nok erget \[i paset an rof nain\], ak vak

// 移動構文とその受動文　元→[物]→先

　「与える」\*pafet \
元 pafet an 物 aof 先 \
先 erpafet an 物 ak/aoʃ 元 \
物 erpafet aof 先 ak/aoʃ 元 \
　「奪う」\*dacet \
先 dacet an 物 aoʃ 元 \
元 erdacet an 物 ak/aof 先 \
物 erdacet aoʃ 元 ak/aof 先 \
　「行く」\*set \
物 set aoʃ 元 aof 先

↑　与える pafet =「得させる」とすると命令文と所掌範囲が被るのでは？←この辺の語彙を独立にするのか派生語にするのか決めないと例文にも使えないぜ

#line(length: 100%)

= 第4章 単語（内容語中心）

== 第1節 名詞

　名詞は物・こと・概念などの名称を表す語である。活用はしないが、前置詞や接尾辞と組み合わせて使うことで様々な意味や役割を表現することができる。 \
　性・数による形の違いはない。特に複数であることを明示したいときは、接頭辞 #rym[zoi-] を付す。 \
	#example(4, 1, 1, [それ、それら], "nek,", "それ", "zoinek", "それら")

【前置詞による格変化】 \
　3章1節などで、リュメウス語の文法格の概念について扱った。前述のとおり、格の変化は原則前置詞を用いて行う。前置詞は全て #rym[a-] から始まる。

◆主格 \
前置詞を付さない。日本語の「～が」にあたり、文中で主語であることを示す。 \
#example(4, 1, 2, [私は学生だ。], "vak", "私", "zet", "だ", "fometok.", "学生")

◆対格 \
前置詞 an を用いる。日本語の「～を」にあたり、目的語であることを示す。 \
#example(4, 1, 3, [私はそれを食べる。], "vak", "私", "paset", "食べる", "an", "を", "nek.", "それ")

◆向格 \
前置詞 aof を用いる。日本語の「～へ･に」、英語の「to, for」にあたる。目的点や向かう方向を示す。 \
#example(4, 1, 4, [彼はヴァペノンへ行く。], "nok", "彼は", "set", "行く", "aof", "へ", "vapenon.", "ヴァペノン")

◆奪格 \
前置詞 aoʃ を用いる。日本語の「～から」、英語の「from」にあたる。出発点や来た方向を示す。 \
#example(4, 1, 5, [彼はゾヌスから来た。], "nok", "彼は", "sat", "行った", "aoʃ", "から", "sonus.", "ゾヌス")

◆地格 \
前置詞 ap を用いる。日本語の「～で･に」、英語の「at, on, in」にあたる。場所や時刻などを示す。 \
#example(4, 1, 6, [あなたはリュメウスにいるか？], "suk", "あなたは", "zet", "いる", "ap", "で", "rymeus", "リュメウス", "foa.", "か？")

◆具格 \
前置詞 ant を用いる。日本語の「～で」、英語の「by」にあたる。手段を示す。 \
#example(4, 1, 7, [私は宇宙船で行く。], "vak", "私", "set", "行く", "ant", "で", "foirsetek.", "宇宙船")

◆共格 \
前置詞 air を用いる。日本語「～と」、英語「with」にあたる。随伴者や付帯する条件等を示す。 \
#example(4, 1, 8, [私はあなたと一緒に行く。], "vak", "私は", "set", "行く", "air", "と", "suk.", "あなた")

◆因格 \
前置詞 ak を用いる。日本語の「～によって」、英語の「by」にあたる。受動文において、意味上の主語を示す。 \
#example(4, 1, 9, [それは私によって食べられる。], "nok", "それ", "erpaset", "食べられる", "ak", "によって", "vak.", "私")

◆大属格 \
前置詞 ais を用いる。日本語の「～の」、英語の「of」にあたる。所有や名詞どうしの修飾を示す。 \
#example(4, 1, 10, [これは彼の宇宙船だ。], "nak", "これは", "zet", "だ", "foirsetek", "宇宙船", "ais", "の", "nok.", "彼")

【その他の変化】 \
　前項で「大属格」を紹介したが、それとは別に「小属格」というものもある。また、これは格変化ではないが、所有代名詞（「～のもの」という表現）もある。これらは名詞の語末に接尾辞をつけることで表現する。

◆小属格 \
接尾辞 #rym[\-is] を用いる。日本語の「～の」にあたる。#footnote[大属格と小属格の使い分け：本質的な機能は変わらないため、単体で使うときはどちらを使ってもよいが、大属格の方がやや所有者側（ais の後の名詞）が強調される。大小属格の存在は、「～の」にあたる表現を2回以上繰り返して用いるときに、その修飾関係を明示するのに役立つ。
#example(4, 1, 13, [私の友人の家], "taʃent", "家", "ais", "の", "gok", "友人", "vakis", "私の")
小属格で先に「私」と「友人」をつなげることで、「〈私の友人〉の〈家〉」という修飾構造であることを明示できる。]#footnote[ゾヌス方言・人称代名詞の小属格：人称代名詞 vak, suk, nok の小属格系は当然 vakis, sukis, nokis だが、慣例的には中間のkを脱落させた vais, suis, nois という形も許容される。] \
#example(4, 1, 11, [これは彼の宇宙船だ。], "nak", "これは", "zet", "だ", "foirsetek", "宇宙船", "nokis.", "彼の")

◆所有代名詞 \
接尾辞 #rym[\-es] を用いる。「～のもの」という表現。これはただの名詞なので、前置詞や小属格接尾辞と併用できる。 \
#example(4, 1, 12, [彼は私のものを食べた。], "nok", "彼は", "pasat", "食べた", "an", "を", "vakes.", "私のもの")

== 第2節 動詞

　動詞は物の動作などを表す語で、リュメウス語文の中核をなす。すべて規則動詞で、性・数による活用の違いはない。

【時制】 \
　動詞の基本形は #rym[\-et] で終わる。この #rym[\-et] の部分を変更することによって、その動詞の示す動作がいつ行われるのか（過去・現在・未来）を表す。また命令を表すこともできる。

◆現在形（基本形） \
#rym[\-et] で終わる。現在の出来事であることを示す。 \
#example(4, 2, 1, [私はそれを食べる。], "vak", "私", "paset", "食べる", "an", "を", "nek.", "それ")

◆過去形 \
#rym[\-at] で終わる。過去の出来事であることを示す。 \
#example(4, 2, 2, [私はそれを食べた。], "vak", "私", "pasat", "食べた", "an", "を", "nek.", "それ")

◆未来形 \
#rym[\-it] で終わる。未来の予定、確度の高い予想であることを示す。 \
#example(4, 2, 3, [私はそれを食べるだろう。], "vak", "私", "pasit", "食べるだろう", "an", "を", "nek.", "それ")

◆命令形 \
#rym[\-ut] で終わる。他者に命じるときに使う。 \
#example(4, 2, 4, [あなたはそれを食べよ。], "suk", "あなた", "pasut", "食べよ", "an", "を", "nek.", "それ") \
// くだけたゾヌス方言では #rym[\-ut] を省略符に置き換えるのも許容

【相】 \
　必要に応じ、時制を示す語末 #rym[\-et]/at/it/ut の直前に接尾辞を挿入することで、相（動作の変化の局面や状態）を表現できる。

◆未然相 \
接尾辞 #rym[\-auk-] を用いる。起こりそうなことを示す。 \
#example(4, 2, 5, [食べそうだ \ #ex-note[未然相+現在]], "pasauket", "食べそうだ")

◆起動相 \
接尾辞 #rym[\-aud-] を用いる。始まることを示す。 \
#example(4, 2, 6, [食べ始めた \ #ex-note[起動相+過去]], "pasaudat", "食べ始めた")

◆継続相 \
接尾辞 #rym[\-auz-] を用いる。継続中であることを示す。 \
#example(4, 2, 7, [(今)食べている \ #ex-note[継続相+現在]], "pasauzet", "(今)食べている")

◆終了相 \
接尾辞 #rym[\-aub-] を用いる。終わることを示す。 \
#example(4, 2, 8, [食べ終わるだろう \ #ex-note[終了相+未来]], "pasaubit", "食べ終わるだろう")

◆完了相 \
接尾辞 #rym[\-auv-] を用いる。完了していることを示す。 \
#example(4, 2, 9, [食べ終わっていた \ #ex-note[完了相+過去]], "pasauvat", "食べ終わっていた")

◆反復相 \
接尾辞 #rym[\-aut-] を用いる。習慣的に行うことを示す。 \
#example(4, 2, 10, [(毎日等)食べている \ #ex-note[反復相+現在]], "pasautet", "(毎日等)食べている")

【態】 \
能動態と受動態などのように、文の視点を変えるときは、接頭辞を用いて表現する。

◆受動態 \
接頭辞 #rym[er-] を用いる。他者によって行動を受けることを示す。「～によって」は因格で表す。 \
#example(4, 2, 11, [(今)Aによって食べられている \ #ex-note[受動+継続+現在]], "erpasauzet", "(今)食べられている", "ak", "によって", "A", "A")

◆使役態#footnote[接頭辞 #rym[ge-] には、使役態のほかに自動詞を他動詞化するという機能もある。
#example-box(4, 2, 14, [
  #ichain(("tadet", "変わる"), "→", ("getadet an A", "Aを変える")) \
  #ichain(("varet", "燃える"), "→", ("gevaret an A", "Aを燃やす"))
])[「変わる」→「Aを変える」 \ 「燃える」→「Aを燃やす」]] \
接頭辞 #rym[ge-] を用いる。他者に命じることを示す。命令対象は向格で示す。 \
#example(4, 2, 12, [AにBを食べさせた \ #ex-note[使役+過去]], "gepasat", "食べさせた", "aof", "に", "A", "A", "an", "を", "B", "B")

◆受動使役態#footnote[受動使役態のとき、命令者は対格ではなく奪格で示すが、これは使役態において命令対象を向格で示すのと対応させるためである（向格と奪格は意味上のペアである）。ただし日常会話レベルでは対格で示すことも許容される。] \
接頭辞 #rym[er-] と #rym[ge-] を組み合わせて、#rym[erge-] として用いる。他者に命じられることを示す。命令者は奪格で示す。 \
#example(4, 2, 13, [AにBを食べさせられそうだ \ #ex-note[受使+未然+現在]], "gerpasauket", "食べさせられそうだ", "aoʃ", "から", "A", "A", "an", "を", "B", "B")

== 第3節 形容詞

　形容詞は物の状態や性質を表す語で、基本形（終止形）は #rym[\-en] で終わる。すべて規則変化する形容詞で、性・数による活用の違いはない。形容詞には3種類の活用形があり、この語末の部分を変えることでそれぞれの形をとる。

◆終止形 \
#rym[\-en] で終わる。基本の形。 \
#example(4, 3, 1, [これは大きい。], "nak", "これ", "zet", "だ", "graen.", "大きい")

◆飾名形 \
#rym[\-in] で終わる。名詞を修飾するときの形。 \
#example(4, 3, 2, [彼は大きな魚を食べる。], "nok", "彼", "paset", "食べる", "an", "を", "rof", "魚", "grain.", "大きな")

◆飾動形 \
#rym[\-ic] で終わる。名詞以外（動詞・形容詞）を修飾するときの形。 \
#example(4, 3, 3, [彼は大いに食べる。], "nok", "彼", "paset", "食べる", "graic.", "大いに")

== 第4節 数詞

// 数字　基数及び序数→算術詞の扱い→単位というか助数詞というか　変化形と意味を対応させる。形容詞ぐらいの分量でもいい

#line(length: 100%)

= 第5章 形態素

// 既出のものも含めてすべて紹介しなおす

　形態素は単語の構成要素であり、意味を付加したり、品詞を変更したりする役割がある。本書のここまでの部分で紹介されているものもいくつかあるが、本章では改めて概観する。

// 場合に応じて省略されたり一部改変されて使われているものがあるって話

== 第1節 接頭辞

　接頭辞は、形態素のうち単語の先頭につけるものである。

【機能語を構成する接頭辞】

- #rym[a-]：前置詞であることを表示する。 \
  #example1(5, 1, 1, "an,", "を", "aof,", "へ", "ant", "で") \
- #rym[ze-]：

【動詞を構成する接頭辞】

- #rym[er-]：動詞に付加され、その動詞を受動態にする。

  #deriv(5, 1, 2, ("erpaset", "食べられる"), "←", ("paset", "食べる"))

- #rym[ge-]：自動詞に付加され、その動詞を他動詞にする。また、他動詞に付加され、その動詞を使役態にする。

  #deriv(5, 1, 3, ("gebufet", "止める"), "←", ("bufet", "止まる"))

- #rym[erge-]：#rym[er-] と #rym[ge-] の組み合わせ。動詞に付加され、その動詞を受動使役の形にする。

  #deriv(5, 1, 4, ("ergeapset", "食べさせられる"), "←", ("paset", "食べる"))

- #rym[tic-]：動詞に付加され、その示す行動をもう一度行う、反復するといった意味を与える。

  例：


【その他の接頭辞】  // つけられる品詞すべてについて例を示す

- #rym[ʃa-]：肯定的な意味が付加される。 \
  	#example1(5, 1, 5, "ʃan,", "はい", "ʃaiʃ", "昼間") \
- #rym[mi-]：否定的な意味が付加される。特に動詞、形容詞に付加され、その意味を否定する。

  #deriv(5, 1, 6, ("min", "いいえ"), ",", ("mizet", "～ではない"), "←", ("zet", "～だ"), ",", ("migraen", "大きくない"), "←", ("graen", "大きい"))

- #rym[be-]：逆の意味が付加される。特に形容詞に付加され、逆の意味の形容詞を作る。 \
  	#deriv(5, 1, 7, ("beiʃ", "夜間"), ",", ("begraen", "小さい"), "←", ("graen", "大きい")) \
- #rym[h-]：形式的な名詞や不定の名詞であることを示す。

  #example1(5, 1, 8, "hek,", "物", "hok", "人")

- #rym[n-]：特定の対象を示す名詞であることを示す。

  #example1(5, 1, 9, "nek,", "それ", "nok", "その人")

  - #rym[na-]：特定の対象が近い場合に使用する。

    #example1(5, 1, 10, "nak,", "これ/この人", "naek,", "これ", "naok", "この人")

  - #rym[ny-]：特定の対象が遠い場合に使用する。

    #example1(5, 1, 11, "nyk,", "あれ/あの人", "nyek,", "あれ", "nyok", "あの人")

- #rym[dr-]：疑問詞であることを示す。

  #deriv(5, 1, 12, ("drek", "何"), "←", ("-ek", "物"), ",", ("dren", "どのような"), "←", ("-en", "形容詞化語尾"), ",", ("draoʃa", "なぜ"), "←", ("aoʃa", "～だから"))

- #rym[ky-]：名詞に付加され、男性であることを示す。

  #deriv(5, 1, 13, ("kynok", "彼"), "←", ("nok", "その人"))

- #rym[my-]：名詞に付加され、女性であることを示す。

  #deriv(5, 1, 14, ("mynok", "彼女"), "←", ("nok", "その人"))

- #rym[gra-]：名詞に付加され、大きいことや大きさに関連することを示す。また動詞や形容詞に付加され、その示す意味を強める。

  #deriv(5, 1, 15, ("grapet", "～に違いない(強い推量)"), "←", ("pet", "～だろう(推量)"))

- #rym[fry-]：名詞に付加され、小さいことを示す。また動詞や形容詞に付加され、その示す意味を強める。

  #deriv(5, 1, 16, ("frypet", "～かもしれない(弱い推量)"), "←", ("pet", "～だろう(推量)"))

- #rym[zoi-]：名詞に付加され、その示す対象が複数であることを殊更に強調する。

  #deriv(5, 1, 17, ("zoihok", "人々"), "←", ("hok", "人"))

- #rym[vy-]：時間的・空間的に隣接していることを示す。

  #deriv(5, 1, 18, ("vyfikt", "直後/次"), "←", ("fikt", "後"))

== 第2節 接尾辞

　接尾辞は、形態素のうち単語の末尾につけるものである。

【機能語を構成する接尾辞】

- #rym[\-a]：機能語、とりわけ従位接続詞や関係詞などであることを示す。

  #example(5, 2, 1, [～ということ], "zua", "～ということ")

- #rym[\-r]：等位接続詞であることを示す。

  #example1(5, 2, 2, "ir,", "そして", "zer", "すなわち")

【名詞を構成する接尾辞】

- #rym[\-k]：名詞であることを示す。

  #example(5, 2, 3, [私], "vak", "私")

  - #rym[\-enk]：形容詞終止形 #rym[\-en] と #rym[\-k] の組み合わせ。形容詞が示す性質を名詞化する。

    #deriv(5, 2, 4, ("graenk", "大きさ"), "←", ("graen", "大きい"))

  - #rym[\-ink]：形容詞飾名形 #rym[\-in] と #rym[\-k] の組み合わせ。形容詞が示す性質をもつ物を示す。

    #deriv(5, 2, 5, ("graink", "大きいもの"), "←", ("graen", "大きい"))

- #rym[\-is]：名詞に付加され、小属格であることを示す。

  #example(5, 2, 6, [私の～], "vakis", "私の～")

- #rym[\-es]：名詞に付加され、所有代名詞であることを示す。

  #example(5, 2, 7, [私のもの], "vakes", "私のもの")

- #rym[\-ek]：物（人物以外の名詞）であることを示す。また、動詞に付加され、それを行うための道具などであることを示す。

  #deriv(5, 2, 8, ("pasetek", "食器"), "←", ("paset", "食べる"), ",", ("setek", "船/乗り物"), "←", ("set", "行く"))

- #rym[\-ok]：人物であることを示す。また、動詞に付加され、それを行う人物であることを示す。 \
- #rym[\-esp]：場所（空間点またはある程度の広さを持った範囲）であることを示す。 \
- #rym[\-iʃ]：時刻（時間軸上の点またはある程度の長さを持った範囲）であること示す。 \
- #rym[\-zoif]：名詞に付加され、その示す物からなる集合体であることを示す。また動詞や形容詞に付加され、その示す行動をする・性質をもつ集合体であることを示す。 \
- #rym[\-yf]：名詞に付加され、その示す物を構成する要素であることを示す。動詞形容詞

- #rym[\-zuʃent] \
- #rym[\-fent] \
- #rym[\-vedent] \
- #rym[\-ius] \
- #rym[\-aus]/-eus/-eon/-aon/-uks/-am… \
- #rym[\-rt]：動詞の最後の #rym[\-t] を消去して付加され、動詞が示す行動を名詞化する。

  #deriv(5, 2, 9, ("pasert", "食事/食べること"), "←", ("paset", "食べる"))

- #rym[\-nt]：動詞の最後の #rym[\-t] を消去して付加され、動詞が示す行動の対象（対格によって表示される対象）を示す。

  #deriv(5, 2, 10, ("pasent", "食べ物"), "←", ("paset", "食べる"))

【動詞を構成する接尾辞】

- #rym[\-it]：動詞の未来形であることを示す。

  #example(5, 2, 11, [食べるだろう], "pasit", "食べるだろう")

- #rym[\-et] \
- #rym[\-at] \
- #rym[\-ut] \
- #rym[\-auk-] \
- #rym[\-aud-] \
- #rym[\-auz-] \
- #rym[\-aub] \
- #rym[\-auv-] \
- #rym[\-aut-]

【形容詞を構成する接尾辞】

- #rym[\-en]：形容詞の終止形であることを示す。

  #example(5, 2, 12, [大きい], "graen", "大きい")

- #rym[\-in]：形容詞の飾名形であることを示す。

  #example(5, 2, 13, [大きな], "grain", "大きな")

- #rym[\-ic]：形容詞の飾動形であることを示す。

  #example(5, 2, 14, [大いに], "graic", "大いに")

- #rym[\-aen], #rym[\-ain], #rym[\-aic]：名詞または動詞に付加され、「まるでそのようである」という示す形容詞を作る。

  #deriv(5, 2, 15, ("cepenk", "速さ"), ("kaʃain", "光のような"), "←", ("kaʃ", "光"), ",", ("cepenk", "速さ"), ("sapetain", "歩くような"), "←", ("sapet", "歩く"))

- #rym[\-ren], #rym[\-rin], #rym[\-ric]：動詞に付加され、「そうするに値する」という形容詞を作る。

  #deriv(5, 2, 16, ("tapetren", "見るに値する"), "←", ("tapet", "見る"))

- #rym[\-ten], #rym[\-tin], #rym[\-tic]：動詞に付加され、「そうする傾向にある」という形容詞を作る。

  #deriv(5, 2, 17, ("varetten", "燃えやすい"), "←", ("varet", "燃える"))

- #rym[\-cen], #rym[\-tin], #rym[\-tic]：動詞に付加され、「そうすることができる」という形容詞を作る。

  #deriv(5, 2, 18, ("pasetcen", "食べられる"), "←", ("paset", "食べる"))

#line(length: 100%)

総復習的なもの











































