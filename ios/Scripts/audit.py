"""Check a local musicdl source tree without importing or executing it."""
import ast, pathlib, sys, json
root = pathlib.Path(sys.argv[1]) / 'musicdl'
module = ast.parse((root/'__init__.py').read_text())
meta = {n.targets[0].id:ast.literal_eval(n.value) for n in module.body if isinstance(n,ast.Assign) and isinstance(n.targets[0],ast.Name) and isinstance(n.value,ast.Constant)}
if meta.get('__version__') != '2.14.2':
    raise SystemExit('Unexpected core version')
result = {'version':meta['__version__'],'license':meta['__license__'],'sources':{}}
paths = ['modules/sources/'+p+'.py' for p in ('netease','qq','kugou','kuwo','migu','base')]
paths += ['modules/sources/__init__.py','modules/utils/__init__.py','modules/__init__.py','musicdl.py']
for path in paths:
    tree = ast.parse((root/path).read_text(encoding='utf8'),filename=path)
    imports = set()
    for n in tree.body:
        if isinstance(n,ast.Import):
            imports.update(a.name.split('.')[0] for a in n.names)
        elif isinstance(n,ast.ImportFrom):
            imports.add('.'*n.level + (n.module or ''))
    result['sources'][path] = sorted(imports)
print(json.dumps(result,indent=2))
