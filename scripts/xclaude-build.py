#!/usr/bin/env python3
"""Runs a build through xclaude's MCP server, the way Claude Code does, for use without Claude.

usage: xclaude-build.py <path to xclaude> [platform] [configuration]
"""
import json, os, subprocess, sys, time

xclaude = sys.argv[1]
platform = sys.argv[2] if len(sys.argv) > 2 else "iOS"
configuration = sys.argv[3] if len(sys.argv) > 3 else "debug"
project = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
server = subprocess.Popen([xclaude], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, cwd=project)
request_id = 0


def request(method, params):
    global request_id
    request_id += 1
    message = {"jsonrpc": "2.0", "id": request_id, "method": method, "params": params}
    server.stdin.write(json.dumps(message) + "\n")
    server.stdin.flush()
    for line in server.stdout:
        try:
            reply = json.loads(line)
        except ValueError:
            continue
        if reply.get("id") == request_id:
            if "error" in reply:
                sys.exit(f"xclaude: {reply['error']['message']}")
            return reply["result"]
    sys.exit("xclaude exited unexpectedly")


def tool(name, **arguments):
    return json.loads(request("tools/call", {"name": name, "arguments": arguments})["content"][0]["text"])


def value(result, *names):
    return next((result[n] for n in names if result.get(n) is not None), None)


request("initialize", {"protocolVersion": "2024-11-05", "capabilities": {}, "clientInfo": {"name": "xclaude-build", "version": "1"}})
start = tool("build_start", platform=platform, configuration=configuration, path=project)
job = value(start, "job_id", "jobId")
if not job:
    sys.exit(f"xclaude could not start the build: {start.get('error')}\nFor iPhone builds, check signing with its configure_signing tool.")
while True:
    logs = tool("build_logs", job_id=job, clear=True)
    for line in logs.get("lines", []):
        print(line, flush=True)
    status = tool("build_status", job_id=job)
    if status.get("status") in ("success", "failed", "cancelled"):
        break
    time.sleep(2)
for line in tool("build_logs", job_id=job, clear=True).get("lines", []):
    print(line)
print(json.dumps(status, indent=2))
server.stdin.close()
sys.exit(status["status"] != "success")
