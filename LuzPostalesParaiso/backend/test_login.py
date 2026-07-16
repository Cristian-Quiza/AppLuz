import urllib.request, json, sys

url='http://127.0.0.1:8000/api/v1/auth/login'
payload={'username':'admin','password':'password'}
req=urllib.request.Request(url, data=json.dumps(payload).encode('utf-8'), headers={'Content-Type':'application/json'})
try:
    resp=urllib.request.urlopen(req, timeout=10)
    print('STATUS', resp.getcode())
    print(resp.read().decode())
except Exception as e:
    if hasattr(e, 'code'):
        print('HTTP ERROR', e.code)
        try:
            print(e.read().decode())
        except Exception:
            print('No response body')
    else:
        print('ERROR', e)
    sys.exit(1)
