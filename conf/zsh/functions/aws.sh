#!/usr/bin/env zsh

alias ssologin='aws sso login --profile ${SSO_PROFILE:-fusionauth-dev}'
alias ecrlogin='aws ecr get-login-password --profile ${SSO_PROFILE:-fusionauth-svc-admin} | docker login --username AWS --password-stdin 752443094709.dkr.ecr.us-west-2.amazonaws.com'

watch-ec2-status() {
  if (( $# != 3 )); then
    echo "Usage: watch-ec2-status <profile> <region> <instance-name>" >&2
    return 1
  fi
  watch --exec aws ec2 describe-instances --profile "$1" --region "$2" \
    --filters "Name=tag:Name,Values=$3" \
    --query 'Reservations[*].Instances[*].State.Name' --output text
}

watch-rds-status() {
  if (( $# != 3 )); then
    echo "Usage: watch-rds-status <profile> <region> <instance-name>" >&2
    return 1
  fi
  watch --exec aws rds describe-db-instances --profile "$1" --region "$2" \
    --db-instance-identifier "$3" --query 'DBInstances[*].DBInstanceStatus' --output text
}

watch-rds-snapshot-status() {
  if (( $# != 3 )); then
    echo "Usage: watch-rds-snapshot-status <profile> <region> <snapshot-name>" >&2
    return 1
  fi
  watch --exec aws rds describe-db-snapshots --profile "$1" --region "$2" \
    --db-snapshot-identifier "$3" --query 'DBSnapshots[*].PercentProgress' --output text
}

ecs-exec() {
  if [[ -z "$1" ]]; then
    echo "Usage: ecs-exec <profile> [region]" >&2
    return 1
  fi
  local region="${2:-us-east-1}" task
  task=$(aws --profile "$1" --region "$region" ecs list-tasks --cluster edge-tls \
    --query 'taskArns[0]' --output text) || return
  [[ -n "$task" && "$task" != None ]] || { echo "No running tasks" >&2; return 1; }
  aws --profile "$1" --region "$region" ecs execute-command --cluster edge-tls \
    --container caddy --interactive --task "$task" --command /bin/sh
}
