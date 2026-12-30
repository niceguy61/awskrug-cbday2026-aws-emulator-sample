import html
import os
import threading
import time
import webbrowser
from collections import deque
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs

import boto3
from botocore.exceptions import BotoCoreError, ClientError

ENDPOINT = os.environ.get("AWS_ENDPOINT_URL", "https://127.0.0.1:9297")
REGION = os.environ.get("AWS_REGION", "us-east-1")
CA_BUNDLE = os.environ.get("AWS_CA_BUNDLE") or True
BUCKET = os.environ.get("DEMO_BUCKET", "demo-emulator-bucket-001")
TABLE = os.environ.get("DEMO_TABLE", "demo-notes")
QUEUE = os.environ.get("DEMO_QUEUE", "demo-queue")
AUTO_SEED_DEFAULT = os.environ.get("AUTO_SEED", "1") not in ("0", "false", "False")
AUTO_SEED_INTERVAL = max(1, int(os.environ.get("AUTO_SEED_INTERVAL_SECONDS", "5")))
LOG_FILE = Path(os.environ.get("SAMPLE_LOG_FILE", "logs/sample-app.log"))
APP_PORT = int(os.environ.get("APP_PORT", "8080"))
APP_HOST = os.environ.get("APP_HOST", "127.0.0.1")

_recent_logs = deque(maxlen=120)
_log_lock = threading.Lock()


def log_event(message):
    timestamp = datetime.now(timezone.utc).astimezone().isoformat(timespec="seconds")
    line = f"[{timestamp}] {message}"
    with _log_lock:
        _recent_logs.append(line)
        print(line, flush=True)
        try:
            LOG_FILE.parent.mkdir(parents=True, exist_ok=True)
            with LOG_FILE.open("a", encoding="utf-8") as f:
                f.write(line + "\n")
        except OSError:
            pass
    return line


def client(service):
    return boto3.client(
        service,
        endpoint_url=ENDPOINT,
        region_name=REGION,
        verify=CA_BUNDLE,
    )


def esc(value):
    return html.escape(str(value), quote=True)


class AutoSeeder:
    def __init__(self):
        self._stop = threading.Event()
        self._thread = None
        self.count = 0
        self.last_error = ""
        self.started_at = ""

    @property
    def running(self):
        return self._thread is not None and self._thread.is_alive()

    def start(self):
        if self.running:
            log_event("auto-seed already running")
            return
        self._stop.clear()
        self.started_at = datetime.now().astimezone().isoformat(timespec="seconds")
        self._thread = threading.Thread(target=self._loop, name="auto-seeder", daemon=True)
        self._thread.start()
        log_event(f"auto-seed started interval={AUTO_SEED_INTERVAL}s endpoint={ENDPOINT}")

    def stop(self):
        self._stop.set()
        log_event("auto-seed stop requested")

    def _loop(self):
        while not self._stop.is_set():
            self.count += 1
            seq = self.count
            stamp = datetime.now().astimezone().isoformat(timespec="seconds")
            try:
                client("s3").put_object(
                    Bucket=BUCKET,
                    Key=f"auto/{seq:06d}.txt",
                    Body=f"auto seed #{seq} at {stamp}\n".encode("utf-8"),
                    ContentType="text/plain",
                )
                client("dynamodb").put_item(
                    TableName=TABLE,
                    Item={
                        "id": {"S": f"auto-{seq:06d}"},
                        "title": {"S": f"auto seed #{seq} at {stamp}"},
                    },
                )
                sqs = client("sqs")
                queue_url = sqs.get_queue_url(QueueName=QUEUE)["QueueUrl"]
                sqs.send_message(
                    QueueUrl=queue_url,
                    MessageBody=f"auto seed #{seq} at {stamp}",
                )
                self.last_error = ""
                log_event(
                    f"auto-seed #{seq} inserted s3=auto/{seq:06d}.txt "
                    f"dynamodb=auto-{seq:06d} sqs=message " + network_summary()
                )
            except Exception as exc:
                self.last_error = str(exc)
                log_event(f"auto-seed #{seq} ERROR {exc}")

            self._stop.wait(AUTO_SEED_INTERVAL)
        log_event("auto-seed stopped")


AUTO_SEEDER = AutoSeeder()


