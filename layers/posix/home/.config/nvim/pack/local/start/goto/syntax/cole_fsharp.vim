call cole#shebang()

call cole#import('open')

call cole#block('fsComment', '(\*', '\*)', 'nested')
call cole#line('//')
if !exists('b:current_syntax')
  syntax region fsString start=+"+ skip=+\\.+ end=+"+
  syntax region fsVerbatimString start=+@"+ skip=+""+ end=+"+
  syntax region fsTripleString start=+"""+ end=+"""+
  highlight default link fsComment Comment
endif
