# Source: Plane-MCP.md
# Individual documented step; use the specified shell/user and preserve variables between steps.
UV_INSTALL_DIR=/home/agent/.local/bin UV_NO_MODIFY_PATH=1 sh "$uv_install_dir/install.sh"
rm -- "$uv_install_dir/install.sh"
rmdir -- "$uv_install_dir"
unset uv_install_dir
/home/agent/.local/bin/uv --version
/home/agent/.local/bin/uvx --version
