#!/bin/bash
BOT_TOKEN="<BOT_TOKEN"
CHAT_ID="<CHAT_ID>"
STATUS=$1

MESSAGE="⚙️ [PIPELINE REPORT]
      Project: $CI_PROJECT_NAME
      Branch: $CI_COMMIT_REF_NAME
      Result: $STATUS"


curl -s -X POST https://api.telegram.org/bot$BOT_TOKEN/sendMessage \
  -d chat_id=$CHAT_ID \
  -d text="$MESSAGE"