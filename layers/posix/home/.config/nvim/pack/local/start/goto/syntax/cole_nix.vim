call cole#slash_star()

syntax match nixComment '#.*' contains=coleShebangHash,nixCommentEdge,nixReplResponse,nixTodo,@Spell

call cole#shebang(1)
syntax match nixCommentEdge '\%(^\s*\)\@<=#\ze!\@!' contained conceal cchar=│
syntax match nixReplResponse '\%(^\s*\)\@<=#\s*|' contained conceal cchar=┇
