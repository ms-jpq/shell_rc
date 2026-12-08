call cole#shebang()

call cole#import()
syntax match pyFromImport '\(from\s\+\S\+\s\+\)\@<=\<import\>' conceal cchar=↓
syntax match pyFrom '^\s*\zs\%(yield\_s\+\)\@<!\<from\>' conceal cchar=→

call cole#line('#!\@!', 0)
