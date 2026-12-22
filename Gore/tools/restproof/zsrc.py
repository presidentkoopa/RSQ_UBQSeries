import sys; sys.path.insert(0,'/home/claude/rsq_ubqseries/Gore/tools')
import re,zsread,decorate as D
_,fs=zsread.read(sys.argv[1],'X'); n=int(sys.argv[2]); W={w.lower() for w in sys.argv[3:]}
for fn,t in fs:
    for m in zsread.CLS.finditer(t):
        if m.group(2).lower() in W and m.group(4)=='{':
            j=D.match_brace(t,m.end()-1); print('##',fn); print(re.sub(r'\n\s*\n+','\n',re.sub(r'[ \t]+',' ',t[m.start():j+1]))[:n])
