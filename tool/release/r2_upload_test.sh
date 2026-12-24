#!/bin/bash
# Self-check of r2_upload.sh, run by ci.yml, against a local HTTP server standing in for R2: only a 200 as the final
# answer is an upload. A refusal, a server error that outlasts the retries or a bucket that cannot be reached fails;
# a passing 503 is retried. With --retry, curl 8.14.1 exits 0 on a 403: a wrapper makes any curl always exit 0, so
# the check does not depend on the runner's version.
set -euo pipefail
cd "$(dirname "$0")/../.."
fails() { if "$@" > /dev/null 2>&1; then echo "passed but should fail: $*"; exit 1; fi; }

# PUT /bucket/<key>: a number -> that status, "flaky" -> 503 the first time, then 200.
port=$(python3 -I -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
python3 -I - "$port" > /dev/null 2>&1 <<'PY' &
import http.server, sys
flaky = [503]
class R2(http.server.BaseHTTPRequestHandler):
    def do_PUT(self):
        self.rfile.read(int(self.headers["Content-Length"]))
        key = self.path.rsplit("/", 1)[-1]
        status = int(key) if key.isdigit() else flaky.pop() if flaky else 200
        body = b"" if status == 200 else b"<Error/>"
        self.send_response(status)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
http.server.HTTPServer(("127.0.0.1", int(sys.argv[1])), R2).serve_forever()
PY
server=$!
tmp=$(mktemp -d)
trap 'kill "$server" 2> /dev/null || true; rm -rf "$tmp"' EXIT
for _ in $(seq 50); do curl --silent --head --output /dev/null "http://127.0.0.1:$port/" && break; sleep 0.1; done

printf '#!/bin/bash\n"%s" "$@" || true\n' "$(command -v curl)" > "$tmp/curl"
chmod +x "$tmp/curl"
export PATH="$tmp:$PATH"
export R2_ACCESS_KEY_ID=test R2_SECRET_ACCESS_KEY=test R2_ACCOUNT_ID=test R2_BUCKET=bucket
export R2_ENDPOINT="http://127.0.0.1:$port"
upload() { tool/release/r2_upload.sh tool/release/r2_upload.sh "$1" text/plain 'public, max-age=300'; }
upload 200 > /dev/null
upload flaky > /dev/null
for status in 403 500 503; do fails upload "$status"; done
kill "$server"
wait "$server" 2> /dev/null || true
fails upload 200
echo "r2_upload.sh ok"
