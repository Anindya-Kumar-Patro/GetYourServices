#!/usr/bin/env python3
"""Signs in to the DEV project as every test account and prints what each can see.

Goes through the real API (Auth + PostgREST), so the numbers are exactly what the
apps get under row-level security. DEV ONLY: refuses any other project.

    python3 tool/dev_roles_check.py            # all accounts
    python3 tool/dev_roles_check.py admin      # one account (by key below)

Reads SUPABASE_URL / SUPABASE_PUBLISHABLE_KEY from .env.dev and DEV_TEST_OTP from
supabase/.env. The admin needs an MFA (authenticator) session: on first run this
script enrols a TOTP factor for +91 90000 00004 and stores its secret in
supabase/.env as DEV_ADMIN_TOTP_SECRET (git-ignored; add it to an authenticator
app to sign in to the admin dashboard later). Re-seeding deletes the factor; the
script then enrols a new one. Never prints codes, tokens or secrets.
"""
import base64, hashlib, hmac, json, pathlib, struct, sys, time, urllib.error, urllib.parse, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
DEV_REF = "dkehjmdkydsdjxffzsgs"


def read_env(path):
    out = {}
    if path.exists():
        for line in path.read_text().splitlines():
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, v = line.split("=", 1)
                out[k.strip()] = v.strip().strip('"').strip("'")
    return out


app_env = read_env(ROOT / ".env.dev")
sb_env_path = ROOT / "supabase" / ".env"
sb_env = read_env(sb_env_path)
URL = app_env.get("SUPABASE_URL", "").rstrip("/")
KEY = app_env.get("SUPABASE_PUBLISHABLE_KEY", "")
OTP = sb_env.get("DEV_TEST_OTP", "")
if DEV_REF not in URL:
    sys.exit("refusing: .env.dev does not point at the dev project")
if not (KEY and OTP):
    sys.exit("missing SUPABASE_PUBLISHABLE_KEY (.env.dev) or DEV_TEST_OTP (supabase/.env)")


