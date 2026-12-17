set -eux
P=1025466915061
PROVIDER="//iam.googleapis.com/projects/$P/locations/global/workloadIdentityPools/cs-pool/providers/attestation-verifier"
# берём attestation от hello (JWT с CBOR-пейлоадом)
PK='[2,43,153,135,16,164,128,246,31,105,144,141,235,113,240,40,72,40,212,171,148,118,45,99,172,135,113,192,0,110,27,133,175]'
UUID=$(cat /proc/sys/kernel/random/uuid)
HELLO=$(curl -s -X POST https://tee.self.xyz/ -H "content-type: application/json" \
  -d "{\"jsonrpc\":\"2.0\",\"method\":\"openpassport_hello\",\"params\":{\"user_pubkey\":$PK,\"uuid\":\"$UUID\"},\"id\":1}")
python3 - <<'PY'
import json,base64,re
d=json.loads("""$HELLO""")
att=bytes(d['result']['attestation'])
# JWT: header.payload.sig — ищем разделители
s=att.decode('latin1')
print("att len:",len(att))
print("head:",s[:80])
# пробуем распарсить JWT
clean=re.sub(r'[^A-Za-z0-9+/=_-]','',s)
parts=clean.split('.')
print("jwt parts:",len(parts))
if len(parts)>=2:
    p=parts[1]; p+='='*(-len(p)%4)
    try:
        payload=base64.urlsafe_b64decode(p)
        print("payload:",payload[:200])
    except Exception as e:
        print("b64 err:",e)
PY
TOK=$(cat /tmp/tee_att.bin 2>/dev/null || echo "")
if [ -n "$TOK" ]; then
  RESP=$(curl -s -X POST "https://sts.googleapis.com/v1/token" -H "content-type: application/json" \
    -d "{\"audience\":\"$PROVIDER\",\"grantType\":\"urn:ietf:params:oauth:grant-type:token-exchange\",\"requestedTokenType\":\"urn:ietf:params:oauth:token-type:access_token\",\"scope\":\"https://www.googleapis.com/auth/cloud-platform\",\"subjectTokenType\":\"urn:ietf:params:oauth:token-type:jwt\",\"subjectToken\":\"$TOK\"}")
  echo "STS => $RESP"
fi
