call cole#slash_star(&l:filetype =~# '^typescript' ? 'typescriptComment' : 'javaScriptComment', 'coleBlockDoc', 'coleBlockInlineDoc', 'coleBlockInlineClose')
syntax match coleBlockDoc '\%(/\*\)\@<=\*/\@!' contained conceal cchar=┐
syntax match coleBlockInlineDoc '\%(/\*\)\@<=\*\ze.\{-}\*/' contained conceal cchar=─
syntax match coleBlockInlineClose '\%(/\*.\{-}\)\@<=\*/' contained conceal cchar=┘
call cole#line('//')

call cole#shebang()

syntax match jsFrom "\.\@<!\<from\>" conceal cchar=←
syntax match jsReq "\<require\ze\s*(" conceal cchar=←
call cole#import()
