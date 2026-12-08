syntax match nixComment '#.*' contains=nixShebangHash,nixShebangBang,nixCommentEdge,nixReplResponse,nixTodo,@Spell
syntax region nixComment start='/\*' end='\*/' keepend contains=nixBlockCommentOpen,nixBlockCommentEdge,nixBlockCommentClose,nixTodo,@Spell

syntax match nixShebangHash '^#\ze!' contained conceal cchar=‼
syntax match nixShebangBang '\(^#\)\@<=!' contained conceal cchar= 
syntax match nixCommentEdge '\%(^\s*\)\@<=#\ze!\@!' contained conceal cchar=│
syntax match nixReplResponse '\%(^\s*\)\@<=#\s*|' contained conceal cchar=┇

syntax match nixBlockCommentOpen '/\*' contained conceal cchar=┌
syntax match nixBlockCommentEdge '^\s*\zs\*/\@!' contained conceal cchar=│
syntax match nixBlockCommentClose '\*/' contained conceal cchar=└
