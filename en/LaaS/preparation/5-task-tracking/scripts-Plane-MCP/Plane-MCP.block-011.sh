# Source: Plane-MCP.md
# Individual documented step; use the specified shell/user and preserve variables between steps.
(
  set -a
  . /home/agent/.config/agent-mcp/plane/env
  set +a
  /usr/bin/python3 - <<'PLANE_CHECK'
import json, os, urllib.request, urllib.error
from urllib.parse import quote
base = os.environ['PLANE_BASE_URL'].rstrip('/')
slug = os.environ['PLANE_WORKSPACE_SLUG']
url = base + '/api/v1/workspaces/' + quote(slug, safe='') + '/projects/'
request = urllib.request.Request(url, headers={'x-api-key': os.environ['PLANE_API_KEY']})
try:
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
    with opener.open(request, timeout=15) as response:
        data = json.load(response)
        print('Workspace projects API: HTTP', response.status)
        projects = data if isinstance(data, list) else data.get('results', [])
        print('Projects returned on this page:', len(projects))
except urllib.error.HTTPError as error:
    print('Workspace projects API: HTTP', error.code)
    raise SystemExit(1)
except (urllib.error.URLError, TimeoutError):
    print('Network error: check Plane URL and WSL connectivity')
    raise SystemExit(1)
PLANE_CHECK
)
