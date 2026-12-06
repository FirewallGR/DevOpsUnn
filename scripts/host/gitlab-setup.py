#!/usr/bin/env python3
"""Настроить GitLab.com проект: protected-ветка, runner token, CI variables. Не печатает секреты."""
from __future__ import annotations

import json
import os
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request

API = "https://gitlab.com/api/v4"
PROJECT = "meowmure/devopsunn"


def git_token() -> str:
    env = os.environ.get("GITLAB_TOKEN") or os.environ.get("GL_TOKEN")
    if env:
        return env
    raw = subprocess.check_output(
        ["git", "credential", "fill"],
        input="protocol=https\nhost=gitlab.com\n\n",
        text=True,
    )
    for line in raw.splitlines():
        if line.startswith("password="):
            return line.split("=", 1)[1]
    raise SystemExit("no gitlab.com credentials in git credential helper")


def api(method: str, path: str, token: str, data=None, form=False):
    url = API + path
    body = None
    headers = {}
    if data is not None:
        if form:
            body = urllib.parse.urlencode(data).encode()
            headers["Content-Type"] = "application/x-www-form-urlencoded"
        else:
            body = json.dumps(data).encode()
            headers["Content-Type"] = "application/json"
    headers = dict(headers)
    if token.startswith("glpat-") or token.startswith("gldt-"):
        headers["PRIVATE-TOKEN"] = token
    else:
        headers["Authorization"] = "Bearer " + token
    req = urllib.request.Request(url, data=body, method=method, headers=headers)
    try:
        with urllib.request.urlopen(req) as resp:
            raw = resp.read()
            return json.loads(raw.decode() or "null")
    except urllib.error.HTTPError as e:
        err = e.read().decode()
        print(f"HTTP {e.code} {method} {path}: {err[:300]}", file=sys.stderr)
        if e.code in (400, 409) and "already" in err.lower():
            return {"_already": True, "_body": err}
        raise


def main() -> None:
    token = git_token()
    encoded = urllib.parse.quote(PROJECT, safe="")
    proj = api("GET", f"/projects/{encoded}", token)
    pid = proj["id"]
    print(f"PROJECT_ID={pid}")
    print(f"PATH={proj.get('path_with_namespace')}")
    print(f"DEFAULT_BRANCH={proj.get('default_branch')}")

    # protect course-release
    r = api(
        "POST",
        f"/projects/{pid}/protected_branches",
        token,
        {
            "name": "course-release",
            "push_access_level": 40,
            "merge_access_level": 40,
            "allow_force_push": False,
        },
        form=True,
    )
    print("PROTECTED_BRANCH=" + ("ok" if not r.get("_already") else "exists"))

    # runner
    runner = api(
        "POST",
        "/user/runners",
        token,
        {
            "runner_type": "project_type",
            "project_id": pid,
            "description": "course-wsl-shell",
            "paused": "false",
            "locked": "true",
            "run_untagged": "false",
            "tag_list": "course",
            "access_level": "ref_protected",
        },
        form=True,
    )
    runner_token = runner.get("token")
    if not runner_token:
        print("RUNNER_CREATE_FAILED")
        print(json.dumps({k: runner.get(k) for k in runner if k != "token"}))
        return
    out = os.path.expanduser("~/.course-gitlab-runner-token")
    # write on Windows user profile via env
    dest = os.environ.get("RUNNER_TOKEN_FILE", out)
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    with open(dest, "w", encoding="utf-8") as f:
        f.write(runner_token)
    os.chmod(dest, 0o600)
    print(f"RUNNER_ID={runner.get('id')}")
    print(f"RUNNER_TOKEN_FILE={dest}")

    # default branch after first push may fail; try
    api("PUT", f"/projects/{pid}", token, {"default_branch": "course-release"})
    print("DEFAULT_BRANCH_SET=course-release")


if __name__ == "__main__":
    main()