def load_state():
    state = {"s3": [], "hello": "", "notes": [], "messages": [], "errors": []}

    try:
        s3 = client("s3")
        result = s3.list_objects_v2(Bucket=BUCKET, MaxKeys=50)
        state["s3"] = [item["Key"] for item in result.get("Contents", [])]
        try:
            obj = s3.get_object(Bucket=BUCKET, Key="hello.txt")
            state["hello"] = obj["Body"].read().decode("utf-8", errors="replace")
        except Exception:
            state["hello"] = "(hello.txt not found)"
    except Exception as exc:
        state["errors"].append(f"S3: {exc}")

    try:
        dynamodb = client("dynamodb")
        result = dynamodb.scan(TableName=TABLE, Limit=50)
        for item in result.get("Items", []):
            state["notes"].append(
                {
                    "id": item.get("id", {}).get("S", ""),
                    "title": item.get("title", {}).get("S", ""),
                }
            )
        state["notes"].sort(key=lambda n: n["id"])
    except Exception as exc:
        state["errors"].append(f"DynamoDB: {exc}")

    try:
        sqs = client("sqs")
        queue_url = sqs.get_queue_url(QueueName=QUEUE)["QueueUrl"]
        result = sqs.receive_message(
            QueueUrl=queue_url,
            MaxNumberOfMessages=10,
            VisibilityTimeout=0,
            WaitTimeSeconds=0,
        )
        state["messages"] = [m.get("Body", "") for m in result.get("Messages", [])]
    except Exception as exc:
        state["errors"].append(f"SQS: {exc}")

    return state


def _tag_name(resource):
    for tag in resource.get("Tags", []):
        if tag.get("Key") == "Name":
            return tag.get("Value", "")
    return ""


def load_network():
    network = {"vpcs": [], "subnets": [], "security_groups": [], "instances": [], "errors": []}
    try:
        ec2 = client("ec2")
        for vpc in ec2.describe_vpcs().get("Vpcs", []):
            network["vpcs"].append({
                "id": vpc.get("VpcId", ""),
                "name": _tag_name(vpc),
                "cidr": vpc.get("CidrBlock", ""),
                "default": vpc.get("IsDefault", False),
            })
        for subnet in ec2.describe_subnets().get("Subnets", []):
            network["subnets"].append({
                "id": subnet.get("SubnetId", ""),
                "name": _tag_name(subnet),
                "cidr": subnet.get("CidrBlock", ""),
                "az": subnet.get("AvailabilityZone", ""),
                "vpc_id": subnet.get("VpcId", ""),
                "public_ip": subnet.get("MapPublicIpOnLaunch", False),
            })
        for sg in ec2.describe_security_groups().get("SecurityGroups", []):
            network["security_groups"].append({
                "id": sg.get("GroupId", ""),
                "name": sg.get("GroupName", ""),
                "vpc_id": sg.get("VpcId", ""),
                "ingress": len(sg.get("IpPermissions", [])),
                "egress": len(sg.get("IpPermissionsEgress", [])),
            })
        reservations = ec2.describe_instances().get("Reservations", [])
        for reservation in reservations:
            for inst in reservation.get("Instances", []):
                network["instances"].append({
                    "id": inst.get("InstanceId", ""),
                    "name": _tag_name(inst),
                    "state": inst.get("State", {}).get("Name", ""),
                    "type": inst.get("InstanceType", ""),
                    "subnet_id": inst.get("SubnetId", ""),
                    "private_ip": inst.get("PrivateIpAddress", ""),
                    "public_ip": inst.get("PublicIpAddress", ""),
                })
    except Exception as exc:
        network["errors"].append(f"EC2 network: {exc}")
    return network


def network_summary():
    network = load_network()
    if network["errors"]:
        return "network_error=" + "; ".join(network["errors"])
    demo_vpcs = [v for v in network["vpcs"] if v["name"] == "demo-vpc"]
    demo_subnets = [s for s in network["subnets"] if s["name"].startswith("demo-")]
    demo_sgs = [g for g in network["security_groups"] if g["name"].startswith("demo-")]
    demo_instances = [i for i in network["instances"] if i["name"] == "demo-ec2"]
    instance_state = demo_instances[0]["state"] if demo_instances else "none"
    return (
        f"network vpc={len(demo_vpcs)} subnets={len(demo_subnets)} "
        f"security_groups={len(demo_sgs)} ec2={len(demo_instances)} ec2_state={instance_state}"
    )


