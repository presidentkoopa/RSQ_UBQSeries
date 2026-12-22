import re
s=open('/home/claude/work/wintest/zscript.txt').read()
s=re.sub(r'if \(level.maptime >= 6 && mo\)\n\t\t\{.*?\n\t\t\}\n','',s,flags=re.S)
import os; os.makedirs('/home/claude/work/wt2',exist_ok=True); open('/home/claude/work/wt2/zscript.txt','w').write(s)
