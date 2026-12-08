call cole#block('rubyDocumentation', '^=begin\ze\%(\s\|$\)', '^=end\ze\%(\s\|$\)', 'rubyTodo')

call cole#shebang()

call cole#import('require', '←')

syntax match rubyEnd "^\s*\zs\<end\>" conceal cchar=⌋

call cole#line('#!\@!', 0)
