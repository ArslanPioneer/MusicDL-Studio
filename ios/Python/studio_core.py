"""Only process supplied metadata. Never execute user code or fetch URLs."""
import json
import sys
import musicdl
from musicdl.modules.utils import hosts
from musicdl.modules.utils.data import SongInfo

PLATFORMS = {
    "网易云音乐": hosts.NETEASE_MUSIC_HOSTS,
    "QQ 音乐": hosts.QQ_MUSIC_HOSTS,
    "酷狗音乐": hosts.KUGOU_MUSIC_HOSTS,
    "酷我音乐": hosts.KUWO_MUSIC_HOSTS,
    "咪咕音乐": hosts.MIGU_MUSIC_HOSTS,
}

def platform(url):
    host = hosts.obtainhostname(url)
    return next((name for name, domains in PLATFORMS.items()
                 if hosts.hostmatchessuffix(host, domains)), "")

def search(payload):
    params = json.loads(payload)
    terms = params["query"].casefold().split()
    results = []
    seen = set()
    for playlist in params["lists"]:
        title = ""
        for raw in playlist.splitlines():
            line = raw.strip()
            if line.startswith("#EXTINF:"):
                title = line.partition(",")[2].strip()
            elif line and not line.startswith("#"):
                label, title = title or line.partition("?")[0].split("/")[-1], ""
                if not line.startswith("https://") or line in seen:
                    continue
                seen.add(line)
                info = SongInfo.fromdict(dict(song_name=label,source=platform(line),download_url=line))
                if all(t in (info.song_name+" "+info.source).casefold() for t in terms):
                    results.append([info.song_name, info.source, info.download_url])
    return json.dumps(dict(version=musicdl.__version__,python=sys.version.split()[0],
                           source=platform(params["query"]) if params["query"].startswith("https://") else "",
                           results=results),ensure_ascii=False)
