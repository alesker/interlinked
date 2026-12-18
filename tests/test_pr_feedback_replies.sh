#!/usr/bin/env bash
set -euo pipefail

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}
((BASH_VERSINFO[0] >= 5)) || fail 'Bash 5 is required'

session=ses_test
active=session.active
create=session.form.create
get=session.form.get
cancel=session.form.cancel

fake_opencode() {
  local level='' session_param='' form_param='' payload operation form_id state=null
  local -a words=() calls
  while (($#)); do
    case $1 in
    --log-level)
      level=$2
      shift
      ;;
    --param)
      case $2 in
      sessionID=*) session_param=$2 ;;
      formID=*) form_param=$2 ;;
      *) fail "unexpected parameter: $2" ;;
      esac
      shift
      ;;
    --data)
      payload=$2
      shift
      ;;
    *) words+=("$1") ;;
    esac
    shift
  done
  [[ $level == none && ${#words[@]} == 2 && ${words[0]} == api ]] ||
    fail 'expected opencode api with --log-level none'
  operation=${words[1]}
  if [[ $operation == "$active" ]]; then
    [[ -z $session_param && -z $form_param && ! -v payload ]] || fail 'unexpected session.active arguments'
    printf '%s\n' "$operation" >>calls
    jq -cn --arg session "$FAKE_ACTIVE" '{data:{($session):{type:"running"}}}'
    return
  fi

  [[ $session_param == "sessionID=$session" ]] || fail "unexpected session: $session_param"
  case $operation in
  "$create")
    [[ -z $form_param && -v payload ]] || fail 'expected a create payload with no formID parameter'
    printf '%s\n' "$payload" >form.json
    jq -e '.id | test("^frm_[0-9a-f]{32}$")' form.json >/dev/null || fail 'invalid caller-supplied form ID'
    ;;
  "$get" | "$cancel")
    form_id=$(jq -er '.id' form.json)
    [[ $form_param == "formID=$form_id" && ! -v payload ]] || fail "wrong form arguments for $operation"
    ;;
  *) fail "unexpected OpenCode operation: $operation" ;;
  esac
  printf '%s\n' "$operation" >>calls
  if [[ $operation == "$cancel" || ($operation == "$create" && $FAKE_FAILURE == lost-ack) ]]; then
    return 0
  fi
  if [[ $operation == "$get" ]]; then
    mapfile -t calls <calls
    state=$(jq -ce --argjson poll "$((${#calls[@]} - 3))" '.[$poll]' <<<"$FAKE_STATES")
  fi
  jq -c --arg session "$session" --argjson state "$state" '
    {data: (. + {sessionID:$session} + (if $state == null then {} else {state:$state} end))}
  ' form.json
  [[ $operation != "$FAKE_FAILURE" ]] || fail "synthetic $operation failure"
}

if [[ ${1-} == --fake-opencode ]]; then
  shift
  fake_opencode "$@"
  exit
fi

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
scratch_root=${TMPDIR:-/tmp}
[[ $scratch_root == /* ]] || scratch_root=$PWD/$scratch_root
scratch=$(mktemp -d "$scratch_root/pr-feedback.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
bin=$scratch/bin
mkdir -- "$bin"
# Expose only the required tools and fake OpenCode to the helper.
for tool in bash jq timeout uuidgen sleep; do
  if [[ $tool == bash ]]; then
    executable=$BASH
  else
    executable=$(type -P "$tool") || fail "$tool is required"
  fi
  [[ $executable == /* ]] || executable=$PWD/$executable
  printf '#!/bin/bash\nexec %q "$@"\n' "$executable" >"$bin/$tool"
done
printf '#!/bin/bash\nexec %q %q --fake-opencode "$@"\n' \
  "$bin/bash" "$repo/tests/${BASH_SOURCE[0]##*/}" >"$bin/opencode"
chmod +x "$bin/"{bash,jq,timeout,uuidgen,sleep,opencode}
[[ $(PATH=$bin type -P opencode) == "$bin/opencode" ]] || fail 'fake OpenCode is unavailable'
shopt -s dotglob

run_review() {
  scenario=$1
  local input=$2 states=${3-'[]'} session_id=${TEST_SESSION-$session} file
  local -a session_env=()
  [[ -z $session_id ]] || session_env=("OPENCODE_SESSION_ID=$session_id")
  work=$(mktemp -d "$scratch/run.XXXXXXXX")
  exit_status=0
  (
    cd -- "$work" || exit
    env -i "PATH=$bin" "HOME=$work" "TMPDIR=$work" "${session_env[@]}" \
      "FAKE_ACTIVE=${TEST_ACTIVE-$session}" "FAKE_STATES=$states" "FAKE_FAILURE=${TEST_FAILURE-}" \
      bash "$repo/agents/.agents/skills/pr-feedback-triage/scripts/review.sh"
  ) <<<"$input" >"$work/stdout" 2>"$work/stderr" || exit_status=$?
  for file in "$work"/*; do
    case ${file##*/} in
    stdout | stderr | calls | form.json) ;;
    *) fail "$scenario: unexpected file ${file##*/}" ;;
    esac
  done
}

