set -eux
P=1025466915061
PROVIDER="//iam.googleapis.com/projects/$P/locations/global/workloadIdentityPools/cs-pool/providers/attestation-verifier"
UUID=$(cat /proc/sys/kernel/random/uuid)
# user_data как массив байтов (Vec<u8>)
UD_BYTES=$(python3 -c "print(list(b'$PROVIDER'))")
RESP=$(curl -s -X POST https://tee.self.xyz/ -H "content-type: application/json" \
  -d "{\"jsonrpc\":\"2.0\",\"method\":\"openpassport_attestation\",\"params\":{\"user_data\":$UD_BYTES,\"uuid\":\"$UUID\"},\"id\":1}")
echo "RESP: ${RESP:0:200}"
echo "$RESP" | python3 -c "
import sys,json
d=json.load(sys.stdin)
if 'result' in d:
    r=d['result']
    att=r.get('attestation') or r.get('data') or []
    if isinstance(att,list): att=bytes(att)
    else: att=str(r).encode()
    open('/tmp/att5.bin','wb').write(att)
    print('att len:',len(att))
    print('head:',att[:80])
else:
    print('ERR:',d.get('error'))
"
TOK=$(cat /tmp/att5.bin 2>/dev/null || echo "")
if [ -n "$TOK" ]; then
  RESP2=$(curl -s -X POST "https://sts.googleapis.com/v1/token" -H "content-type: application/json" \
    -d "{\"audience\":\"$PROVIDER\",\"grantType\":\"urn:ietf:params:oauth:grant-type:token-exchange\",\"requestedTokenType\":\"urn:ietf:params:oauth:token-type:access_token\",\"scope\":\"https://www.googleapis.com/auth/cloud-platform\",\"subjectTokenType\":\"urn:ietf:params:oauth:token-type:jwt\",\"subjectToken\":\"$TOK\"}")
  echo "STS => $RESP2"
fi
