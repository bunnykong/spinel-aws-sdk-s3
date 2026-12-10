"""Run one scenario and report that child's peak resident memory in bytes."""
import os
import sys

pid = os.fork()
if pid == 0:
    os.execvp(sys.argv[1], sys.argv[1:])
_, status, usage = os.wait4(pid, 0)
factor = 1 if sys.platform == "darwin" else 1024
print(f"peak_rss_bytes={usage.ru_maxrss * factor}", file=sys.stderr)
code = os.waitstatus_to_exitcode(status)
sys.exit(code if code >= 0 else 128 - code)
