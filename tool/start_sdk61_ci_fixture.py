"""Owned loopback Auth/REST/Storage for the three SDK61 integration suites.

Loads schema-only snapshots, migration versions and the card capability catalog.
Business and Auth user rows are created by the tests. Credentials are generated locally and never saved
in the repository or printed. This is not a Supabase deployment tool.
"""
import argparse
import base64
import gzip
import hashlib
import hmac
import json
import os
from pathlib import Path
import secrets
import socket
import subprocess
import tempfile
import time
import urllib.request

ROOT = Path(__file__).resolve().parent.parent
FIXTURE = ROOT / "tool/fixtures/sdk61"
PREFIX = "sko-ci176-sdk61"
LABEL = "com.sko.test-fixture=176-sdk61"
DATABASES = ["permissions61_invoice_scoped_root_1", "permissions61_employee_resources", "permissions61_trade_documents_1"]
NAMES = [PREFIX + "-db"] + [PREFIX + "-" + str(port) for port in [59010, 59011, 59020, 59021, 59022, 59030, 59031]]


def run(args, data=None, check=True):
    result = subprocess.run(args, input=data, capture_output=True)
    if check and result.returncode:
        # Never echo docker arguments, environment files or connection strings.
        raise RuntimeError("SDK61 fixture command failed: " + " ".join(args[:2]))
    return result