def call(method, path, token=None, body=None, extra_headers=None):
    headers = {"apikey": KEY, "Content-Type": "application/json"}
    if token:
        headers["Authorization"] = "Bearer " + token
    headers.update(extra_headers or {})
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(URL + path, data=data, method=method, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            raw = r.read()
            return r.status, (json.loads(raw) if raw else None), r.headers
    except urllib.error.HTTPError as e:
        raw = e.read()
        try:
            return e.code, json.loads(raw), e.headers
        except ValueError:
            return e.code, raw.decode(errors="replace"), e.headers


def sign_in(phone):
    s, _, _ = call("POST", "/auth/v1/otp", body={"phone": phone})
    if s != 200:
        raise RuntimeError(f"otp request failed ({s})")
    s, b, _ = call("POST", "/auth/v1/verify", body={"phone": phone, "token": OTP, "type": "sms"})
    if s != 200:
        raise RuntimeError(f"verify failed ({s})")
    return b["access_token"]


def totp(secret_b32, at=None):
    key = base64.b32decode(secret_b32.upper() + "=" * (-len(secret_b32) % 8))
    counter = int((at or time.time()) // 30)
    h = hmac.new(key, struct.pack(">Q", counter), hashlib.sha1).digest()
    o = h[-1] & 0x0F
    return f"{(struct.unpack('>I', h[o:o + 4])[0] & 0x7FFFFFFF) % 1_000_000:06d}"


def save_secret(secret):
    lines = sb_env_path.read_text().splitlines() if sb_env_path.exists() else []
    lines = [l for l in lines if not l.startswith("DEV_ADMIN_TOTP_SECRET=")]
    lines.append("DEV_ADMIN_TOTP_SECRET=" + secret)
    sb_env_path.write_text("\n".join(lines) + "\n")


def elevate_admin(token):
    """Returns an aal2 access token, enrolling a TOTP factor when needed."""
    _, user, _ = call("GET", "/auth/v1/user", token)
    factors = [f for f in (user.get("factors") or []) if f.get("factor_type") == "totp"]
    verified = [f for f in factors if f.get("status") == "verified"]
    secret = sb_env.get("DEV_ADMIN_TOTP_SECRET", "")
    if verified and secret:
        factor_id = verified[0]["id"]
    else:
        if verified:
            raise RuntimeError("admin has a TOTP factor but DEV_ADMIN_TOTP_SECRET is missing; re-run tool/seed_dev.sh")
        for f in factors:  # leftover unverified factors
            call("DELETE", f"/auth/v1/factors/{f['id']}", token)
        s, b, _ = call("POST", "/auth/v1/factors", token, {"factor_type": "totp", "friendly_name": "dev-admin"})
        if s != 200:
            raise RuntimeError(f"TOTP enrol failed ({s}): {b}")
        factor_id, secret = b["id"], b["totp"]["secret"]
        save_secret(secret)
        print("  (enrolled a new authenticator factor; secret saved to supabase/.env as DEV_ADMIN_TOTP_SECRET)")
    s, ch, _ = call("POST", f"/auth/v1/factors/{factor_id}/challenge", token, {})
    if s != 200:
        raise RuntimeError(f"challenge failed ({s})")
    s, b, _ = call("POST", f"/auth/v1/factors/{factor_id}/verify", token, {"challenge_id": ch["id"], "code": totp(secret)})
    if s != 200:
        raise RuntimeError(f"MFA verify failed ({s})")
    return b["access_token"]


def count(token, table, query="select=*"):
    s, b, h = call("GET", f"/rest/v1/{table}?{query}", token, extra_headers={"Prefer": "count=exact", "Range": "0-0"})
    if s >= 400:
        return f"denied ({s})"
    rng = h.get("Content-Range", "*/0")
    return int(rng.split("/")[-1])


def rows(token, table, query):
    s, b, _ = call("GET", f"/rest/v1/{table}?{query}", token)
    return b if s < 400 else []


def rpc(token, fn, args):
    s, b, _ = call("POST", f"/rest/v1/rpc/{fn}", token, args)
    if s < 400:
        return "allowed"
    msg = b.get("message", "") if isinstance(b, dict) else ""
    return f"refused ({msg[:60]})" if msg else f"refused ({s})"


ACCOUNTS = [
    ("customer", "+919000000001", "Asha Demo, customer"),
    ("customer2", "+919000000007", "Rina Das, customer"),
    ("owner", "+919000000002", "Owner, Maa Tarini Tailors"),
    ("manager", "+919000000005", "Manager EMP-03, Maa Tarini"),
    ("staff", "+919000000003", "Staff EMP-02, Maa Tarini"),
    ("runner", "+919000000008", "Runner EMP-04, Maa Tarini"),
    ("owner2", "+919000000006", "Owner, Rupa Boutique"),
    ("joiner", "+919000000009", "New Joiner (no shop yet)"),
    ("admin", "+919000000004", "Platform admin (MFA)"),
]

SHOP1_SLUG = "seed-1-maa-tarini-tailors"


def report(key, phone, label):
    print(f"\n== {label}  [{key}]")
    token = sign_in(phone)
    if key == "admin":
        print("  without MFA:  admin queue rows =", count(token, "partners", "status=neq.live"),
              "| audit log =", count(token, "audit_log"))
        token = elevate_admin(token)
        print("  with MFA (aal2):")
    me = rows(token, "profiles", "select=display_name,phone&limit=50")
    print("  profiles visible:", len(me))
    statuses = sorted({o["status"] for o in rows(token, "orders", "select=status&limit=500")})
    print("  orders visible:", count(token, "orders"), "->", ", ".join(statuses) or "none")
    print("  shops visible:", count(token, "partners"), "| non-live shops:", count(token, "partners", "status=neq.live"))
    print("  shop members visible:", count(token, "partner_members"), "| pending invites:", count(token, "partner_invites", "select=id"))
    print("  family members:", count(token, "family_members"), "| measurement sets:", count(token, "measurement_sets"))
    print("  commission rates:", count(token, "commission_rates"), "| shop documents:", count(token, "partner_documents"),
          "| UPI/GST rows:", count(token, "partner_private"))
    print("  audit log:", count(token, "audit_log"), "| account deletions:", count(token, "account_deletions"),
          "| analytics events:", count(token, "analytics_events"))
    shop1 = rows(token, "partners", f"select=id&slug=eq.{SHOP1_SLUG}")
    active = rows(token, "orders", f"select=id&partner_id=eq.{shop1[0]['id']}&status=eq.in_progress&limit=1") if shop1 else []
    print("  customer phone on an active shop-1 order:",
          rpc(token, "get_customer_phone", {"p_order": active[0]["id"]}) if active else "order not visible")
    queue = rows(token, "partners", "select=id&slug=eq.seed-q3")
    target = queue[0]["id"] if queue else "00000000-0000-0000-0000-000000000000"
    # Changes nothing: an admin passes the permission check, then the status rule refuses the no-op move.
    res = rpc(token, "admin_set_shop_status", {"p_partner": target, "p_status": "under_review", "p_reason": "dev role check"})
    print("  admin-only action:", "blocked (not an MFA admin)" if "super admin" in res else "permitted (" + res + ")")


def main():
    only = sys.argv[1:]
    for key, phone, label in ACCOUNTS:
        if only and key not in only:
            continue
        try:
            report(key, phone, label)
        except Exception as e:  # keep going for the other accounts
            print("  ERROR:", e)


if __name__ == "__main__":
    main()
