#!/usr/bin/env bash
# Build both service images, push them, and apply the dev environment.
#
#   infra/deploy.sh                  build, push, then show the plan and ask
#   infra/deploy.sh -auto-approve    same, without the question
#
# Needs: docker, terraform, gcloud (signed in), and infra/bootstrap applied once.
set -euo pipefail

repo_root="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
cd "$repo_root"

# The image path and region come from the bootstrap root's outputs.
terraform -chdir=infra/bootstrap init -input=false >/dev/null
image_repository="$(terraform -chdir=infra/bootstrap output -raw image_repository)"
registry_host="${image_repository%%/*}"

# Tag images with the commit they were built from. If there are uncommitted
# changes, say so in the tag, so a tag never claims to be a commit it is not.
tag="$(git rev-parse --short=12 HEAD)"
if [[ -n "$(git status --porcelain)" ]]; then
  tag="${tag}-dirty-$(date +%Y%m%d%H%M%S)"
fi
echo "Image tag: ${tag}"

# Short-lived token from gcloud, passed on stdin so it never appears in
# the process list or shell history.
gcloud auth print-access-token |
  docker login --username oauth2accesstoken --password-stdin "https://${registry_host}"

for service in orchestrator gateway; do
  image="${image_repository}/${service}:${tag}"
  echo "Building ${image}"
  # Cloud Run runs x86-64. Without --platform, an Apple Silicon Mac would
  # build an ARM image that fails to start there.
  docker build --platform linux/amd64 --tag "${image}" "${service}"
  docker push "${image}"
done

terraform -chdir=infra/envs/dev init -input=false >/dev/null
terraform -chdir=infra/envs/dev apply -input=false -var "image_tag=${tag}" "$@"

orchestrator_url="$(terraform -chdir=infra/envs/dev output -raw orchestrator_url)"
gateway_url="$(terraform -chdir=infra/envs/dev output -raw gateway_url)"

echo
echo "Health checks:"
# The orchestrator is public.
curl --fail --silent --show-error --write-out "  orchestrator %{http_code}\n" --output /dev/null \
  "${orchestrator_url}/health"
# The gateway is private: the request carries your Google identity token.
curl --fail --silent --show-error --write-out "  gateway      %{http_code}\n" --output /dev/null \
  --header "Authorization: Bearer $(gcloud auth print-identity-token)" \
  "${gateway_url}/health"