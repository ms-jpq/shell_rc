call cole#shebang()

syntax match luaReq '\<require\>\ze\%([ \t]\+\|[ \t]*(\s*\)\%("[^"]*"\|\[\[.\{-}\]\]\)\%([ \t]*\|[ \t]*)\)\%(\-\-.*\)\?$' conceal cchar=←

syntax match luaThen "\%(^\|[ \t]\)\zs\<then\>$" conceal cchar=⌈
syntax match luaDo   "\%(^\|[ \t]\)\zs\<do\>$"   conceal cchar=⌈
syntax match luaEnd  "^[ \t]*\zs\<end\>"         conceal cchar=⌋

if !exists('b:current_syntax')
  syntax region coleLuaString start=+"+ skip=+\\.+ end=+"+
  syntax region coleLuaString start=+'+ skip=+\\.+ end=+'+
  syntax region coleLuaString start=+\[\z(=*\)\[+ end=+\]\z1\]+
endif
call cole#line('--\%(\[=*\[\)\@!')
call cole#brackets('luaComment', '--')
