set -eux
P=1025466915061
PROVIDER="//iam.googleapis.com/projects/$P/locations/global/workloadIdentityPools/cs-pool/providers/attestation-verifier"
# пробуем openpassport_attestation с user_data = аудиенция GCP
UUID=$(cat /proc/sys/kernel/random/uuid)
# user_data как base64 аудиенции
UD=$(echo -n "$PROVIDER" | base64)
RESP=$(curl -s -X POST https://tee.self.xyz/ -H "content-type: application/json" \
  -d "{\"jsonrpc\":\"2.0\",\"method\":\"openpassport_attestation\",\"params\":{\"user_data\":\"$UD\",\"uuid\":\"$UUID\"},\"id\":1}")
echo "ATT_RESP len: ${#RESP}"
echo "$RESP" | python3 -c "
import sys,json
d=json.load(sys.stdin)
if 'result' in d:
    r=d['result']
    if isinstance(r,dict):
        att=r.get('attestation') or r.get('data') or []
        if isinstance(att,list): att=bytes(att)
        else: att=str(att).encode()
    else:
        att=str(r).encode()
    open('/tmp/att2.bin','wb').write(att)
    print('att len:',len(att))
    # пробуем распарсить JWT
    try:
        t=att.decode('latin1')
        import base64,re
        # ищем base64url
        clean=re.sub(r'[^A-Za-z0-9+/=_-]','',t)
        parts=clean.split('.')
        if len(parts)>=2:
            p=parts[1]; p+='='*(-len(p)%4)
            payload=base64.urlsafe_b64decode(p)
            print('payload:',payload[:300])
    except Exception as e:
        print('parse err',e)
        print('raw head:',att[:80])
else:
    print('ERR',d.get('error'))
"
# STS-обмен
TOK=$(cat /tmp/att2.bin)
RESP2=$(curl -s -X POST "https://sts.googleapis.com/v1/token" -H "content-type: application/json" \
  -d "{\"audience\":\"$PROVIDER\",\"grantType\":\"urn:ietf:params:oauth:grant-type:token-exchange\",\"requestedTokenType\":\"urn:ietf:params:oauth:token-type:access_token\",\"scope\":\"https://www.googleapis.com/auth/cloud-platform\",\"subjectTokenType\":\"urn:ietf:params:oauth:token-type:jwt\",\"subjectToken\":\"$TOK\"}")
echo "STS2 => $RESP2"
