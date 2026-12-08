call cole#slash_star('cComment')
call cole#line('//')

call cole#shebang()

syntax match cInclude '^\s*\zs#include\>' conceal cchar=↓