def render(message=""):
    state = load_state()
    errors = "".join(f"<li>{esc(e)}</li>" for e in state["errors"])
    error_box = f'<section class="error"><b>Errors</b><ul>{errors}</ul></section>' if errors else ""
    s3_items = "".join(f"<li>{esc(x)}</li>" for x in state["s3"][-20:]) or "<li>No objects yet</li>"
    notes = "".join(
        f"<li><b>{esc(n['id'])}</b> - {esc(n['title'])}</li>" for n in state["notes"][-20:]
    ) or "<li>No notes yet</li>"
    messages = "".join(f"<li>{esc(m)}</li>" for m in state["messages"]) or "<li>No visible messages</li>"
    logs = "\n".join(list(_recent_logs)[-30:])
    notice = f'<p class="notice">{esc(message)}</p>' if message else ""
    auto_status = "RUNNING" if AUTO_SEEDER.running else "STOPPED"
    network = load_network()
    vpc_items = "".join(
        f"<li><b>{esc(v['name'] or '(no name)')}</b> {esc(v['id'])} {esc(v['cidr'])}</li>"
        for v in network["vpcs"] if v["name"] == "demo-vpc"
    ) or "<li>No demo VPC yet. Run terraform apply.</li>"
    subnet_items = "".join(
        f"<li><b>{esc(x['name'])}</b> {esc(x['cidr'])} {esc(x['az'])} public_ip={esc(x['public_ip'])}</li>"
        for x in network["subnets"] if x["name"].startswith("demo-")
    ) or "<li>No demo subnets yet</li>"
    sg_items = "".join(
        f"<li><b>{esc(g['name'])}</b> {esc(g['id'])} ingress={esc(g['ingress'])} egress={esc(g['egress'])}</li>"
        for g in network["security_groups"] if g["name"].startswith("demo-")
    ) or "<li>No demo security groups yet</li>"
    instance_items = "".join(
        f"<li><b>{esc(i['name'])}</b> {esc(i['id'])} {esc(i['state'])} {esc(i['type'])} private={esc(i['private_ip'])} public={esc(i['public_ip'])}</li>"
        for i in network["instances"] if i["name"] == "demo-ec2"
    ) or "<li>No demo EC2 record yet</li>"
    network_errors = "".join(f"<li>{esc(e)}</li>" for e in network["errors"])

    return f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>AWS Emulator Sample App</title>
