#!/bin/bash
# Runs the two "Tell Slack" steps of .github/workflows/layers-release.yml the
# way GitHub runs a step (bash -e), against a webhook on this machine that
# keeps what it was sent. One result line for each case.
set -u
work=$(mktemp -d)
cd /src

# The run scripts, taken out of the workflow file.
ruby -ryaml -e '
  jobs = YAML.safe_load_file(".github/workflows/layers-release.yml", aliases: true)["jobs"]
  %w[kernel coverage].each do |job|
    step = jobs[job]["steps"].last
    abort "#{job}: last step is #{step["name"]}" unless step["name"] == "Tell Slack"
    File.write(File.join(ARGV[0], "#{job}.sh"), step["run"])
  end' "$work" || exit 1

# The webhook: answers 200, or 500 for /refuse, and writes each body to a file.
ruby -rsocket -e '
  server = TCPServer.new("127.0.0.1", 8099)
  File.write(File.join(ARGV[0], "ready"), "")
  loop do
    client = server.accept
    path = client.gets.to_s.split[1]
    length = 0
    while (line = client.gets) && line != "\r\n"
      length = line.split(":", 2)[1].to_i if line.downcase.start_with?("content-length")
    end
    File.write(File.join(ARGV[0], "body"), client.read(length))
    status = path == "/refuse" ? "500 Internal Server Error" : "200 OK"
    client.write("HTTP/1.1 #{status}\r\nContent-Length: 2\r\nConnection: close\r\n\r\nok")
    client.close
  end' "$work" &
server=$!
until [ -e "$work/ready" ]; do sleep 0.1; done

export GITHUB_SERVER_URL=https://github.com GITHUB_REPOSITORY=kairos-io/hadron
export RUN_URL=https://github.com/kairos-io/hadron/actions/runs/42
export TAG=v0.9.0 KERNEL=7.3.9
fail=0

# check <name> <job> <want exit> <want log, a regex or -> <want body or ->
check() {
  rm -f "$work/body"
  out=$(bash -e "$work/$2.sh" 2>&1)
  rc=$?
  # jq -c: the step sends the JSON over several lines, compare it as one.
  body=$(jq -c . "$work/body" 2>/dev/null || echo "-")
  ok=ok
  [ "$rc" -eq "$3" ] || ok="FAIL exit $rc"
  if [ "$4" != "-" ] && ! grep -Eq "$4" <<<"$out"; then ok="FAIL log: $out"; fi
  [ "$body" = "$5" ] || ok="FAIL body: $body"
  [ "$ok" = ok ] || fail=1
  echo "== $1: $ok"
  [ "$5" = "-" ] || echo "   sent: $body"
  [ "$4" = "-" ] || echo "   log:  $(tail -n1 <<<"$out" | cut -c1-150)"
}

pr=https://github.com/kairos-io/hadron/pull/1000
late='Hadron `v0.9.0` came out 49 hours ago and these layers are still not published for its kernel 7.3.9: drbd, zfs.'

export SLACK_RELEASE_WEBHOOK=http://127.0.0.1:8099/hook
PR_URL=$pr check "kernel job, pull request opened" kernel 0 - \
  '{"text":"Hadron `v0.9.0` ships kernel 7.3.9. This pull request builds the drbd and zfs layers for it: approve and merge it to publish them.","url":"'$pr'"}'
PR_URL= check "kernel job, failed" kernel 0 - \
  '{"text":"The job that adds the kernel of a Hadron release to the layers failed. It opened no pull request.","url":"'$RUN_URL'"}'
MISSING=$late check "coverage job, layers late" coverage 0 - \
  '{"text":"'"$late"'","url":"https://github.com/kairos-io/hadron/pulls?q=is%3Apr+head%3Alayers-kernel-7.3.9"}'
MISSING= check "coverage job, check broke" coverage 0 - \
  '{"text":"The check of the kernel-module layers for Hadron `v0.9.0` failed before it could tell if they are published.","url":"'$RUN_URL'"}'

SLACK_RELEASE_WEBHOOK= PR_URL=$pr check "no webhook, kernel job" kernel 0 \
  "^::warning::Hadron \`v0.9.0\` ships kernel 7.3.9\..* $pr\$" -
SLACK_RELEASE_WEBHOOK= MISSING=$late check "no webhook, coverage job" coverage 0 \
  '^::warning::Hadron `v0.9.0` came out 49 hours ago.*pulls\?q=is%3Apr\+head%3Alayers-kernel-7.3.9$' -
SLACK_RELEASE_WEBHOOK=http://127.0.0.1:8099/refuse PR_URL=$pr check "Slack answers 500, job not failed" kernel 0 \
  '^::warning::Slack post failed: Hadron' \
  '{"text":"Hadron `v0.9.0` ships kernel 7.3.9. This pull request builds the drbd and zfs layers for it: approve and merge it to publish them.","url":"'$pr'"}'
SLACK_RELEASE_WEBHOOK=http://127.0.0.1:1/hook MISSING=$late check "Slack unreachable, job not failed" coverage 0 \
  '^::warning::Slack post failed: Hadron' -

kill "$server"
exit "$fail"
