set -eux
P=1025466915061
PROVIDER="//iam.googleapis.com/projects/$P/locations/global/workloadIdentityPools/cs-pool/providers/attestation-verifier"
PK='[2,43,153,135,16,164,128,246,31,105,144,141,235,113,240,40,72,40,212,171,148,118,45,99,172,135,113,192,0,110,27,133,175]'
UUID=$(cat /proc/sys/kernel/random/uuid)
curl -s -X POST https://tee.self.xyz/ -H "content-type: application/json" \
  -d "{\"jsonrpc\":\"2.0\",\"method\":\"openpassport_hello\",\"params\":{\"user_pubkey\":$PK,\"uuid\":\"$UUID\"},\"id\":1}" > /tmp/hello.json
python3 -c "
import json,base64,re,sys
d=json.load(open('/tmp/hello.json'))
att=bytes(d['result']['attestation'])
open('/tmp/att.bin','wb').write(att)
print('att_len',len(att))
s=att.decode('latin1')
print('head',s[:60])
clean=re.sub(r'[^A-Za-z0-9+/=_-]','',s)
parts=clean.split('.')
print('jwt_parts',len(parts))
if len(parts)>=2:
    p=parts[1]+'='*(-len(parts[1])%4)
    try:
        pl=base64.urlsafe_b64decode(p)
        print('payload_hex',pl[:120].hex())
    except Exception as e:
        print('b64err',e)
"
TOK=$(python3 -c "print(open('/tmp/att.bin','rb').read().decode('latin1'))")
curl -s -X POST "https://sts.googleapis.com/v1/token" -H "content-type: application/json" \
  -d "{\"audience\":\"$PROVIDER\",\"grantType\":\"urn:ietf:params:oauth:grant-type:token-exchange\",\"requestedTokenType\":\"urn:ietf:params:oauth:token-type:access_token\",\"scope\":\"https://www.googleapis.com/auth/cloud-platform\",\"subjectTokenType\":\"urn:ietf:params:oauth:token-type:jwt\",\"subjectToken\":\"$TOK\"}" | head -c 300
