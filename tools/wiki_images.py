#!/usr/bin/env python3
"""Finds each character's and place's picture on the Rings of Power fan wiki and stores only the LINK
(Data/wiki_images.json). The app shows the picture from the wiki and keeps a copy on the device; no picture is put in this repo."""
import json, os, re, subprocess, urllib.parse
API = "https://the-rings-of-power.fandom.com/api.php"
D = os.path.join(os.path.dirname(__file__), "..", "Data")

def q(**p):
    p.update(action="query", format="json", prop="pageimages|info", inprop="url", pithumbsize=800, pilimit=50, redirects=1)
    out = subprocess.run(["curl", "-s", "-m", "30", "-A", "RoP-Companion/0.5 (personal app)", API + "?" + urllib.parse.urlencode(p)], capture_output=True, text=True).stdout
    try:
        return json.loads(out).get("query", {})
    except Exception:
        return {}

items = [("chars", c) for c in json.load(open(os.path.join(D, "characters.json")))] + [("places", p) for p in json.load(open(os.path.join(D, "places.json")))]
out = {}
def batch(cands):
    """cands: list of (key, title). One request per 40 titles."""
    for i in range(0, len(cands), 40):
        chunk = cands[i:i + 40]
        r = q(titles="|".join(t for _, t in chunk))
        norm = {n["from"]: n["to"] for n in r.get("normalized", [])}
        redir = {n["from"]: n["to"] for n in r.get("redirects", [])}
        pages = {pg["title"]: pg for pg in r.get("pages", {}).values()}
        for key, t in chunk:
            if key in out: continue
            t2 = norm.get(t, t); t2 = redir.get(t2, t2)
            pg = pages.get(t2)
            if pg and "thumbnail" in pg:
                out[key] = {"url": pg["thumbnail"]["source"], "page": pg.get("fullurl", ""), "title": pg["title"]}

# wiki page titles that differ from the app's names (checked by hand against the page text)
MANUAL = {"chars/gundabale": "Gundabel Earthauler", "places/blue-mountains": "Ered Luin", "places/greenwood": "Eryn Galen", "places/mount-doom": "Orodruin"}
batch(list(MANUAL.items()))
batch([(f"{k}/{it['id']}", it["name"]) for k, it in items])
batch([(f"{k}/{it['id']}", a) for k, it in items for a in it.get("aka", [])])
# last try: search, first hit whose title starts with the first word of the name
for k, it in items:
    key = f"{k}/{it['id']}"
    if key in out: continue
    r = q(generator="search", gsrsearch=it["name"], gsrlimit=3)
    first = it["name"].split()[0].lower()
    for pg in sorted(r.get("pages", {}).values(), key=lambda p: p.get("index", 9)):
        if "thumbnail" in pg and pg["title"].lower().startswith(first):
            out[key] = {"url": pg["thumbnail"]["source"], "page": pg.get("fullurl", ""), "title": pg["title"]}; break
for bad in ["chars/halbrand", "chars/high-priest", "places/harad", "places/bombadils-forest", "places/gundabad", "places/southlands", "chars/the-dark-wizard", "chars/rian-archer", "chars/mirdania"]:  # wrong page or spoils a twist
    out.pop(bad, None)
for v in out.values():  # always ask the wiki for an 800-pixel copy
    v["url"] = re.sub(r"scale-to-width-down/\d+", "scale-to-width-down/800", v["url"]) if "scale-to-width-down" in v["url"] else v["url"].replace("/revision/latest", "/revision/latest/scale-to-width-down/800", 1)
json.dump(out, open(os.path.join(D, "wiki_images.json"), "w"), indent=1, ensure_ascii=False)
print(len(out), "found;", sum(k.startswith("chars/") for k in out), "characters,", sum(k.startswith("places/") for k in out), "places")
