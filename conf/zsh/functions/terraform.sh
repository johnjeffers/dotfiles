#!/usr/bin/env zsh

alias tf='terraform'
alias tfclean='rm -rf .terraform .terraform.lock.hcl'
tfunlock() {
  aws s3api delete-object --profile fusionauth-svc-admin --region us-west-2 --bucket "fusionauth-svc-terraform-state" --key "$1"
}
