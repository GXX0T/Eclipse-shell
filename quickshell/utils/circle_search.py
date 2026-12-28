#!/usr/bin/env python3
import asyncio
import base64
from concurrent.futures import ThreadPoolExecutor
import glob
import json
import os
import socket
import subprocess
import sys
import urllib.parse
from PIL import Image
from PicImageSearch import Bing, GoogleLens, Network, Yandex

HAPP_HTTP_PROXY = "http://127.0.0.1:10809"
HAPP_SOCKS_PROXY = "socks5://127.0.0.1:10808"

_PROXY_CANDIDATES = [
    os.environ.get("CTS_PROXY", ""),
    HAPP_HTTP_PROXY,
    HAPP_SOCKS_PROXY,
]

PROGRESS_FILE = "/tmp/qs_cts_progress.txt"


def _write_progress(label):
    try:
        with open(PROGRESS_FILE, "w") as f:
            f.write(label)
    except OSError:
        pass


def _clean_env():
    return {k: v for k, v in os.environ.items() if "proxy" not in k.lower()}


def _normalize_proxy(proxy_url):
    if not proxy_url:
        return ""
    p = proxy_url.strip()
    if "://" not in p:
        p = "http://" + p
    parsed = urllib.parse.urlparse(p)
    if parsed.scheme not in ("http", "https", "socks5", "socks5h"):
        return ""
    if not parsed.hostname or not parsed.port:
        return ""
    return f"{parsed.scheme}://{parsed.hostname}:{parsed.port}"


def _port_open(proxy_url):
    clean = _normalize_proxy(proxy_url)
    if not clean:
        return False
    try:
        parsed = urllib.parse.urlparse(clean)
        with socket.create_connection((parsed.hostname, parsed.port), timeout=0.8):
            return True
    except OSError:
        return False


def _active_proxies():
    alive = []
    for candidate in _PROXY_CANDIDATES:
        clean = _normalize_proxy(candidate)
        if clean and clean not in alive and _port_open(clean):
            alive.append(clean)
    return alive


def crop_region(src_path, dst_path, x, y, w, h, logical_w, logical_h):
    img = Image.open(src_path).convert("RGB")
    img_w, img_h = img.size

    scale_x = (img_w / float(logical_w)) if logical_w > 0 else 1.0
    scale_y = (img_h / float(logical_h)) if logical_h > 0 else 1.0

    px = max(0, int(round(x * scale_x)))
    py = max(0, int(round(y * scale_y)))
    pw = max(16, int(round(w * scale_x)))
    ph = max(16, int(round(h * scale_y)))

    px2 = min(img_w, px + pw)
    py2 = min(img_h, py + ph)
    if px2 <= px:
        px2 = min(img_w, px + 16)
    if py2 <= py:
        py2 = min(img_h, py + 16)

    cropped = img.crop((px, py, px2, py2))
    max_dim = 900
    if max(cropped.size) > max_dim:
        cropped.thumbnail((max_dim, max_dim), Image.Resampling.LANCZOS)
    cropped.save(dst_path, format="JPEG", quality=88)


def download_thumb_worker(args):
    idx, remote_url, stamp, proxy_url = args
    if not remote_url:
        return idx, "", 1.0
    out_path = f"/tmp/qs_cts_thumb_{idx}.jpg"
    env = _clean_env()
    try:
        if remote_url.startswith("data:image/"):
            _, b64 = remote_url.split(",", 1)
            with open(out_path, "wb") as f:
                f.write(base64.b64decode(b64))
        else:
            base_cmd = [
                "curl", "-sS", "-L",
                "--max-time", "5",
                "-A", "Mozilla/5.0",
                "-H", "Accept: image/avif,image/webp,image/apng,image/*,*/*;q=0.8",
                "-o", out_path,
                remote_url,
            ]
            ok = False
            if proxy_url:
                res = subprocess.run(
                    base_cmd + ["-x", proxy_url],
                    stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, env=env, timeout=7
                )
                ok = (res.returncode == 0)
            if not ok:
                subprocess.run(
                    base_cmd,
                    check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, env=env, timeout=7
                )

        with Image.open(out_path) as im:
            w, h = im.size
            aspect = (h / float(w)) if w > 0 else 1.0
            aspect = max(0.65, min(1.65, aspect))
        return idx, f"file://{out_path}?t={stamp}", aspect
    except Exception:
        return idx, "", 1.0


def cache_thumbnails_locally(results, proxy_url):
    for old_f in glob.glob("/tmp/qs_cts_thumb_*.jpg"):
        try:
            os.remove(old_f)
        except OSError:
            pass

    stamp = str(os.getpid()) + "_" + str(int(os.times().elapsed * 1000))
    tasks = [(i, item.get("thumbnailUrl", ""), stamp, proxy_url) for i, item in enumerate(results)]
    with ThreadPoolExecutor(max_workers=8) as pool:
        for idx, local_url, aspect in pool.map(download_thumb_worker, tasks):
            results[idx]["localThumbUrl"] = local_url
            results[idx]["aspectRatio"] = aspect


