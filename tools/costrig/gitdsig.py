# gitdsig.py <handler.zs>: Glow In The Dark's once-a-second look at its 45 settings: numbers, not text (structure lane 2026-12-21)
import sys
p=sys.argv[1]; s=open(p,encoding='latin-1',newline='').read(); nl='\r\n' if '\r\n' in s else '\n'; s=s.replace('\r\n','\n')
a='''		String s = "";
		for (int i = 0; i < NAMES.Size(); i++)
		{
			let c = RSQGD_CvKeep.Find(NAMES[i]);
			s = s .. (c ? c.GetString() : "?") .. " ";
		}
		return s;
	}
'''
b='''		// (structure lane 2026-12-21: two sums over the values, the settings found once a map. It built one long text of all 45,
		// each found by name, once a second: the largest single hitch of the series' scripts, on the same step of every second)
		if (sigCv.Size() != NAMES.Size())
		{
			sigCv.Clear();
			for (int i = 0; i < NAMES.Size(); i++) sigCv.Push(CVar.FindCVar(NAMES[i]));
		}
		int h1 = 17, h2 = 29;
		for (int i = 0; i < sigCv.Size(); i++)
		{
			let c = sigCv[i];
			int v = 0x7FFFFFF;      // (a setting that is not there)
			if (c) { v = c.GetInt(); v = v * 8191 + int((c.GetFloat() - v) * 4096.0); }      // the whole part and the rest: a seed is too large for one number of both
			h1 = h1 * 31 + v; h2 = (h2 ^ v) * 16777619 + i;
		}
		return String.Format("%d %d", h1, h2);
	}
	private transient Array<CVar> sigCv;
'''
if a in s: s=s.replace(a,b)
elif 'sigCv' not in s: raise SystemExit('gitdsig: the settings check reads differently')
open(p,'w',encoding='latin-1',newline='').write(s.replace('\n',nl)); print('gitdsig ok')