def cleanup():
    for name in reversed(NAMES):
        result = run(["docker", "inspect", "--format", '{{index .Config.Labels "com.sko.test-fixture"}}', name], check=False)
        if result.returncode == 0:
            if result.stdout.strip() != b"176-sdk61":
                raise RuntimeError("Refusing to remove an unowned container")
            run(["docker", "rm", "-fv", name])
    result = run(["docker", "network", "inspect", "--format", '{{index .Labels "com.sko.test-fixture"}}', PREFIX], check=False)
    if result.returncode == 0 and result.stdout.strip() == b"176-sdk61":
        run(["docker", "network", "rm", PREFIX], check=False)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--local-smoke", action="store_true")
    parser.add_argument("--cleanup", action="store_true")
    args = parser.parse_args()
    if args.cleanup:
        cleanup()
        return
    if os.environ.get("GITHUB_ACTIONS") != "true" and not args.local_smoke:
        raise RuntimeError("CI only; local execution requires --local-smoke")
    for name in NAMES:
        if run(["docker", "inspect", name], check=False).returncode == 0:
            raise RuntimeError("Refusing to replace an existing container")
    for port in [59010, 59011, 59020, 59021, 59022, 59030, 59031]:
        with socket.socket() as sock:
            if sock.connect_ex(("127.0.0.1", port)) == 0:
                raise RuntimeError("Owned fixture port is already occupied")
    runtime = Path(tempfile.mkdtemp(prefix="sko-sdk61-ci-"))
    runtime.chmod(0o700)
    password, jwt_secret = secrets.token_hex(24), secrets.token_hex(32)

    def jwt(role):
        def part(value):
            return base64.urlsafe_b64encode(json.dumps(value, separators=(",", ":")).encode()).rstrip(b"=")
        body = part({"alg": "HS256", "typ": "JWT"}) + b"." + part({"role": role, "iss": "supabase", "exp": 4102444800})
        return (body + b"." + base64.urlsafe_b64encode(hmac.new(jwt_secret.encode(), body, hashlib.sha256).digest()).rstrip(b"=")).decode()

    network = run(["docker", "network", "inspect", "--format", '{{index .Labels "com.sko.test-fixture"}}', PREFIX], check=False)
    if network.returncode == 0:
        if network.stdout.strip() != b"176-sdk61":
            raise RuntimeError("Refusing to use an unowned fixture network")
    else:
        run(["docker", "network", "create", "--label", LABEL, PREFIX])

    def container(name, image, env, port=None, internal=None):
        env_file = runtime / (name + ".env")
        env_file.write_text("\n".join(k + "=" + v for k, v in env.items()) + "\n")
        env_file.chmod(0o600)
        command = ["docker", "run", "-d", "--label", LABEL, "--name", name, "--network", PREFIX, "--env-file", str(env_file)]
        if port:
            command += ["-p", f"127.0.0.1:{port}:{internal}"]
        run(command + [image])

    db_container = PREFIX + "-db"
    try:
        container(db_container, "postgres:17", {"POSTGRES_PASSWORD": password})
        for _ in range(60):
            if run(["docker", "exec", db_container, "pg_isready", "-U", "postgres"], check=False).returncode == 0:
                break
            time.sleep(1)
        else:
            raise RuntimeError("Fixture Postgres did not become ready")

        def sql(database, source):
            run(["docker", "exec", "-i", db_container, "psql", "-Xq", "-v", "ON_ERROR_STOP=1", "-U", "postgres", "-d", database], source.encode())

        for role in json.loads((FIXTURE / "roles.json").read_text()):
            name = '"' + role["name"].replace('"', '""') + '"'
            flags = " ".join(("" if role[field] else "NO") + sql_name for field, sql_name in [("superuser", "SUPERUSER"), ("inherit", "INHERIT"), ("createrole", "CREATEROLE"), ("createdb", "CREATEDB"), ("login", "LOGIN"), ("replication", "REPLICATION"), ("bypassrls", "BYPASSRLS")])
            sql("postgres", f"CREATE ROLE {name} {flags};")
        manifest = json.loads((FIXTURE / "manifest.json").read_text())
        for database in DATABASES:
            name = database + ".sql.gz"
            source = gzip.decompress((FIXTURE / name).read_bytes())
            if hashlib.sha256(source).hexdigest() != manifest["files"][name]["sha256"]:
                raise RuntimeError("Fixture schema digest mismatch")
            sql("postgres", 'CREATE DATABASE "' + database + '";')
            sql(database, source.decode())
        # Bucket definitions only; no stored objects or owners are imported.
        sql(DATABASES[1], "INSERT INTO storage.buckets(id,name,public) VALUES " + ",".join(
            "('" + name + "','" + name + "',false)" for name in
            ["vehicle-documents", "company-required-documents", "worker-documents", "qualification-certificates"]
        ) + ";")

        for database, auth_port, rest_port in zip(DATABASES, [59010, 59020, 59030], [59011, 59021, 59031]):
            uri = f"postgres://postgres:{password}@{db_container}:5432/{database}"
            container(PREFIX + "-" + str(auth_port), "public.ecr.aws/supabase/gotrue:v2.198.0", {
                "API_EXTERNAL_URL": f"http://127.0.0.1:{auth_port}", "GOTRUE_SITE_URL": f"http://127.0.0.1:{auth_port}",
                "GOTRUE_API_HOST": "0.0.0.0", "GOTRUE_API_PORT": "9999", "GOTRUE_DB_DRIVER": "postgres", "GOTRUE_DB_DATABASE_URL": uri + "?search_path=auth",
                "GOTRUE_DB_MIGRATIONS_PATH": "/usr/local/etc/auth/migrations", "GOTRUE_DB_NAMESPACE": "auth", "GOTRUE_JWT_SECRET": jwt_secret, "GOTRUE_JWT_AUD": "authenticated", "GOTRUE_JWT_DEFAULT_GROUP_NAME": "authenticated", "GOTRUE_JWT_ADMIN_ROLES": "service_role",
                "GOTRUE_DISABLE_SIGNUP": "false", "GOTRUE_EXTERNAL_EMAIL_ENABLED": "true", "GOTRUE_MAILER_AUTOCONFIRM": "true",
            }, auth_port, 9999)
            container(PREFIX + "-" + str(rest_port), "public.ecr.aws/supabase/postgrest:v16.4", {
                "PGRST_DB_URI": uri, "PGRST_DB_SCHEMAS": "public", "PGRST_DB_ANON_ROLE": "anon", "PGRST_JWT_SECRET": jwt_secret,
                "PGRST_SERVER_HOST": "0.0.0.0", "PGRST_SERVER_PORT": "3000",
            }, rest_port, 3000)
        container(PREFIX + "-59022", "public.ecr.aws/supabase/storage-api:v1.82.1", {
            "DATABASE_URL": f"postgres://postgres:{password}@{db_container}:5432/{DATABASES[1]}", "AUTH_JWT_SECRET": jwt_secret,
            "ANON_KEY": jwt("anon"), "SERVICE_KEY": jwt("service_role"), "TENANT_ID": "sdk61-ci", "GLOBAL_S3_BUCKET": "sdk61-ci",
            "STORAGE_BACKEND": "file", "FILE_STORAGE_BACKEND_PATH": "/tmp/sdk61-files", "S3_PROTOCOL_ENABLED": "false", "VECTOR_ENABLED": "false",
            "VECTOR_STORE_MIGRATIONS_ENABLED": "false", "ENABLE_IMAGE_TRANSFORMATION": "false", "IMAGE_TRANSFORMATION_ENABLED": "false",
            "FILE_SIZE_LIMIT": "52428800", "REGION": "local",
        }, 59022, 5000)
        for port, endpoint in [(59010, "/health"), (59020, "/health"), (59030, "/health"), (59011, "/"), (59021, "/"), (59031, "/"), (59022, "/status")]:
            for _ in range(60):
                try:
                    with urllib.request.urlopen(f"http://127.0.0.1:{port}{endpoint}", timeout=2):
                        break
                except (OSError, urllib.error.URLError):
                    time.sleep(1)
            else:
                raise RuntimeError(f"SDK61 fixture service did not become ready on {port}")
        config = runtime / "invoice-runtime.json"
        config.write_text(json.dumps({"database": DATABASES[0], "authUrl": "http://127.0.0.1:59010", "restUrl": "http://127.0.0.1:59011"}))
        settings = {"SKO_SDK61_DB_CONTAINER": db_container, "SKO_INVOICE61_RUNTIME_PATH": str(config)}
        (runtime / "settings.json").write_text(json.dumps(settings))
        if os.environ.get("GITHUB_ENV"):
            with open(os.environ["GITHUB_ENV"], "a") as output:
                output.write("\n".join(k + "=" + v for k, v in settings.items()) + "\n")
        print("SDK61 loopback fixture ready; settings: " + str(runtime / "settings.json"))
    except BaseException:
        cleanup()
        raise


if __name__ == "__main__":
    main()
