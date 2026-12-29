#!/bin/sh
# Two paths through the same image (see Dockerfile/docker-compose.yml/docs/docker.md):
#
#   docker run ... denis demo         -- evaluation: loads the built-in demo data on first start
#                                         (skipped if $DENIS_DB already exists -- restarting the
#                                         container never re-loads or wipes it), then serves it.
#                                         No capture, so no special network mode or capabilities
#                                         are needed; this is the bridge-networked "demo" service
#                                         in docker-compose.yml.
#   docker run ... denis run [flags]  -- a real collector (the default: plain `denis run` if no
#                                         argument is given at all). Needs host networking and
#                                         NET_RAW/NET_ADMIN to actually capture anything -- see the
#                                         "capture" service in docker-compose.yml. Passes through
#                                         whatever flags follow (--iface, --flows, --profile ot...).
#   docker run ... denis agent        -- a remote agent that reports to a master (settings from DENIS_MASTER,
#                                         DENIS_AGENT_TOKEN, DENIS_AGENT_ID, ... or flags after "agent"). Same
#                                         capture needs as "run"; keeps its database in /data/agent.db.
#
# Anything else (denis --version, denis user reset ..., denis backup ...) is run as given: this is
# an entrypoint, not a restriction on what the image can do.
#
# From 4.7.0 the first start of "run" or "demo" writes the one-time administrator password to the file
# first-admin-password beside the database (mode 0600, owned by the container's user), never to the container's
# log. It is removed when the password is changed at the first sign-in.
set -e

DB="${DENIS_DB:-/data/denis.db}"

# Where to find the one-time administrator password, said once, on a start that will make it (no database yet). With
# PostgreSQL (--database-url or DENIS_DATABASE_URL) there is no database file to look at: the hint says so instead of
# claiming a new database at every start.
first_password_hint() {
  pg=
  [ -n "${DENIS_DATABASE_URL:-}" ] && pg=1
  for a in "$@"; do
    case "$a" in --database-url|--database-url=*) pg=1 ;; esac
  done
  if [ -n "$pg" ]; then
    echo "docker-entrypoint: PostgreSQL database: if it is new, the one-time administrator password will be in $(dirname "$DB")/first-admin-password"
    return 0
  fi
  [ -f "$DB" ] && return 0
  echo "docker-entrypoint: new database: the one-time administrator password will be in $(dirname "$DB")/first-admin-password"
  echo "docker-entrypoint: read it with   docker exec <container> cat $(dirname "$DB")/first-admin-password"
}

case "$1" in
  demo)
    shift
    # The demo data is loaded into a file of its own and gets the name $DB only when it is complete: a load that was
    # interrupted is done again, and whatever is at $DB is never deleted or replaced.
    if [ ! -e "$DB" ]; then
      echo "docker-entrypoint: no database at $DB yet -- loading the built-in demo data"
      first_password_hint
      rm -f "$DB.demo-part"*
      denis demo --db "$DB.demo-part" load
      [ ! -s "$DB.demo-part-wal" ] || { echo "docker-entrypoint: the demo data was not written to its end" >&2; exit 1; }
      mv -n "$DB.demo-part" "$DB"
      rm -f "$DB.demo-part"*
    fi
    exec denis serve --db "$DB" "$@"
    ;;
  run)
    shift
    first_password_hint "$@"
    exec denis run --db "$DB" "$@"
    ;;
  agent)
    shift
    # compose cannot require these only for the agent service (it interpolates every service), so check here
    for v in DENIS_MASTER DENIS_AGENT_TOKEN DENIS_AGENT_ID; do
      eval "val=\${$v:-}"
      [ -n "$val" ] || { echo "set $v (Sites, Add agent in the console shows the values)" >&2; exit 2; }
    done
    exec denis agent --db "${DENIS_AGENT_DB:-/data/agent.db}" "$@"
    ;;
  "")
    first_password_hint
    exec denis run --db "$DB"
    ;;
  *)
    exec denis "$@"
    ;;
esac
