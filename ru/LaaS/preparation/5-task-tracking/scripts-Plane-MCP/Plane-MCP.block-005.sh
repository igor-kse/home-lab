# Source: Plane-MCP.md
# Individual documented step; use the specified shell/user and preserve variables between steps.
uv_install_dir="$(mktemp -d)"
curl --fail --location --silent --show-error https://astral.sh/uv/install.sh -o "$uv_install_dir/install.sh"
less "$uv_install_dir/install.sh"
