"""rigshaders.py <pack> <pack_rig.pk3 to add to>: pass-through copies of the pack's own shaders (the rig's GLES is stricter than a PC's GL); test only"""
import zipfile,sys,re
z=zipfile.ZipFile(sys.argv[1]); k=0
with zipfile.ZipFile(sys.argv[2],'a',zipfile.ZIP_DEFLATED) as o:
    have=set(o.namelist())
    for n in z.namelist():
        l=n.replace('\\','/')
        if not re.search(r'\.(fp|frag|glsl)$',l,re.I): continue
        t=z.read(n).decode('latin-1')
        if re.search(r'\bSetupMaterial\b',t): b='void SetupMaterial(inout Material mat)\n{\n\tSetMaterialProps(mat, vTexCoord.st);\n}\n'
        elif re.search(r'\bProcessTexel\b',t): b='vec4 ProcessTexel()\n{\n\treturn getTexel(vTexCoord.st);\n}\n'
        elif re.search(r'\bvec4\s+Process\s*\(',t): b='vec4 Process(vec4 color)\n{\n\treturn getTexel(vTexCoord.st) * color;\n}\n'
        elif re.search(r'\bProcessMaterial\b',t): b='Material ProcessMaterial()\n{\n\tMaterial m;\n\tm.Base = getTexel(vTexCoord.st);\n\tm.Normal = ApplyNormalMap(vTexCoord.st);\n\treturn m;\n}\n'
        elif re.search(r'void\s+main\s*\(',t): b='void main()\n{\n\tFragColor = texture(InputTexture, TexCoord);\n}\n'
        else: print('?',n); continue
        if l in have: print('dup',l); continue
        o.writestr(l,b); k+=1
print(k,'shaders')
