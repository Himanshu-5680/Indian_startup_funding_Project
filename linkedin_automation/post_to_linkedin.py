import argparse
import json
import os
import re
import sys
from pathlib import Path
import requests
from posts_data import COMPANY_URNS, POSTS, TEST_POST

BASE_DIR = Path(__file__).resolve().parent
REPO_ROOT = BASE_DIR.parent
STATE_FILE = BASE_DIR / "state.json"


def build_ugc_commentary(raw_text: str) -> dict:
    """Replace {KEY} placeholders with clean names and exact UTF-16 CompanyAttributedEntity offsets."""
    parsed = {}
    for key, val in COMPANY_URNS.items():
        m = re.match(r"^@\[(.+?)\]\((urn:li:organization:\d+)\)$", val)
        if m:
            parsed[key] = (m.group(1), m.group(2))

    token_re = re.compile(r"\{(" + "|".join(re.escape(k) for k in parsed) + r")\}")
    out_parts = []
    attributes = []
    utf16_pos = 0
    last_idx = 0

    for match in token_re.finditer(raw_text):
        chunk = raw_text[last_idx:match.start()]
        out_parts.append(chunk)
        utf16_pos += len(chunk.encode("utf-16-le")) // 2

        name, org_urn = parsed[match.group(1)]
        name_utf16_len = len(name.encode("utf-16-le")) // 2
        attributes.append({
            "start": utf16_pos,
            "length": name_utf16_len,
            "value": {
                "com.linkedin.common.CompanyAttributedEntity": {
                    "company": org_urn,
                }
            },
        })
        out_parts.append(name)
        utf16_pos += name_utf16_len
        last_idx = match.end()

    out_parts.append(raw_text[last_idx:])
    return {"text": "".join(out_parts), "attributes": attributes}


def ugc_headers(token: str) -> dict:
    return {
        "Authorization": f"Bearer {token}",
        "Content-Type": "application/json",
        "X-Restli-Protocol-Version": "2.0.0",
    }


def get_author_urn(token: str) -> str:
    urn = os.getenv("LINKEDIN_PERSON_URN", "").strip()
    if urn:
        return urn if urn.startswith("urn:li:person:") else f"urn:li:person:{urn}"
    res = requests.get(
        "https://api.linkedin.com/v2/userinfo",
        headers={"Authorization": f"Bearer {token}"},
        timeout=20,
    )
    if res.status_code != 200:
        sys.exit(f"ERROR fetching userinfo ({res.status_code}): {res.text}")
    sub = res.json().get("sub")
    if not sub:
        sys.exit("ERROR: Could not read sub from /v2/userinfo. Set LINKEDIN_PERSON_URN manually.")
    return f"urn:li:person:{sub}"


def upload_ugc_image(token: str, author_urn: str, rel_path: str):
    img_path = REPO_ROOT / rel_path
    if not img_path.exists():
        print(f"WARN: Image not found at {img_path}. Posting text-only.")
        return None
    reg_payload = {
        "registerUploadRequest": {
            "recipes": ["urn:li:digitalmediaRecipe:feedshare-image"],
            "owner": author_urn,
            "serviceRelationships": [{
                "relationshipType": "OWNER",
                "identifier": "urn:li:userGeneratedContent",
            }],
        }
    }
    reg_res = requests.post(
        "https://api.linkedin.com/v2/assets?action=registerUpload",
        headers=ugc_headers(token),
        json=reg_payload,
        timeout=30,
    )
    if reg_res.status_code not in (200, 201):
        print(f"WARN: Image register failed ({reg_res.status_code}): {reg_res.text}. Posting text-only.")
        return None
    val = reg_res.json().get("value", {})
    upload_url = val["uploadMechanism"]["com.linkedin.digitalmedia.uploading.MediaUploadHttpRequest"]["uploadUrl"]
    asset_urn = val["asset"]
    put_res = requests.put(
        upload_url,
        headers={"Authorization": f"Bearer {token}"},
        data=img_path.read_bytes(),
        timeout=60,
    )
    if put_res.status_code not in (200, 201):
        print(f"WARN: Image binary PUT failed ({put_res.status_code}). Posting text-only.")
        return None
    return asset_urn


