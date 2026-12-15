#!/usr/bin/env zsh
# shellcheck disable=1071

### Aliases

alias c='clear'

# .zshrc resolved its symlink to the checkout's conf/zsh directory.
DOTFILES_ROOT="${MYDIR:h:h}"
unalias swup 2>/dev/null || true
swup() {
  if (( $# > 1 )) || [[ $# == 1 && "$1" != --dry-run ]]; then
    echo "Usage: swup [--dry-run]" >&2
    return 2
  fi
  # Keep --dry-run before the task name so mise consumes it.
  MISE_TASK_RUN_AUTO_INSTALL=false mise -C "$DOTFILES_ROOT" run "$@" update
}

alias tf='terraform'
alias tfclean='rm .terraform.lock.hcl && rm -rf .terraform'
tfunlock() {
  aws s3api delete-object --profile fusionauth-svc-admin --region us-west-2 --bucket "fusionauth-svc-terraform-state" --key "$1"
}
alias watch='watch '

# k8s aliases
alias kgn='kubectl get nodes -L node-group-name -L topology.kubernetes.io/zone | sort -k6'
alias kns='kubens'
alias wkgn='watch "kubectl get nodes --sort-by=.metadata.creationTimestamp -l eks.amazonaws.com/compute-type!=fargate --no-headers -L node-group-name -L topology.kubernetes.io/zone | tail -r"'
alias wkgpa='watch "kubectl get po --all-namespaces | grep -v '\''Completed'\'' | grep -vE '\''1/1|2/2|3/3|4/4|5/5|6/6'\''"'

# AWS aliases
alias ssologin='aws sso login --profile ${SSO_PROFILE:-fusionauth-dev}'
alias ecrlogin='aws ecr get-login-password --profile ${SSO_PROFILE:-fusionauth-svc-admin} | docker login --username AWS --password-stdin 752443094709.dkr.ecr.us-west-2.amazonaws.com'
# alias npmlogin='aws codeartifact login --profile $SSO_PROFILE --tool npm --repository npm --domain fusionauth-svc --domain-owner 752443094709'

# git aliases
# Cleans up local git branches that have been removed from the remote, excluding the main branch.
alias git-branch-cleanup='git fetch --prune && git branch -vv | awk '\''/: gone]/{print $1}'\'' | grep -v '\''^main$'\'' | xargs git branch -D'
