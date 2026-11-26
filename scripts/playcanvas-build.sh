#!/usr/bin/env bash
set -euo pipefail

API="https://playcanvas.com/api"
AUTH="Authorization: Bearer ${PLAYCANVAS_API_TOKEN}"

# Corps de la requete (branch_id optionnel)
BODY=$(jq -n --argjson pid "$PROJECT_ID" --argjson scenes "$SCENE_IDS" --arg name "$APP_NAME" --arg branch "${BRANCH_ID:-}" '{project_id: $pid, scenes: $scenes, name: $name, scripts_concatenate: true, scripts_minify: true, optimize_scene_format: true} + (if $branch != "" then {branch_id: $branch} else {} end)')

echo "Lancement de l'export..."
RESPONSE=$(curl -sS -X POST -H "$AUTH" -H "Content-Type: application/json" -d "$BODY" "$API/apps/download")
JOB_ID=$(echo "$RESPONSE" | jq -r '.id')

if [ -z "$JOB_ID" ] || [ "$JOB_ID" = "null" ]; then
  echo "Echec du lancement de l'export. Reponse de l'API :"
  echo "$RESPONSE"
  exit 1
fi
echo "Job $JOB_ID"

# Polling du job (max ~10 min)
URL=""
for i in $(seq 1 120); do
  JOB=$(curl -sS -H "$AUTH" "$API/jobs/$JOB_ID")
  STATUS=$(echo "$JOB" | jq -r '.status')
  echo "Statut : $STATUS"
  if [ "$STATUS" = "complete" ]; then
    URL=$(echo "$JOB" | jq -r '.data.download_url')
    break
  elif [ "$STATUS" = "error" ]; then
    echo "Le job a echoue :"
    echo "$JOB"
    exit 1
  fi
  sleep 5
done

if [ -z "$URL" ]; then
  echo "Timeout : le job n'est pas termine apres 10 minutes"
  exit 1
fi

echo "Telechargement du build..."
curl -sSfL "$URL" -o build.zip
rm -rf build
unzip -q build.zip -d build
echo "Build pret dans ./build"