def publish_post(token: str, post: dict) -> str:
    author_urn = get_author_urn(token)
    commentary_obj = build_ugc_commentary(post["text"])
    title = post["title"]
    share_content = {
        "shareCommentary": commentary_obj,
        "shareMediaCategory": "NONE",
    }
    if post.get("image"):
        asset_urn = upload_ugc_image(token, author_urn, post["image"])
        if asset_urn:
            share_content["shareMediaCategory"] = "IMAGE"
            share_content["media"] = [{
                "status": "READY",
                "media": asset_urn,
                "title": {"text": title},
            }]
    payload = {
        "author": author_urn,
        "lifecycleState": "PUBLISHED",
        "specificContent": {"com.linkedin.ugc.ShareContent": share_content},
        "visibility": {"com.linkedin.ugc.MemberNetworkVisibility": "PUBLIC"},
    }
    res = requests.post(
        "https://api.linkedin.com/v2/ugcPosts",
        headers=ugc_headers(token),
        json=payload,
        timeout=30,
    )
    if res.status_code in (200, 201):
        post_urn = res.headers.get("x-restli-id") or res.json().get("id", "unknown")
        print(f"SUCCESS (/v2/ugcPosts): Published {title}")
        print(f"Post URN: {post_urn}")
        if post_urn != "unknown":
            print(f"Verify Live: https://www.linkedin.com/feed/update/{post_urn}/")
        return post_urn
    sys.exit(f"ERROR publishing post (HTTP {res.status_code}): {res.text}")


def load_state() -> dict:
    if STATE_FILE.exists():
        return json.loads(STATE_FILE.read_text(encoding="utf-8"))
    return {"next_day": 1, "posted_days": [], "last_post_urn": None}


def save_state(state: dict) -> None:
    STATE_FILE.write_text(json.dumps(state, indent=2) + "\n", encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description="LinkedIn Auto-Poster for SQL Project Series")
    parser.add_argument("--test", action="store_true", help="Publish sample test post with all 8 company mentions")
    parser.add_argument("--day", type=int, help="Publish a specific day (1-7)")
    parser.add_argument("--dry-run", action="store_true", help="Preview formatted post without calling API")
    args = parser.parse_args()

    state = load_state()
    update_state = False

    if args.test:
        post = TEST_POST
    elif args.day:
        matches = [p for p in POSTS if p["day"] == args.day]
        if not matches:
            sys.exit(f"ERROR: Day {args.day} not found (valid: 1-{len(POSTS)}).")
        post = matches[0]
    else:
        next_day = state.get("next_day", 1)
        if next_day > len(POSTS):
            print("All 7 posts have already been published! Nothing left to post.")
            return
        post = POSTS[next_day - 1]
        update_state = True

    commentary_obj = build_ugc_commentary(post["text"])
    title = post["title"]
    img = post.get("image")
    if args.dry_run:
        print("=" * 60)
        print(f"DRY RUN: {title} | Chars: {len(commentary_obj['text'])} | Mentions: {len(commentary_obj['attributes'])} | Image: {img}")
        print("=" * 60)
        print(commentary_obj["text"])
        print("\nATTRIBUTES:", json.dumps(commentary_obj["attributes"], indent=2))
        return

    token = os.getenv("LINKEDIN_ACCESS_TOKEN", "").strip()
    if not token:
        sys.exit("ERROR: LINKEDIN_ACCESS_TOKEN environment variable is not set.")

    post_urn = publish_post(token, post)
    if update_state:
        state["posted_days"].append(post["day"])
        state["next_day"] = post["day"] + 1
        state["last_post_urn"] = post_urn
        save_state(state)


if __name__ == "__main__":
    main()