expect_calls() {
  local expected actual=''
  expected=$(printf '%s\n' "$@")
  [[ ! -f $work/calls ]] || actual=$(<"$work/calls")
  [[ $actual == "$expected" ]] ||
    fail "$scenario: expected calls [$expected], got [$actual]; stderr: $(<"$work/stderr")"
}

expect_result() {
  ((exit_status == 0)) || fail "$scenario: exit $exit_status: $(<"$work/stderr")"
  jq -es --arg session "$session" --arg pr "$pr" --arg status "$1" --argjson replies "$2" \
    '. == [{sessionID:$session, status:$status, pr:$pr, replies:$replies}]' "$work/stdout" >/dev/null ||
    fail "$scenario: unexpected $1 result: $(<"$work/stdout")"
}

expect_failure() {
  ((exit_status != 0)) && [[ ! -s $work/stdout ]] ||
    fail "$scenario: expected a failure with empty stdout, got exit $exit_status: $(<"$work/stdout")"
}

pr=https://github.com/example/widgets/pull/42
request=$(jq -cn --arg pr "$pr" '{
  pr:$pr, replies:[
    {title:"Handle empty input", url:($pr+"#discussion_r101"), body:"Good catch.\n\nI added a test.\n"},
    {title:"Update the example", url:($pr+"#issuecomment-102"), body:"Updated:\n\n```text\nwidget --help\n```"},
    {title:"Explain the fallback", url:($pr+"#pullrequestreview-103"), body:"I documented the fallback."}
  ]
}')
states=$(jq -c '[
  {status:"pending"},
  {status:"answered", answer:{
    reply_3:"I clarified the default.\n\nSee the example.",
    reply_2:.replies[1].body,
    reply_1:"  Thanks, café!\n\n```text\n  widget \"test\"\n```\n\nKeep **this** example.\n"
  }}
]' <<<"$request")
locked=$(jq -c --argjson states "$states" '
  $states[1].answer as $answer |
  .replies | [.[0] + {body:$answer.reply_1}, .[1], .[2] + {body:$answer.reply_3}]
' <<<"$request")

run_review 'poll and lock exact edits' "$request" "$states"
expect_calls "$active" "$create" "$get" "$get"
expect_result locked "$locked"
# The generated ID is checked by the stub. Compare every other form property exactly.
jq -e --argjson request "$request" 'del(.id) == {
  title:"Review PR replies: \($request.pr)",
  metadata:{
    message:"Submit locks replies in this chat only, without posting. Leave a reply blank to skip it. Esc cancels."
  },
  fields:($request.replies | to_entries | map({
    key:"reply_\(.key + 1)", type:"string", title:.value.title,
    description:"\(.value.title)\nSource: \(.value.url)", required:false, default:.value.body
  }))
}' "$work/form.json" >/dev/null || fail "unexpected form payload: $(<"$work/form.json")"
first_id=$(jq -er '.id' "$work/form.json")

partial=$(jq -c '[{status:"answered", answer:{reply_1:"", reply_3:.replies[2].body}}]' <<<"$request")
run_review 'omit cleared and missing replies' "$request" "$partial"
expect_result locked "$(jq -c '[.replies[2]]' <<<"$request")"
expect_calls "$active" "$create" "$get"
run_review 'skip all blank replies' "$request" '[{"status":"answered","answer":{"reply_1":" \n\t","reply_2":""}}]'
expect_result skipped '[]'
expect_calls "$active" "$create" "$get"

run_review 'cancel with Esc' "$request" '[{"status":"cancelled"}]'
expect_result cancelled '[]'
expect_calls "$active" "$create" "$get"
cancelled_id=$(jq -er '.id' "$work/form.json")
[[ $cancelled_id != "$first_id" ]] || fail 'form ID was reused'

run_review 'multiple JSON requests on stdin' "$request"$'\n'"$request"
expect_failure
expect_calls
for field in pr title url body; do
  for value in '" \n"' 42; do
    invalid=$(jq -c --arg field "$field" --argjson value "$value" \
      'if $field == "pr" then .pr = $value else .replies[0][$field] = $value end' <<<"$request")
    run_review "invalid $field ($value)" "$invalid"
    expect_failure
    expect_calls
  done
done

TEST_SESSION='' run_review 'no session ID' "$request"
expect_failure
expect_calls
TEST_ACTIVE=ses_other run_review 'session is not active' "$request"
expect_failure
expect_calls "$active"

run_review 'null answer alongside a valid reply' "$request" \
  '[{"status":"answered","answer":{"reply_1":null,"reply_2":"Synthetic edit."}}]'
expect_failure
expect_calls "$active" "$create" "$get" "$cancel"

for failure in "$create" lost-ack "$get"; do
  TEST_FAILURE=$failure run_review "$failure" "$request" '[{"status":"answered","answer":{"reply_1":"Synthetic edit."}}]'
  expect_failure
  if [[ $failure == "$get" ]]; then
    expect_calls "$active" "$create" "$get" "$cancel"
  else
    expect_calls "$active" "$create" "$cancel"
  fi
done

printf 'PR feedback reply CLI tests passed.\n'
