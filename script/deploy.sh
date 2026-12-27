#!/usr/bin/env bash
# Runs on the server, from the Deploy workflow: builds this commit's image, swaps the container, and puts the old one back
# if the new one doesn't answer.
set -euo pipefail
sha="$1" network="$2"
cd "$HOME/napalert"

docker network inspect "$network" > /dev/null || { echo "No Docker network called $network: is PostgreSQL installed? (docker network ls)"; exit 1; }
docker build -t "napalert:$sha" build

# A container left from a deploy that was cut off: keep whichever is the working one.
if docker inspect napalert-old > /dev/null 2>&1; then
  if docker inspect napalert > /dev/null 2>&1; then docker rm -f napalert-old > /dev/null; else docker rename napalert-old napalert; fi
fi

if docker inspect napalert > /dev/null 2>&1; then
  docker rename napalert napalert-old
  docker stop napalert-old > /dev/null
fi

put_back() {
  echo "The new version didn't start. Its log:"
  docker logs --tail 80 napalert || true
  docker rm -f napalert > /dev/null 2>&1 || true
  if docker inspect napalert-old > /dev/null 2>&1; then
    docker rename napalert-old napalert
    docker start napalert > /dev/null
    echo "The version before it is running again."
  fi
  exit 1
}

docker run -d --name napalert --network "$network" -p 80:80 --restart unless-stopped --env-file app.env \
  --cap-drop ALL --cap-add NET_BIND_SERVICE --security-opt no-new-privileges --log-opt max-size=10m --log-opt max-file=3 "napalert:$sha" || put_back

for _ in $(seq 60); do
  if curl -fsS -o /dev/null http://localhost/up 2> /dev/null; then
    docker rm napalert-old > /dev/null 2>&1 || true
    # Keep the last few images, in case of a rollback.
    docker images napalert --format '{{.ID}}' | awk '!seen[$0]++' | tail -n +4 | xargs -r docker rmi > /dev/null 2>&1 || true
    echo "Running $sha"
    exit 0
  fi
  sleep 2
done
put_back