<style>
body{{font-family:system-ui,-apple-system,Segoe UI,sans-serif;margin:0;background:#f6f7f9;color:#17202a}}
main{{max-width:1120px;margin:0 auto;padding:28px 18px 44px}}
h1{{margin:0 0 8px;font-size:32px}} .sub{{color:#5b6770;line-height:1.55}}
.grid{{display:grid;grid-template-columns:repeat(auto-fit,minmax(290px,1fr));gap:16px;margin-top:20px}}
.card{{background:white;border:1px solid #dde3e8;border-radius:18px;padding:18px;box-shadow:0 8px 24px rgba(0,0,0,.06)}}
.tag{{display:inline-block;font-size:12px;font-weight:800;letter-spacing:.06em;color:#fff;border-radius:999px;padding:4px 9px}}
.s3{{background:#2f9e6e}}.db{{background:#4059c7}}.sqs{{background:#d94f70}}.auto{{background:#17202a}}
code{{background:#eef2f5;border-radius:6px;padding:2px 5px;word-break:break-all}}
pre{{white-space:pre-wrap;background:#101820;color:#d7f7df;border-radius:12px;padding:12px;max-height:340px;overflow:auto}}
input{{width:100%;box-sizing:border-box;padding:10px;border:1px solid #ccd6dd;border-radius:10px;margin:8px 0}}
button{{border:0;border-radius:10px;padding:10px 14px;background:#17202a;color:white;font-weight:700;cursor:pointer;margin-right:6px}}
.notice{{background:#e8f6ef;border:1px solid #9fd8bb;border-radius:12px;padding:12px}}
.error{{background:#fff0f0;border:1px solid #ffb3b3;border-radius:12px;padding:12px;margin-top:16px}}
.row{{display:flex;flex-wrap:wrap;gap:8px;align-items:center}}
</style>
</head>
<body><main>
<h1>AWS Emulator Sample App</h1>
<p class="sub">Terraform created these resources in the local emulator at <code>{esc(ENDPOINT)}</code>. This page reads them through boto3. No real AWS account is used.</p>
{notice}{error_box}
<section class="card" style="margin-top:18px">
<span class="tag auto">AUTO SEED</span>
<h2>{auto_status} | every {AUTO_SEED_INTERVAL}s | inserted {AUTO_SEEDER.count} rounds</h2>
<p class="sub">Each round inserts one S3 object, one DynamoDB note, and one SQS message. The same log lines go to stdout, so they appear in the PowerShell window, the log file, and <code>docker logs</code> when the app runs as a container.</p>
<div class="row">
<form method="post" action="/auto/start"><button>Start auto-seed</button></form>
<form method="post" action="/auto/stop"><button>Stop auto-seed</button></form>
<form method="get" action="/"><button>Refresh</button></form>
</div>
<p class="sub">Last error: {esc(AUTO_SEEDER.last_error or "none")}</p>
<h3>Service log</h3>
<pre>{esc(logs)}</pre>
</section>

<section class="card" style="margin-top:16px">
<span class="tag auto">VPC / SUBNET / SG / EC2</span>
<h2>Network records in the emulator</h2>
<p class="sub">These are control-plane records. No real VM boots, no SSH/RDP works, and no traffic flows through the VPC, NAT, ALB, or security groups in the emulator.</p>
<div class="grid">
<div><h3>VPC</h3><ul>{vpc_items}</ul></div>
<div><h3>Subnets</h3><ul>{subnet_items}</ul></div>
<div><h3>Security groups</h3><ul>{sg_items}</ul></div>
<div><h3>EC2 record</h3><ul>{instance_items}</ul></div>
</div>
<ul>{network_errors}</ul>
</section>
<div class="grid">
<section class="card"><span class="tag s3">S3</span><h2>{esc(BUCKET)}</h2><ul>{s3_items}</ul><h3>hello.txt</h3><pre style="background:#f6f7f9;color:#17202a">{esc(state['hello'])}</pre>
<form method="post" action="/upload"><input name="text" placeholder="Text to save as note.txt"><button>Save text to S3</button></form></section>
<section class="card"><span class="tag db">DynamoDB</span><h2>{esc(TABLE)}</h2><ul>{notes}</ul>
<form method="post" action="/note"><input name="title" placeholder="New note title"><button>Add note</button></form></section>
<section class="card"><span class="tag sqs">SQS</span><h2>{esc(QUEUE)}</h2><ul>{messages}</ul>
<form method="post" action="/message"><input name="body" placeholder="Message body"><button>Send message</button></form></section>
</div>
<p class="sub">SQS receive uses VisibilityTimeout=0 for this demo, so messages remain visible. Watch logs with <code>docker logs -f aws-emulator</code> and <code>docker logs -f aws-emulator-sample-app</code>.</p>
</main></body></html>"""


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        try:
            self._do_get()
        except Exception as exc:
            log_event(f"http GET ERROR path={self.path} error={exc}")
            self.send_text(f"Internal error: {exc}\n", status=500)

    def _do_get(self):
        if self.path == "/health":
            self.send_text("ok\n")
            return
        if self.path == "/api/network":
            self.send_text(network_summary() + "\n")
            return
        if self.path == "/api/logs":
            self.send_text("\n".join(_recent_logs) + "\n")
            return
        self.send_html(render())

    def do_POST(self):
        length = int(self.headers.get("Content-Length", "0"))
        data = parse_qs(self.rfile.read(length).decode("utf-8"))
        message = "Done."

        try:
            if self.path == "/auto/start":
                AUTO_SEEDER.start()
                message = "Auto-seed started."
            elif self.path == "/auto/stop":
                AUTO_SEEDER.stop()
                message = "Auto-seed stop requested."
            elif self.path == "/upload":
                text = data.get("text", [""])[0].strip() or "hello from sample app"
                client("s3").put_object(Bucket=BUCKET, Key="note.txt", Body=text.encode("utf-8"))
                message = "Saved note.txt to S3."
                log_event("manual insert s3=note.txt")
            elif self.path == "/note":
                title = data.get("title", [""])[0].strip() or "hello emulator"
                note_id = str(int(time.time()))
                client("dynamodb").put_item(
                    TableName=TABLE,
                    Item={"id": {"S": note_id}, "title": {"S": title}},
                )
                message = "Added a DynamoDB note."
                log_event(f"manual insert dynamodb={note_id}")
            elif self.path == "/message":
                body = data.get("body", [""])[0].strip() or "hello emulator"
                sqs = client("sqs")
                queue_url = sqs.get_queue_url(QueueName=QUEUE)["QueueUrl"]
                sqs.send_message(QueueUrl=queue_url, MessageBody=body)
                message = "Sent an SQS message."
                log_event("manual insert sqs=message")
            else:
                message = "Unknown action."
        except (BotoCoreError, ClientError, Exception) as exc:
            message = f"Error: {exc}"
            log_event(f"manual action ERROR path={self.path} error={exc}")

        self.send_html(render(message))

    def send_html(self, body):
        encoded = body.encode("utf-8")
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(encoded)))
        self.end_headers()
        self.wfile.write(encoded)

    def send_text(self, body, status=200):
        encoded = body.encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.send_header("Content-Length", str(len(encoded)))
        self.end_headers()
        self.wfile.write(encoded)

    def log_message(self, format, *args):
        log_event("http " + (format % args))


if __name__ == "__main__":
    log_event(f"sample app starting url=http://127.0.0.1:{APP_PORT}")
    log_event(f"sample app endpoint={ENDPOINT} bucket={BUCKET} table={TABLE} queue={QUEUE}")
    if AUTO_SEED_DEFAULT:
        AUTO_SEEDER.start()
    server = ThreadingHTTPServer((APP_HOST, APP_PORT), Handler)
    print(f"Sample app: http://127.0.0.1:{APP_PORT}", flush=True)
    if os.environ.get("OPEN_BROWSER") == "1":
        threading.Timer(0.5, lambda: webbrowser.open(f"http://127.0.0.1:{APP_PORT}")).start()
    print("Press Ctrl+C to stop.", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        AUTO_SEEDER.stop()
        log_event("sample app stopped")
