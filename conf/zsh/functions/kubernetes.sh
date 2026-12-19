#!/usr/bin/env zsh

alias kgn='kubectl get nodes -L node-group-name -L topology.kubernetes.io/zone | sort -k6'
alias kns='kubens'
alias wkgn='watch "kubectl get nodes --sort-by=.metadata.creationTimestamp -l eks.amazonaws.com/compute-type!=fargate --no-headers -L node-group-name -L topology.kubernetes.io/zone | tail -r"'
alias wkgpa='watch "kubectl get po --all-namespaces | grep -v '\''Completed'\'' | grep -vE '\''1/1|2/2|3/3|4/4|5/5|6/6'\''"'

# kubectx and kubens from mise come without tab completion. "-" means the previous one.
_kubectx() { _arguments "1: :(- $(kubectl config view -o jsonpath='{.contexts[*].name}' 2>/dev/null))" }
# kubens asks the cluster in one request, so Tab waits at most 2s and never for a login.
_kubens() {
  local names=$(kubectl get --raw /api/v1/namespaces --request-timeout=2s </dev/null 2>/dev/null |
    jq -r '[.items[].metadata.name] | join(" ")' 2>/dev/null)
  _arguments "1: :(- $names)"
}
compdef _kubectx kubectx
compdef _kubens kubens

# Use individual kubeconfigs without changing the default ~/.kube/config.
kset() {
  setopt localoptions extendedglob
  local -a configs=("$HOME"/.kube/^*config*(N.:t))
  local n="$1" i
  if (( ! ${#configs} )); then
    echo "No kubeconfigs found" >&2
    return 1
  fi
  if [[ -z "$n" ]]; then
    for (( i=1; i<=${#configs}; i++ )); do echo "$i) $configs[$i]"; done
    read -r 'n?Select kubeconfig: ' || return
  fi
  if [[ "$n" != <1-> ]] || (( n > ${#configs} )); then
    echo "Invalid option" >&2
    return 1
  fi
  export KUBECONFIG="$HOME/.kube/$configs[$n]"
  echo "Switched to $configs[$n]"
}

kunset() {
  unset KUBECONFIG
}

kimage() {
  if (( $# != 3 )); then
    echo "Usage: kimage <deployment|daemonset|statefulset> <namespace> <name>" >&2
    return 1
  fi
  setopt localoptions extendedglob
  local config
  for config in "$HOME"/.kube/^*config*(N.); do
    echo "${config:t}:"
    KUBECONFIG="$config" kubectl get -n "$2" "$1" "$3" \
      -o=jsonpath='{.spec.template.spec.containers[:1].image}{"\n"}'
  done
}

nodegrep() {
  if (( $# != 1 )); then
    echo "Usage: nodegrep <pattern>" >&2
    return 1
  fi
  local nodes
  nodes=$(kubectl get nodes -L node-group-name -L topology.kubernetes.io/zone) || return
  head -n1 <<< "$nodes"
  tail -n +2 <<< "$nodes" | grep -i -- "$1" | sort -k7
}

nodessh() {
  if (( $# != 2 )); then
    echo "Usage: nodessh <profile> <node-name>" >&2
    return 1
  fi
  local provider
  provider=$(kubectl get no "$2" -o jsonpath='{.spec.providerID}') || return
  aws ec2-instance-connect ssh --profile "$1" --connection-type direct --instance-id "${provider:t}"
}

nodessm() {
  if (( $# != 1 )); then
    echo "Usage: nodessm <ip>" >&2
    return 1
  fi
  local nodeip="${1//./-}" profile region node provider
  profile=$(kubectl config view --minify -o jsonpath='{.users[0].user.exec.env[?(@.name=="AWS_PROFILE")].value}') || return
  region=$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}' | awk -F. '{print $(NF-3)}')
  [[ -n "$profile" && -n "$region" ]] || return 1

  node="ip-$nodeip.ec2.internal"
  if [[ "$region" != us-east-1 ]]; then node="ip-$nodeip.$region.compute.internal"; fi
  provider=$(kubectl get no "$node" -o jsonpath='{.spec.providerID}') || return
  aws ssm start-session --profile "$profile" --region "$region" --target "${provider:t}"
}
