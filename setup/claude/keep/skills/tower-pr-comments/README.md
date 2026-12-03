# tower-pr-comments

`tower-handler.sh` is the Tower connector handler for two events. It also serves the `tower-ticket-dev` skill.

| Event | Payload | What happens |
|---|---|---|
| `pr.commented` | sent by Tower | KDE notification with **Traiter** / **Ignorer**. Only **Traiter** opens a WezTerm window on `/tower-pr-comments <repository> <number>`, which asks for approval twice. |
| `dev.auto` | `{"pr": 9884}` | WezTerm window right away on `/tower-pr-comments <repository> 9884 auto`: comments fixed or rejected, pushed and resolved, no question asked. |
| `dev.auto` | `{"ticket": "SCRUM-123"}` | WezTerm window right away on `/tower-ticket-dev <repository> SCRUM-123`: worktree, first development, push, draft pull request. |

`dev.auto` also takes `repository` (slug, `evoliz` by default) and `prompt`, extra instructions handed to the agent. It
needs exactly one of `pr` or `ticket`; otherwise the handler fails and Tower records the error in the delivery.

`dev.auto` runs Claude Code with `--permission-mode auto`, so it never waits on a permission prompt while you are away;
the WezTerm window stays open to follow or stop it.

## Wiring

1. In Tower, *Devices*: create a configuration listening to `pr.commented` and `dev.auto`, save it next to the
   connector as `~/Desktop/tower/tower-config.json`, then `chmod 600` it.
2. Point both events at the script, in the JSON or a handler file:

   ```json
   { "handlers": {
       "pr.commented": "~/.claude/skills/tower-pr-comments/tower-handler.sh",
       "dev.auto": "~/.claude/skills/tower-pr-comments/tower-handler.sh"
   } }
   ```

3. Start the connector **from the graphical session** (KDE autostart, for instance), not from a system service:
   the script needs the session's D-Bus for the notification and Wayland for WezTerm, and `claude` in `PATH`.

   ```sh
   ~/Desktop/tower/start-connector.sh
   ```

## Behaviour

- Repositories are looked up in the `gxt` clones, under `bitbucket.org/triiptic/`.
- `pr.commented` events from the Tower MCP carry a `token` and are ignored, so the agent's own replies never
  raise a notification. A teammate commenting through Tower is ignored as well.
- `pr.commented` only says how many comments arrived: CodeRabbit summaries and your own comments raise the
  notification too, the skill sorts them out.
- The notification goes through `choose.py` rather than `notify-send`: Ubuntu's AppArmor profile for `notify-send`
  denies the capability check, which drops the buttons, and Plasma closes a notification with buttons as soon as its
  sender leaves the bus.
- Events sent while the connector is offline are lost.
