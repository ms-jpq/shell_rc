call cole#shebang()

call cole#import('import', '←')

syntax match elixirDo  "\s\zs\<do\>$" conceal cchar=⌈
syntax match elixirEnd "^\s*\zs\<end\>" conceal cchar=⌋

call cole#line('#!\@!', 0)
