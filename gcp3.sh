set -x
P=1025466915061
AUD="//iam.googleapis.com/projects/$P/locations/global/workloadIdentityPools/cs-pool/providers/attestation-verifier"
# 1) берём attestation-токен от TEE
HELLO=$(curl -s -X POST https://tee.self.xyz/ -H "content-type: application/json" \
  -d '{"jsonrpc":"2.0","method":"openpassport_hello","params":{"user_pubkey":[2,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33],"uuid":"11111111-2222-3333-4444-555555555555"},"id":1}')
echo "$HELLO" | head -c 200
ATT=$(echo "$HELLO" | jq -r '.result.attestation | map(.) | add | [.] | flatten | map(./1 | floor) | .[] | tostring' 2>/dev/null | head -c 1)
# проще: берём через jq по массиву байт
ATT_B64=$(echo "$HELLO" | jq -r '.result.attestation | @base64' | base64 -d | tr -d ' ' | head -c 200)
echo "att preview: $ATT_B64"
# собираем байты в строку
ATT_STR=$(echo "$HELLO" | jq -r '[.result.attestation[]] | map(.) | join("")' 2>/dev/null)
# формируем raw bytes через printf
python3 -c "
import sys,json
d=json.loads(sys.stdin.read())
att=bytes(d['result']['attestation'])
import base64
# JWT: header.payload.sig ; берём весь token как есть
sys.stdout.buffer.write(att)
" <<< "$HELLO" > /tmp/tee_att.bin
echo "att bytes: $(wc -c < /tmp/tee_att.bin)"
# 2) пробуем STS-обмен с этим токеном
TOK=$(python3 -c "
import sys
d=open('/tmp/tee_att.bin','rb').read().decode('latin1')
print(d)
")
echo "token head: ${TOK:0:60}"
RESP=$(curl -s -X POST "https://sts.googleapis.com/v1/token" -H "content-type: application/json" \
  -d "{\"audience\":\"$AUD\",\"grantType\":\"urn:ietf:params:oauth:grant-type:token-exchange\",\"requestedTokenType\":\"urn:ietf:params:oauth:token-type:access_token\",\"scope\":\"https://www.googleapis.com/auth/cloud-platform\",\"subjectTokenType\":\"urn:ietf:params:oauth:token-type:jwt\",\"subjectToken\":\"$TOK\"}")
echo "STS => $RESP"
