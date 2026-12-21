#!/usr/bin/env bash
set -euo pipefail

HANDLER_PATH="$(dirname "$(realpath "$0")")"
REPOSITORIES_PATH="$HOME/.local/share/utilux/gxt/repositories/bitbucket.org"
WORKSPACE="triiptic"
DEFAULT_REPOSITORY="evoliz"

handle_event()
{
    local message event
    message=$(cat)
    event=$(jq -r '.event' <<<"$message")

    case "$event" in
        pr.commented) on_pr_commented "$message" ;;
        dev.auto) on_dev_auto "$message" ;;
        *) echo "Unhandled event '$event': expected pr.commented or dev.auto" >&2; exit 1 ;;
    esac
}

on_pr_commented()
{
    local message=$1 repository number title count

    # Comments posted through the Tower MCP, the agent's own replies included, carry a token
    if [ -n "$(jq -r '.payload.token // empty' <<<"$message")" ]; then
        exit 0
    fi

    repository=$(jq -r '.payload.repository' <<<"$message")
    number=$(jq -r '.payload.id' <<<"$message")
    title=$(jq -r '.payload.title' <<<"$message")
    count=$(jq -r '.payload.count' <<<"$message")

    detach ask "${repository##*/}" "$number" "$title" "$count"
}

on_dev_auto()
{
    local message=$1 repository pr instructions command
    repository=$(jq -r --arg default "$DEFAULT_REPOSITORY" '.payload.repository // $default' <<<"$message")
    repository=${repository##*/}
    pr=$(jq -r '.payload.pr // empty' <<<"$message")
    instructions=$(jq -r '.payload.prompt // empty' <<<"$message")

    if [[ ! $pr =~ ^[0-9]+$ ]]; then
        echo "dev.auto 'pr' must be a pull request number, got '$pr'" >&2
        exit 1
    fi

    command="/tower-pr-comments $repository $pr auto"
    [ -n "$instructions" ] && command+=$'\n\nConsignes supplémentaires : '"$instructions"

    detach launch "$repository" "$command" --permission-mode auto
}

# Detached with closed pipes, so the connector neither waits for the agent nor kills it at its timeout
detach()
{
    setsid -f "$0" "$@" </dev/null >/dev/null 2>&1
}

ask()
{
    local repository=$1 number=$2 title=$3 count=$4
    local summary="PR #$number · $count nouveaux commentaires"
    [ "$count" = "1" ] && summary="PR #$number · 1 nouveau commentaire"

    # Not notify-send: Ubuntu's AppArmor profile denies it GetCapabilities, so it drops the actions
    local choice
    choice=$(python3 "$HANDLER_PATH/choose.py" "$summary" "$title" yes Traiter no Ignorer)

    [ "$choice" = "yes" ] || exit 0

    launch "$repository" "/tower-pr-comments $repository $number"
}

launch()
{
    local repository=$1 command=$2
    shift 2
    local repository_path="$REPOSITORIES_PATH/$WORKSPACE/$repository"

    if [ ! -d "$repository_path" ]; then
        notify-send --app-name=Tower "Tower" "Dépôt $WORKSPACE/$repository introuvable dans $REPOSITORIES_PATH"
        exit 1
    fi

    wezterm start --cwd "$repository_path" -- claude "$@" "$command"
}

case "${1:-}" in
    ask) shift; ask "$@" ;;
    launch) shift; launch "$@" ;;
    *) handle_event ;;
esac
