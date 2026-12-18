#!/usr/bin/env bash
set -euo pipefail

# fromjson rejects extra inputs. Reject literal NULs before decoding.
one_object='select(contains("\u0000") | not) | fromjson | objects'
nonblank='def nonblank: type == "string" and test("[^\\s\u001c-\u001f]");'

fail() {
  printf 'review.sh: %s\n' "$1" >&2
  exit "${2:-1}"
}

api() {
  timeout --foreground --signal KILL 15s opencode api --log-level none "$@" </dev/null 2>/dev/null
}

api_data() {
  local -a codes
  api "$@" | jq -cRes "$one_object | .data | objects" 2>/dev/null || {
    codes=("${PIPESTATUS[@]}")
    case ${codes[0]} in
    0) fail "$1 did not return one JSON data object" ;;
    124) fail "$1 timed out" ;;
    137) fail "$1 timed out or was killed" ;;
    *) fail "$1 failed (exit ${codes[0]})" ;;
    esac
  }
}

trap 'fail interrupted 130' INT
trap 'fail interrupted 143' TERM
request=$(jq -cRes "$nonblank $one_object"'
  | select((.pr | nonblank) and (.replies | arrays | length > 0 and
      all(.[]; type == "object" and (.title | nonblank) and (.url | nonblank) and (.body | nonblank))))
  | .replies |= [to_entries[] | .value + {key: "reply_\(.key + 1)"}]
' 2>/dev/null) || fail 'expected one JSON request with a nonblank pr and at least one reply with nonblank title, url, and body'

session_id=${OPENCODE_SESSION_ID:-}
jq -en --arg id "$session_id" "$nonblank"'$id | nonblank' >/dev/null ||
  fail 'OPENCODE_SESSION_ID must be set'
active=$(api_data session.active)
printf '%s\n' "$active" | jq -e --arg id "$session_id" 'has($id)' >/dev/null ||
  fail 'OPENCODE_SESSION_ID is not active on the default OpenCode service; run this in an active interactive session'

uuid=$(uuidgen) || fail 'could not generate a form ID'
uuid=${uuid//-/}
form_id=frm_${uuid,,}
[[ $form_id =~ ^frm_[0-9a-f]{32}$ ]] || fail 'uuidgen did not return a UUID'
session_params=(--param "sessionID=$session_id")
form_params=("${session_params[@]}" --param "formID=$form_id")
form=$(printf '%s\n' "$request" | jq -c --arg id "$form_id" '{
  id: $id, title: "Review PR replies: \(.pr)",
  metadata: {message: "Submit locks replies in this chat only, without posting. Leave a reply blank to skip it. Esc cancels."},
  fields: [.replies[] | {
    key, type: "string", title, description: "\(.title)\nSource: \(.url)",
    required: false, default: .body
  }]
}')

cleanup() {
  trap '' INT TERM
  api session.form.cancel "${form_params[@]}" >/dev/null ||
    printf 'review.sh: could not confirm form cancellation; press Esc if the form is still open\n' >&2
}

# Keep the generated ID for cleanup even if create returns no confirmation.
trap cleanup EXIT
created=$(api_data session.form.create "${session_params[@]}" --data "$form")
printf '%s\n' "$created" | jq -e --arg id "$form_id" '.id == $id' >/dev/null ||
  fail 'session.form.create did not confirm the form ID'

while :; do
  data=$(api_data session.form.get "${form_params[@]}")
  status=$(printf '%s\n' "$data" | jq -er '
    .state | objects | .status | select(. == "pending" or . == "answered" or . == "cancelled")
  ') || fail 'session.form.get returned an invalid state'
  [[ $status == pending ]] || break
  sleep 1
done

result=$(printf '%s\n' "$request" "$data" | jq -ces --arg sessionID "$session_id" "$nonblank"'
  def submitted($answer):
    if ($answer | type) == "object" then
      [.replies[] | .key as $key | select($answer | has($key)) | .body = $answer[$key]
       | if (.body | type) != "string" then error("form answer for \($key) must be a string")
         else select(.body | nonblank) | {title, url, body} end]
    else error("answered form must contain an answer object") end;

  .[1].state as $state
  | (.[0] | if $state.status == "cancelled" then [] else submitted($state.answer) end) as $replies
  | {sessionID: $sessionID, pr: .[0].pr, replies: $replies,
     status: (if $state.status == "cancelled" then "cancelled"
              elif ($replies | length) > 0 then "locked" else "skipped" end)}
')
trap - EXIT
printf '%s\n' "$result"
