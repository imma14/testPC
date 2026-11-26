#!/usr/bin/env bash
set -euo pipefail

API="https://playcanvas.com/api"
AUTH="Authorization: Bearer ${PLAYCANVAS_API_TOKEN}"

# Corps de la requête (branch_id optionnel)
BODY=$(jq -n \
  --argjson pid "$PROJECT_ID" \
  --argjson scenes "$SCENE_IDS" \
  --arg name "$APP_NAME" \
  --arg branch "${BRANCH_ID:-}" \
  '{project_id: $pid, scenes: $scenes, name: $name,
    scripts_concatenate: true, scripts_minify: true,
    optimize_scene_format: true}
   + (if $branch != "" then {branch_id: $branch} else {} end)')

echo "Lancement de l'export..."
RESPONSE=(curl-sf-XPOST-H"AUTH" -H "Content-Type: application/json" -d "BODY""API/apps/download")
JOB_ID=(echo"RESPONSE" | jq -r '.id')
echo "Job $JOB_ID"

# Polling (max ~10 min)
for i in $(seq 1 120); do
  JOB=(curl-sf-H"AUTH" "API/jobs/JOB_ID")
  STATUS=(echo"JOB" | jq -r '.status')
  echo "Statut : $STATUS"
  case "$STATUS" in
    complete) URL=(echo"JOB" | jq -r '.data.download_url'); break ;;
    error)    echo "$JOB"; exit 1 ;;
  esac
  sleep 5
done

[ -n "${URL:-}" ] || { echo "Timeout"; exit 1; }

curl -sfL "$URL" -o build.zip
rm -rf build && unzip -q build.zip -d build
echo "Build prêt dans ./build"