def _extract_items(resp, limit=24):
    items = []
    seen = set()
    raw_list = getattr(resp, "raw", None) or []
    for entry in raw_list:
        link = getattr(entry, "url", "") or ""
        if not link or link in seen:
            continue
        seen.add(link)
        domain = urllib.parse.urlparse(link).netloc.replace("www.", "")
        title = (getattr(entry, "title", "") or domain).strip()
        thumb = getattr(entry, "thumbnail", "") or ""
        items.append({
            "title": title,
            "link": link,
            "domain": domain,
            "thumbnailUrl": thumb,
            "localThumbUrl": "",
            "aspectRatio": 1.0,
        })
        if len(items) >= limit:
            break
    return items


async def _try_google(image_path, proxies):
    _write_progress("Google")
    last_err = ""
    for p_url in (proxies + [None]):
        try:
            async with Network(proxies=p_url, timeout=14) as client:
                lens = GoogleLens(client=client)
                resp = await lens.search(file=image_path)
                lens_url = getattr(resp, "url", "") or "https://google.com"
                results = _extract_items(resp)
                if results:
                    top_domains = list(dict.fromkeys([r["domain"] for r in results[:3]]))
                    overview = (
                        f"Found {len(results)} Google Lens visual matches across "
                        + ", ".join(top_domains)
                        + "."
                    )
                    return results, lens_url, overview, "Google", ""
        except Exception as exc:
            last_err = str(exc)
    return [], "https://google.com", "", "Google", last_err


async def _try_yandex(image_path, proxies):
    _write_progress("Yandex")
    last_err = ""
    for p_url in ([None] + proxies):
        try:
            async with Network(proxies=p_url, timeout=14) as client:
                yandex = Yandex(client=client)
                resp = await yandex.search(file=image_path)
                lens_url = getattr(resp, "url", "") or "https://yandex.com"
                results = _extract_items(resp)
                if results:
                    top_domains = list(dict.fromkeys([r["domain"] for r in results[:3]]))
                    overview = (
                        f"Found {len(results)} Yandex visual matches across "
                        + ", ".join(top_domains)
                        + "."
                    )
                    return results, lens_url, overview, "Yandex", ""
        except Exception as exc:
            last_err = str(exc)
    return [], "https://yandex.com", "", "Yandex", last_err


async def _try_bing(image_path):
    _write_progress("Bing")
    try:
        async with Network(proxies=None, timeout=14) as client:
            bing = Bing(client=client)
            resp = await bing.search(file=image_path)
            lens_url = getattr(resp, "url", "") or "https://bing.com"
            results = _extract_items(resp)
            if results:
                return results, lens_url, "", "Bing", ""
    except Exception as exc:
        return [], "https://bing.com", "", "Bing", str(exc)
    return [], "https://bing.com", "", "Bing", ""


async def _search_async(image_path, proxies, preferred_engine):
    order = ["yandex", "google"] if preferred_engine == "yandex" else ["google", "yandex"]
    last_err = ""
    fallback_url = "https://yandex.com" if preferred_engine == "yandex" else "https://google.com"
    default_label = "Yandex" if preferred_engine == "yandex" else "Google"

    for engine in order:
        if engine == "google":
            results, url, overview, label, err = await _try_google(image_path, proxies)
        else:
            results, url, overview, label, err = await _try_yandex(image_path, proxies)
        if results:
            return results, url, overview, label, ""
        if err:
            last_err = err

    results, url, overview, label, err = await _try_bing(image_path)
    if results:
        return results, url, overview, label, ""
    if err:
        last_err = err

    return [], fallback_url, "", default_label, last_err


def main():
    if len(sys.argv) < 9:
        print(json.dumps({"error": "Invalid arguments", "results": [], "aiOverview": ""}))
        return

    src_path = sys.argv[1].replace("file://", "")
    dst_path = sys.argv[2].replace("file://", "")
    x = float(sys.argv[3])
    y = float(sys.argv[4])
    w = float(sys.argv[5])
    h = float(sys.argv[6])
    logical_w = float(sys.argv[7])
    logical_h = float(sys.argv[8])

    raw_pref = sys.argv[9].strip().lower() if len(sys.argv) >= 10 else "google"
    preferred_engine = "yandex" if ("yandex" in raw_pref and not raw_pref.startswith("lens")) else "google"

    crop_url = ""
    lens_url = "https://yandex.com" if preferred_engine == "yandex" else "https://google.com"
    results = []
    overview = ""
    err_msg = ""
    method_label = "Yandex" if preferred_engine == "yandex" else "Google"

    proxies = _active_proxies()
    primary_proxy = proxies[0] if proxies else ""

    try:
        crop_region(src_path, dst_path, x, y, w, h, logical_w, logical_h)
        if os.path.exists(dst_path):
            crop_url = "file://" + os.path.abspath(dst_path)

        results, lens_url, overview, method_label, err_msg = asyncio.run(
            _search_async(dst_path, proxies, preferred_engine)
        )
        results = results[:18]

        if results:
            cache_thumbnails_locally(results, primary_proxy)
    except Exception as exc:
        err_msg = str(exc)

    print(json.dumps({
        "cropUrl": crop_url,
        "lensUrl": lens_url,
        "aiOverview": overview,
        "methodLabel": method_label,
        "results": results,
        "error": err_msg,
    }))


if __name__ == "__main__":
    main()
