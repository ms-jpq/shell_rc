call cole#shebang()

call cole#import()

call cole#block('nimBlockComment', '#\[', '\]#', 'nested')
call cole#line('#\%(!\|\[\)\@!')
if !exists('b:current_syntax')
  syntax region nimString start=+"+ skip=+\\.+ end=+"+
  syntax region nimTripleString start=+"""+ end=+"""+
  highlight default link nimBlockComment Comment
endif
