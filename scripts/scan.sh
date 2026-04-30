#!/usr/bin/env bash
# Scan the built image with Trivy and Grype for known CVEs.
# Usage: ./scripts/scan.sh [image-name]
set -euo pipefail

IMAGE="${1:-springboot-hardened-image:latest}"

echo "=== Building image: ${IMAGE} ==="
docker build -t "${IMAGE}" .

echo ""
echo "=== Trivy scan ==="
if command -v trivy &>/dev/null; then
  trivy image \
    --severity HIGH,CRITICAL \
    --exit-code 1 \
    --ignore-unfixed \
    "${IMAGE}"
else
  echo "trivy not found — install from https://github.com/aquasecurity/trivy"
fi

echo ""
echo "=== Grype scan ==="
if command -v grype &>/dev/null; then
  grype "${IMAGE}" --fail-on high
else
  echo "grype not found — install from https://github.com/anchore/grype"
fi

echo ""
echo "=== CIS benchmark (Docker Bench) ==="
echo "Run separately: docker run --rm -it --net host --pid host --userns host --cap-add audit_control \\"
echo "  -v /etc:/etc:ro -v /lib/systemd/system:/lib/systemd/system:ro \\"
echo "  -v /usr/bin/containerd:/usr/bin/containerd:ro \\"
echo "  -v /var/lib:/var/lib:ro -v /var/run/docker.sock:/var/run/docker.sock:ro \\"
echo "  docker/docker-bench-security"
